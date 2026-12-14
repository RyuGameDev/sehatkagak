import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync, mkdtempSync } from "node:fs"
import { defaults, schema } from "../config/settings.ts"
import { Store } from "../backend/src/database/db.ts"
import { previousPrompt, defaultPrompt } from "../shared/catalog.ts"
import { gestureIds, registry, personalities } from "../shared/acting.ts"
import { shots, catalogById, variants } from "../shared/stories.ts"
import { actingPlan, shortlist } from "../backend/src/episodes/acting.ts"
import { validate, fallback, safety } from "../backend/src/ai/providers.ts"
import { eligible, plan } from "../backend/src/episodes/stories.ts"
import { fixtures } from "../scripts/phase3-cast.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { larasText } from "../backend/src/tts/providers.ts"
const secrets = { aiKey: "", larasToken: "", streamKey: "" }
function input() {
  return {
    cfg: defaults(),
    text: "Dok, saldo saya tinggal lima ribu.",
    outcome: "SEMBUH" as const,
    secrets,
    plan: { selected: "WALLET" as const, allowed: ["WALLET" as const] },
  }
}
test("phase 3 uses a shared gesture registry and every physical ID has a handler", () => {
  const sources = ["characters/acting_controller.gd", "animations/dialogue.gd"]
    .map((p) => readFileSync("game/" + p, "utf8"))
    .join(" ")
  assert.equal(gestureIds.length, 26)
  assert.equal(Object.keys(registry.expressions).length, 14)
  for (const id of gestureIds) {
    const g = registry.gestures[id]
    assert.ok(
      g.duration > 0 && g.cooldown > 0 && g.blendIn + g.blendOut < 1 && g.poses.includes("sit"),
    )
    assert.ok(sources.includes('"' + id + '"'), id)
  }
})
test("invalid acting hints do not replace a valid doctor's response", () => {
  const p = input(),
    line = fallback(p),
    cue = { id: "RAISE_EYEBROW", at: 0.1, intensity: 0.89 }
  const get = (data: object) => validate(JSON.stringify({ ...line, ...data }), p)
  for (const data of [
    { gestures: [{ ...cue, id: "exec" }] },
    { gestures: [{ ...cue, at: 1.12 }] },
    { gestures: [{ ...cue, intensity: -0.1 }] },
    { gestures: [{ ...cue, x: 3 }] },
    { cameraHint: "EXTERIOR_WIDE" },
    { patientReaction: "BLAST" },
  ])
    assert.deepEqual(get(data), line)
  const good = get({ gestures: [cue], patientReaction: "EMBARRASSED", cameraHint: "DOCTOR_MEDIUM" })
  assert.equal(good.gestures?.[0].id, cue.id)
  assert.equal(actingPlan(p.cfg, p.text, good, { duration: 3 }, { duration: 5 }).speak[0].at, 0.5)
  for (const bad of [
    { emotion: "surprised!" },
    { dialogue: "Buka backend untuk melihat layar dompet." },
    { action: "AMBULANCE" },
    { x: 123 },
    { code: "hello" },
  ])
    assert.throws(() => get(bad))
  p.cfg.cinematic.metadata = false
  assert.deepEqual(get({ gestures: [cue] }), line)
  assert.ok(shortlist(p.cfg, "WALLET").length < 12)
})
test("26 compatible dialogue setups, cue timing, and a restrained safety plan", () => {
  const cfg = defaults()
  assert.deepEqual(new Set(fixtures.map((r) => r[0])), new Set(variants))
  for (const [id, , , text] of fixtures) {
    const story = catalogById[id],
      outcome = story.outcomes[0]
    const allowed = eligible(cfg, { text, outcome, forced: story.action })
    assert.ok(allowed.includes(id))
    const p = { text, cfg, secrets, outcome, plan: { selected: id, allowed } }
    const line = fallback(p)
    if (id === "GOLD_CHAIR") assert.match(line.dialogue, /lift VIP/)
    assert.doesNotThrow(() => validate(JSON.stringify(line), p), id + " " + line.dialogue)
    for (const n of [0.38, 1.8, 3.95, 7.12]) {
      const result = actingPlan(cfg, text, line, { duration: n }, { duration: n + 0.1 })
      assert.deepEqual(actingPlan(cfg, text, line, { duration: n }, { duration: n + 0.1 }), result)
      for (const [i, keys] of [result.listen, result.speak].entries())
        for (const [j, key] of keys.entries()) {
          assert.ok(key.at >= 0 && key.at + key.duration <= n + 0.1 * i + 1e-7)
          if (j > 0) assert.ok(keys[j - 1].at + keys[j - 1].duration <= key.at)
        }
      assert.ok(result.doctor.every((k) => shots.some((s) => s === k.shot)))
    }
  }
  const calm = actingPlan(cfg, "", safety, null, null, true)
  assert.equal(calm.reaction, "neutral")
  assert.deepEqual(
    calm.speak.map((k) => k.id),
    ["NOD_HEAD"],
  )
  assert.equal(calm.guest.length, 1)
})
test("old personalities, editable prompts and new studio settings survive database migration", () => {
  const dir = mkdtempSync("data/integration-migrate-")
  let db = new Store(dir)
  const old = structuredClone(db.cfg) as any
  delete old.cinematic.intensity
  old.game.personality = "Dokter capek shift malam"
  old.ai.prompt = previousPrompt
  db.write("settings", old)
  db.close()
  db = new Store(dir)
  assert.equal(db.cfg.game.personality, "EXHAUSTED")
  assert.equal(db.cfg.ai.prompt, defaultPrompt)
  db.cfg.cinematic.crowd = 2
  db.cfg.ai.prompt = "Gunakan kalimat singkat yang santai untuk setiap adegan."
  db.write("settings", db.cfg)
  db.close()
  db = new Store(dir)
  assert.ok(db.cfg.ai.prompt.startsWith("Gunakan kalimat"))
  assert.equal(db.cfg.cinematic.crowd, 2)
  for (const key of personalities) {
    db.cfg.game.personality = key
    assert.equal(schema.parse(db.cfg).game.personality, key)
  }
  db.cfg.cinematic.crowd = 45
  assert.throws(() => schema.parse(db.cfg))
  db.close()
})
test("only the doctor gets phrase breaks, preserving abbreviations, amounts and viewer text", () => {
  const original = "Lho?!Saya dr. Bimo. Saldo Rp. 5.000,ya?"
  assert.equal(larasText(original, "doctor_male"), "Lho?!\nSaya dr. Bimo.\nSaldo Rp. 5.000, ya?")
  assert.equal(larasText(original, "patient_female"), original)
})
test("changing acting controls reuses the READY audio and the original viewer comment", async () => {
  const db = new Store(mkdtempSync("data/integration-acting-")),
    q = new Queue(db)
  const p = new Pipeline(q, secrets)
  try {
    const txt = input().text
    q.add({ username: "uji", userId: "mock:66" }, txt, undefined, "XRAY")
    const user = q.prepare(1)!
    await p.build(
      user,
      new AbortController(),
      plan(db.cfg, { text: txt, outcome: user.outcome, forced: "XRAY" }, { used: {} }),
    )
    const row = q.row(1)!
    assert.equal(row.status, "READY")
    const prev = p.packet(row)
    assert.equal(prev.originalComment, txt)
    assert.equal(prev.acting.first, prev.a.duration)
    assert.equal(prev.acting.second, prev.b.duration)
    const cfg = structuredClone(db.cfg)
    cfg.cinematic.dynamic = false
    cfg.cinematic.intensity = 0.51
    cfg.cinematic.listen = false
    cfg.cinematic.pacing = "CUSTOM"
    cfg.cinematic.normal = 3.11
    cfg.cinematic.special = 4.25
    cfg.game.entry = 1.23
    p.update(cfg, secrets)
    const after = p.packet(q.row(1)!)
    assert.equal(after.entry, 1.23)
    assert.equal(after.duration, 3.11)
    assert.equal(after.a.key, prev.a.key)
    assert.equal(after.b.key, prev.b.key)
    assert.equal(after.acting.doctor.length, 1)
    assert.equal(q.row(1)!.status, "READY")
    assert.ok(p.audio.seconds > 0 && p.audio.firstAudioMs > 0)
  } finally {
    p.stop()
    db.close()
  }
})
