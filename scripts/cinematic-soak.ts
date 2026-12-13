import { createServer } from "node:http"
import { once } from "node:events"
import { spawn } from "node:child_process"
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs"
import { resolve, join } from "node:path"
import { setTimeout as sleep } from "node:timers/promises"
import assert from "node:assert/strict"
import { Studio, token } from "../backend/src/api/studio.ts"
import { gift } from "../backend/src/events/gifts.ts"
import { eligible } from "../backend/src/episodes/stories.ts"
import type { Variant } from "../shared/stories.ts"

const folder = mkdtempSync(resolve("data/integration-soak-"))
const server = createServer().listen(0, "127.0.0.1")
await once(server, "listening")
const port = String((server.address() as any).port)
process.env.DEMO = "0"
const app = new Studio(folder, server, token(), "http://127.0.0.1:" + port)
const { s, q, hub, p } = app
s.cfg.ai.provider = "mock"
s.cfg.tts.provider = "mock"
s.cfg.game.idle = 0
// Force subtitle mode to decouple simulated time from the real audio clock.
p.fault.tts = true
const target = Number(process.argv[2] || 100)
q.bulk(target + 4)
const win = process.platform === "win32"
const bin =
  process.env.GODOT_BIN ||
  resolve(win ? "tools/Godot_v4.8-stable_win64.exe" : "tools/Godot_v4.8-stable_linux.x86_64")
const game = spawn(
  bin,
  [
    "--path",
    "game",
    "--fixed-fps",
    "2",
    "--audio-driver",
    "Dummy",
    "--rendering-method",
    "gl_compatibility",
    "--rendering-driver",
    win ? "opengl3_angle" : "opengl3",
    "--log-file",
    join(folder, "game.log"),
  ],
  {
    env: {
      ...process.env,
      RS_PORT: port,
      RS_GAME_TOKEN: app.gameKey,
      RS_DATA: folder,
      ADMIN_TOKEN: "",
      LARAS_TOKEN: "",
      OLLAMA_API_KEY: "",
      STREAM_KEY: "",
    },
    stdio: "ignore",
  },
)
const samples = []
const start = Date.now()
const tick = setInterval(() => app.tick(), 16),
  meter = setInterval(() => app.meter(), 1000)
let lastId = 0,
  last: Variant | undefined,
  action = "",
  gifted = 0,
  repeats = 0,
  lastCompleted = 0
try {
  while (Date.now() - start < 240000) {
    await sleep(65)
    const r = app.status()
    if (game.exitCode !== null) throw Error("Renderer exited early")
    if (r.active && r.active.id !== lastId) {
      const a = r.active
      if (a.action === action && last) {
        const pool = eligible(
          s.cfg,
          { outcome: a.outcome, text: a.comment, forced: q.row(a.id)?.forced },
          { last, used: {} },
        )
        if (pool.length && !pool.includes(a.variant)) repeats++
      }
      last = a.variant
      action = a.action
      lastId = a.id
      if (r.total === 4 || r.total === 44) {
        const candidate = q.list(5)[4]
        gift(q, candidate, {
          eventId: "fixture" + a.id,
          giftId: "virtual",
          coins: 30,
          repeat: 1,
          final: true,
        })
        assert.equal(q.active!.id, a.id)
        assert.equal(q.list(1)[0].id, candidate.id)
        gifted++
      }
    }
    if (lastCompleted !== r.total) {
      lastCompleted = r.total
      samples.push({
        count: r.total,
        variant: last,
        nodes: r.nodes,
        staticMiB: r.gameMemory / 2 ** 20,
        rssMiB: r.rss / 2 ** 20,
        prepared: r.prepared,
        ready: r.ready,
      })
      if (r.total % 20 === 0) console.log(samples.at(-1))
      if (r.total >= target) break
    }
  }
  const late = samples.slice(20)
  const mean = (rows: typeof late) => rows.reduce((s, v) => s + v.staticMiB, 0) / rows.length
  const drift = mean(late.slice(-12)) - mean(late.slice(0, 12))
  const summary = {
    total: lastCompleted,
    gifted,
    repeats,
    drift,
    nodes: [Math.min(...late.map((r) => r.nodes)), Math.max(...late.map((r) => r.nodes))],
  }
  console.log(folder, summary)
  writeFileSync(join(folder, "soak.json"), JSON.stringify({ summary, samples }, null, 2))
  assert.ok(lastCompleted >= target)
  assert.equal(s.get("SELECT count(*) n FROM patients WHERE status='FAILED'").n, 0)
  assert.ok(drift < 3)
  assert.ok(
    !/SCRIPT ERROR|^ERROR|Cutscene watchdog/m.test(readFileSync(join(folder, "game.log"), "utf8")),
  )
} finally {
  clearInterval(tick)
  clearInterval(meter)
  app.boot = false
  hub.send({ type: "stop" })
  p.stop()
  await sleep(700)
  if (game.exitCode === null) game.kill()
  hub.close()
  server.close()
  s.close()
}
