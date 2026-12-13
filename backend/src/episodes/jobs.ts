import { setTimeout as sleep } from "node:timers/promises"
import type { Config } from "../../../config/settings.ts"
import { InputError } from "../moderation/index.ts"
type Task = { id: number; run: () => Promise<void>; signal: AbortSignal; fail: (e: unknown) => void }
export class Pool {
  limit: number
  busy = 0
  jobs: Task[] = []
  order: number[] = []
  constructor(limit: number) {
    this.limit = limit
  }
  rank(id: number) {
    const n = this.order.indexOf(id)
    return id === 0 ? -1 : n === -1 ? 1e6 : n
  }
  add<T>(id: number, signal: AbortSignal, fn: () => Promise<T>) {
    return new Promise<T>((ok, fail) => {
      this.jobs.push({
        id,
        signal,
        fail,
        run: async () => {
          try {
            signal.throwIfAborted()
            ok(await fn())
          } catch (e) {
            fail(e)
          }
        },
      })
      this.pump()
    })
  }
  pump() {
    this.jobs.sort((a, b) => this.rank(a.id) - this.rank(b.id))
    while (this.jobs.length && this.busy < this.limit) {
      const job = this.jobs.shift()!
      if (job.signal.aborted) {
        job.fail(job.signal.reason)
        continue
      }
      this.busy++
      void job.run().finally(() => {
        this.busy--
        this.pump()
      })
    }
  }
}
export class Breaker {
  failures = 0
  until = 0
  latency = 0
  calls = 0
  errors = 0
  last = "Siap"
  async run<T>(signal: AbortSignal, timeout: number, fn: (s: AbortSignal) => Promise<T>) {
    if (Date.now() < this.until) throw Error("circuit")
    const start = performance.now()
    this.calls++
    for (let i = 0; i < 3; i++) {
      signal.throwIfAborted()
      try {
        const result = await fn(AbortSignal.any([signal, AbortSignal.timeout(timeout)]))
        signal.throwIfAborted()
        this.latency = Math.round(performance.now() - start)
        this.failures = 0
        this.last = "Siap"
        return result
      } catch (e) {
        signal.throwIfAborted()
        if (i < 2 && !(e instanceof InputError)) {
          await sleep(250 * 2 ** i, undefined, { signal })
          continue
        }
        this.errors++
        this.last = "Fallback"
        this.latency = Math.round(performance.now() - start)
        if (++this.failures >= 3) {
          this.until = Date.now() + 30000
          this.last = "Jeda 30 dtk"
        }
        throw e
      }
    }
    throw Error("provider")
  }
}
export type Secrets = { aiKey: string; larasToken: string; streamKey: string }
export function endpoint(kind: "ai" | "tts", cfg: Config) {
  const u = new URL(cfg[kind].baseURL)
  const origins =
    kind === "ai"
      ? [
          "https://ollama.com",
          "http://127.0.0.1:11434",
          process.env.OLLAMA_BASE_URL,
          ...(process.env.AI_ORIGINS || "").split(","),
        ]
      : ["http://127.0.0.1:8080", process.env.LARAS_URL, ...(process.env.TTS_ORIGINS || "").split(",")]
  if (
    !["https:", "http:"].includes(u.protocol) ||
    u.username ||
    u.password ||
    u.hash ||
    u.search ||
    !origins.some((v) => v && new URL(v.trim()).origin === u.origin)
  )
    throw new InputError("Origin belum diizinkan di .env")
  if (
    !["127.0.0.1", "localhost", "[::1]"].includes(u.hostname) &&
    u.protocol !== "https:" &&
    !/^10\.|^192\.168\.|^172\.(1[6-9]|2\d|3[01])\./.test(u.hostname)
  )
    throw new InputError("Gunakan HTTPS untuk server publik")
  return u.href.replace(/\/$/, "")
}
export async function request(
  url: string,
  token: string,
  signal: AbortSignal,
  body?: object,
  limit = 64000,
) {
  signal.throwIfAborted()
  const response = await fetch(url, {
    signal,
    method: body ? "POST" : "GET",
    redirect: "error",
    headers: {
      "Content-Type": "application/json",
      ...(token ? { Authorization: "Bearer " + token } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  })
  if (!response.ok || !response.body || Number(response.headers.get("content-length")) > limit) {
    await response.body?.cancel()
    throw Error("HTTP " + response.status)
  }
  let count = 0
  const chunks: Buffer[] = []
  for await (const data of response.body as any) {
    if ((count += data.length) > limit) throw Error("oversize")
    chunks.push(Buffer.from(data))
  }
  return Buffer.concat(chunks)
}
