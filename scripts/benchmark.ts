import { readFileSync, writeFileSync, existsSync } from "node:fs"
import { setTimeout as sleep } from "node:timers/promises"
import { join } from "node:path"
import { cpus } from "node:os"
if (existsSync(".env")) process.loadEnvFile()
const root = process.env.RS_DATA || "data"
const token = process.env.ADMIN_TOKEN || readFileSync(join(root, "admin.token"), "utf8").trim()
const count = Number(process.argv[2] || 60)
if (!Number.isInteger(count) || count < 5 || count > 7200) throw Error("Durasi benchmark 5–7200 detik")
async function request(path: string) {
  const response = await fetch("http://127.0.0.1:" + (process.env.PORT || 3210) + "/api/" + path, {
    headers: { Authorization: "Bearer " + token },
  })
  if (!response.ok) throw Error("Status tidak tersedia")
  return response.json() as Promise<any>
}
const c = (await request("config")).config
type Numeric =
  | "fps"
  | "ms"
  | "hostCpu"
  | "ramGiB"
  | "rssMiB"
  | "godotStaticMiB"
  | "missed"
  | "encoderLost"
  | "total"
  | "time"
const rows: Array<Record<Numeric, number> & { stream: string; renderer: string; phase: string }> = []
for (let i = 0; i < count; i++) {
  const s = await request("status")
  if (!s.game || !s.renderer || !s.fps) throw Error("Menunggu renderer grafis dan heartbeat FPS")
  rows.push({
    time: s.now,
    fps: s.fps,
    ms: s.frameMs,
    hostCpu: s.cpu,
    ramGiB: s.ram / 2 ** 30,
    rssMiB: s.rss / 2 ** 20,
    godotStaticMiB: s.gameMemory / 2 ** 20,
    missed: s.dropped,
    encoderLost: s.lost,
    phase: s.phase,
    stream: s.stream,
    renderer: s.renderer,
    total: s.total,
  })
  if (i + 1 < count) await sleep(1000)
}
const stats = (key: Numeric) => {
  const a = rows.map((r) => Number(r[key])).sort((a, b) => a - b)
  return {
    avg: +(a.reduce((x, y) => x + y, 0) / a.length).toFixed(2),
    min: +a[0].toFixed(2),
    p95: +a[Math.ceil(0.95 * a.length) - 1].toFixed(2),
    max: +a[a.length - 1].toFixed(2),
  }
}
const summary = {
  vCPU: cpus().length,
  renderer: rows[0].renderer,
  settings: c.perf,
  samples: count,
  output: [...new Set(rows.map((r) => r.stream))],
  fps: stats("fps"),
  frameMs: stats("ms"),
  cpu: stats("hostCpu"),
  ram: stats("ramGiB"),
  node: stats("rssMiB"),
  godotStatic: stats("godotStaticMiB"),
  missed: rows.at(-1)!.missed - rows[0].missed,
  encoderLost: rows.at(-1)!.encoderLost - rows[0].encoderLost,
  episodes: rows.at(-1)!.total - rows[0].total,
}
console.log(summary)
writeFileSync(join(root, "benchmark-" + Date.now() + ".json"), JSON.stringify({ summary, rows }, null, 2))
