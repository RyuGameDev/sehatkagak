import test from "node:test"
import assert from "node:assert/strict"
import { mkdtempSync, readFileSync } from "node:fs"
import { setTimeout as sleep } from "node:timers/promises"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { analyze } from "../backend/src/tts/providers.ts"
import { validate } from "../backend/src/ai/providers.ts"
const k = { aiKey: "", larasToken: "", streamKey: "" }
async function settle(pipe: Pipeline) {
  pipe.tick()
  for (let i = 0; i < 500 && pipe.live.size; i++) await sleep(25)
  assert.equal(pipe.live.size, 0)
}
test("offline prefetch, audio levels, rank change, version and restart", async () => {
  const dir = mkdtempSync("data/test-"),
    q = new Queue(new Store(dir)),
    p = new Pipeline(q, k)
  q.bulk(6, true)
  await settle(p)
  assert.equal(q.counts().ready, 3)
  const current = q.play()!,
    b = p.packet(current)
  assert.equal(b.originalComment, current.originalComment)
  assert.ok(b.a.levels.some((n: number) => n >= 25))
  assert.equal(analyze(readFileSync(dir + "/audio/" + b.a.key + ".wav")).duration, b.a.duration)
  const ready = q.row(2)?.bundle
  q.manage("first", 6)
  await settle(p)
  assert.equal(q.row(2)?.bundle, ready)
  assert.equal(q.row(6)?.status, "READY")
  assert.equal(q.active?.id, current.id)
  const cfg = structuredClone(q.s.cfg)
  cfg.game.difficulty = "HARD"
  p.update(cfg, k)
  assert.equal(q.row(2)?.status, "WAITING")
  assert.equal(q.active?.bundle, current.bundle)
  p.stop()
  await sleep(100)
  q.s.close()
  const r = new Queue(new Store(dir))
  assert.equal(r.s.cfg.game.difficulty, "HARD")
  assert.equal(r.row(1)?.status, "READY")
  r.s.close()
})
test("AI timeout, TTS subtitle failure, safe path", async () => {
  const q = new Queue(new Store(mkdtempSync("data/test-"))),
    p = new Pipeline(q, k)
  p.fault = { ai: true, tts: true }
  q.bulk(1)
  q.add({ userId: "u", username: "u" }, "Dok, saya nyeri dada")
  await settle(p)
  assert.equal(q.counts().ready, 2)
  assert.equal(p.ai.calls, 1)
  const b = p.packet(q.row(2)!)
  assert.equal(b.a, null)
  assert.equal(b.action, "NONE")
  assert.equal(b.outcome, null)
  assert.match(b.dialogue, /darurat/)
  assert.throws(() =>
    validate(JSON.stringify({ ...b, outcome: "SEMBUH" }), {
      text: "abc",
      outcome: "DIRUJUK",
      cfg: q.s.cfg,
      secrets: k,
    }),
  )
  p.stop()
  q.s.close()
})
