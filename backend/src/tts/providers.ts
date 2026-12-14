import { personas } from "../../../shared/acting.ts"
import { Worker } from "node:worker_threads"
import { readFile, stat, writeFile, mkdir, unlink, readdir, rename } from "node:fs/promises"
import { join } from "node:path"
import { randomUUID } from "node:crypto"
import { digest } from "../moderation/index.ts"
import { endpoint, request, type Secrets } from "../episodes/jobs.ts"
import type { Config } from "../../../config/settings.ts"
import type { voices } from "../../../shared/catalog.ts"

export type Voice = (typeof voices)[number]
export type Clip = { key: string; duration: number; levels: number[]; mock: boolean }
export interface TTSProvider {
  synth(text: string, id: Voice, c: Config, k: Secrets, s: AbortSignal): Promise<Buffer>
  health(c: Config, k: Secrets, s: AbortSignal): Promise<boolean>
}
export function wav(pcm: Buffer, rate: number) {
  const h = Buffer.alloc(44)
  h.write("RIFF")
  h.writeUInt32LE(pcm.length + 36, 4)
  h.write("WAVEfmt ", 8)
  h.writeUInt32LE(16, 16)
  h.writeUInt16LE(1, 20)
  h.writeUInt16LE(1, 22)
  h.writeUInt32LE(rate, 24)
  h.writeUInt32LE(rate * 2, 28)
  h.writeUInt16LE(2, 32)
  h.writeUInt16LE(16, 34)
  h.write("data", 36)
  h.writeUInt32LE(pcm.length, 40)
  return Buffer.concat([h, pcm])
}
export function analyze(buf: Buffer) {
  if (buf.toString("ascii", 0, 4) !== "RIFF" || buf.toString("ascii", 8, 12) !== "WAVE")
    throw Error("WAV")
  let rate = 0,
    pcm = Buffer.alloc(0) as Buffer
  for (let pos = 12; pos + 8 <= buf.length;) {
    const tag = buf.toString("ascii", pos, pos + 4),
      len = buf.readUInt32LE(pos + 4)
    pos += 8
    if (pos + len > buf.length) throw Error("WAV truncated")
    if (tag === "fmt ") {
      if (
        len < 16 ||
        buf.readUInt16LE(pos) !== 1 ||
        buf.readUInt16LE(pos + 2) !== 1 ||
        buf.readUInt16LE(pos + 14) !== 16
      )
        throw Error("PCM16 mono")
      rate = buf.readUInt32LE(pos + 4)
    }
    if (tag === "data") pcm = buf.subarray(pos, pos + len)
    pos += len + (len % 2)
  }
  const duration = pcm.length / 2 / rate
  if (rate < 8000 || rate > 48000 || pcm.length % 2 || duration < 0.1 || duration > 45)
    throw Error("WAV duration")
  let peak = 0
  for (let i = 0; i < pcm.length; i += 2) peak = Math.max(peak, Math.abs(pcm.readInt16LE(i)))
  if (peak < 32) throw Error("Silent WAV")
  const gain = Math.min(4, 28700 / peak),
    levels: number[] = []
  const span = Math.floor(rate / 25) * 2
  for (let i = 0; i < pcm.length; i += span) {
    let power = 0
    for (let j = i; j < Math.min(i + span, pcm.length); j += 2) {
      const v = Math.round(pcm.readInt16LE(j) * gain)
      pcm.writeInt16LE(v, j)
      power += v * v
    }
    levels.push(Math.min(100, Math.round(Math.sqrt((2 * power) / span) / 72)))
  }
  return { duration, levels, bytes: wav(pcm, rate) }
}
const idleWorkers: Worker[] = []
function releaseWorker(worker: Worker) {
  if (idleWorkers.length >= 4) {
    void worker.terminate()
    return
  }
  idleWorkers.push(worker)
  worker.unref()
}
export class MockTTSProvider implements TTSProvider {
  async health() {
    return true
  }
  async synth(text: string, id: Voice, c: Config, k: Secrets, s: AbortSignal) {
    s.throwIfAborted()
    return new Promise<Buffer>((resolve, reject) => {
      const worker =
        idleWorkers.pop() ?? new Worker(new URL("./mock.mjs", import.meta.url), { execArgv: [] })
      worker.ref()
      const fail = (err: Error) => {
        s.removeEventListener("abort", stop)
        reject(err)
        void worker.terminate()
      }
      const stop = () => fail(Error("cancelled"))
      s.addEventListener("abort", stop, { once: true })
      worker.once("error", fail)
      worker.once("message", ({ pcm, rate }) => {
        s.removeEventListener("abort", stop)
        worker.off("error", fail)
        resolve(wav(Buffer.from(pcm), rate))
        releaseWorker(worker)
      })
      worker.postMessage({ text, id })
    })
  }
}
function reference(c: Config, id: Voice) {
  const expressive =
    c.tts.style === "expressive" || (c.tts.style === "auto" && personas[c.game.personality][6])
  return (id.startsWith("doctor") && expressive && c.tts.expressive) || c.tts.registry[id].path
}
// Keep one WAV per turn. A line break marks a breath without adding SSML or a second request.
export function larasText(text: string, id: Voice) {
  if (!id.startsWith("doctor")) return text
  return text
    .replace(/([.!?,])(?=[A-Za-z])/g, "$1 ")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/(?<!\b(?:dr|drg|rs|rp|no|prof)\.)(?<=[.!?]) (?=[A-Za-z])/gi, "\n")
}
export class LarasTTSProvider implements TTSProvider {
  async health(c: Config, k: Secrets, s: AbortSignal) {
    const buf = await request(endpoint("tts", c) + "/health", k.larasToken, s)
    return JSON.parse(buf.toString()).ok === true
  }
  async synth(text: string, id: Voice, c: Config, k: Secrets, s: AbortSignal) {
    const voice = reference(c, id)
    text = larasText(text, id)
    return request(
      endpoint("tts", c) + "/tts",
      k.larasToken,
      s,
      { text, ...(voice ? { voice } : {}), takes: c.tts.takes },
      4700000,
    )
  }
}
export function choose(c: Config): TTSProvider {
  return c.tts.provider === "laras" ? new LarasTTSProvider() : new MockTTSProvider()
}
export class AudioCache {
  dir: string
  hits = 0
  synthMs = 0
  firstAudioMs = 0
  seconds = 0
  rendered = 0
  misses = 0
  size = 0
  constructor(base: string) {
    this.dir = join(base, "audio")
  }
  async clip(text: string, id: Voice, c: Config, k: Secrets, s: AbortSignal, mock = false) {
    const provider = mock ? new MockTTSProvider() : choose(c)
    const isMock = provider instanceof MockTTSProvider
    const key = digest(
      JSON.stringify([
        "v3",
        isMock ? text : larasText(text, id),
        id,
        c.tts.registry[id],
        reference(c, id),
        c.tts.takes,
        isMock ? "mock" : c.tts.baseURL,
      ]),
    )
    const path = join(this.dir, key + ".wav")
    await mkdir(this.dir, { recursive: true, mode: 0o700 })
    try {
      if (Date.now() - (await stat(path)).mtimeMs < c.tts.ttlHours * 36e5) {
        const { duration, levels } = analyze(await readFile(path))
        this.hits++
        return { key, duration, levels, mock: isMock, cached: true }
      }
    } catch {}
    this.misses++
    const start = performance.now()
    const { bytes, duration, levels } = analyze(await provider.synth(text, id, c, k, s))
    const ms = performance.now() - start
    if (!this.rendered) this.firstAudioMs = ms
    this.rendered++
    this.synthMs += ms
    this.seconds += duration
    s.throwIfAborted()
    const tmp = path + "." + randomUUID() + ".tmp"
    await writeFile(tmp, bytes, { flag: "wx", mode: 0o600 })
    await rename(tmp, path)
    this.size += bytes.length
    return { key, duration, levels, mock: isMock, cached: false }
  }
  async clean(cfg: Config, pinned: Set<string>, all = false) {
    const entries = await readdir(this.dir).catch(() => [] as string[])
    let sum = 0
    const files = []
    for (const name of entries)
      if (/^[a-f0-9]{64}\.wav(?:\.[a-f0-9-]+\.tmp)?$/.test(name)) {
        const path = join(this.dir, name),
          f = await stat(path).catch(() => null)
        if (f) {
          sum += f.size
          files.push({ name, path, size: f.size, time: f.mtimeMs })
        }
      }
    for (const f of files.sort((a, b) => a.time - b.time)) {
      if (
        pinned.has(f.name.slice(0, 64)) ||
        (Date.now() - f.time < 10000 && (!all || f.name.endsWith(".tmp")))
      )
        continue
      if (
        all ||
        f.name.endsWith(".tmp") ||
        sum > cfg.tts.cacheMB * 1048576 ||
        Date.now() - f.time > cfg.tts.ttlHours * 36e5
      ) {
        await unlink(f.path)
          .then(() => (sum -= f.size))
          .catch(() => {})
      }
    }
    this.size = sum
  }
}
