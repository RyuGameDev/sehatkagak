import { test } from "node:test"
import assert from "node:assert/strict"
import { once } from "node:events"
import { mkdtempSync } from "node:fs"
import { createServer } from "node:http"
import { setTimeout as wait } from "node:timers/promises"
import { defaults } from "../config/settings.ts"
import { outcomes, type Outcome } from "../shared/catalog.ts"
import { catalogById, variants } from "../shared/stories.ts"
import { eligible, modelPlan, plan, type History } from "../backend/src/episodes/stories.ts"
import { fallback, validate } from "../backend/src/ai/providers.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { control } from "../backend/src/api/control.ts"
import type { Studio } from "../backend/src/api/studio.ts"

const secrets = { aiKey: "", larasToken: "", streamKey: "" }
const money = {
  variant: "WALLET",
  action: "XRAY",
  topic: "money",
  emotion: "amused",
  dialogue: "Yuk, bawa celengannya ke ruang rontgen.",
  diagnosisLabel: "Celengan kalah sama kos",
}
const ordinary = {
  action: "GENERAL",
  variant: "GENERAL",
  topic: "other",
  emotion: "confused",
  dialogue: "Sabunmu mungkin lagi latihan sulap.",
  diagnosisLabel: "Busa jago menghilang",
}
const strange = "Dok, kenapa sabun saya selalu hilang?"
const slang = "Dok, tiap awal pekan isi celenganku ludes buat kos."

test("model selection covers the entire catalog without a keyword or a rare draw", () => {
  const cfg = defaults()
  cfg.cinematic.rare = 1
  let pairs = 0
  for (const outcome of outcomes) {
    const choice = modelPlan(cfg, { text: strange, outcome })
    assert.equal(choice.selected, undefined)
    assert.deepEqual(
      choice.allowed,
      variants.filter((id) => catalogById[id].outcomes.includes(outcome)),
    )
    for (const id of choice.allowed) {
      const text = catalogById[id].complaint
      const p = { cfg, text, outcome, secrets, plan: choice }
      const line = fallback({ ...p, plan: { selected: id, allowed: [id] } })
      assert.equal(validate(JSON.stringify(line), p).variant, id)
      pairs++
    }
  }
  assert.equal(pairs, 59)
  const mixed = {
    text: "Dok, tiap Senin saldo saya habis buat bayar kos.",
    outcome: "RAWAT_INAP" as const,
  }
  const { allowed } = modelPlan(cfg, mixed)
  assert.ok(allowed.includes("BED_RUNAWAY") && allowed.includes("WALLET"))
  assert.equal(plan(cfg, mixed, { used: {} }, () => 0.05).selected, "WALLET")
})

test("general choices resolve to enabled neutral reactions and honor playback rules", () => {
  const cfg = defaults()
  const generic = { SEMBUH: "HAPPY_WALK", RAWAT_INAP: "BED_PUSH", DIRUJUK: "VAN" } as const
  for (const outcome of outcomes) {
    const match = { text: strange, outcome }
    const choice = modelPlan(cfg, match)
    const result = validate(JSON.stringify(ordinary), { ...match, plan: choice, cfg, secrets })
    assert.equal(result.isGeneral, true)
    assert.equal(result.variant, generic[outcome])
    assert.equal(result.diagnosisLabel, ordinary.diagnosisLabel)
    assert.equal(result.action, catalogById[generic[outcome]].action)
    const next = modelPlan(cfg, match, { used: {}, last: result.variant })
    assert.equal(next.general, "FACEPALM")
  }
  const request = { text: slang, outcome: "SEMBUH" as const }
  const tagged = modelPlan(cfg, request)
  assert.ok(!tagged.allowed.includes("VAN"))
  const vip = modelPlan(cfg, { ...request, forced: "DIRECTOR_CALL", event: "VIP" })
  assert.deepEqual(vip.allowed, ["VIP_CALL"])
  assert.equal(fallback({ ...request, cfg, secrets, plan: vip }).variant, "VIP_CALL")
  assert.throws(() => validate(JSON.stringify(ordinary), { ...request, cfg, secrets, plan: vip }))
  const recent = modelPlan(cfg, request, { used: { DOOR_JAM: Date.now() } })
  assert.ok(!recent.allowed.includes("DOOR_JAM"))
  cfg.cinematic.rare = 0
  cfg.cinematic.variants.WALLET.weight = 0
  cfg.cinematic.variants.HAPPY_WALK.enabled = false
  cfg.cinematic.variants.FACEPALM.tags = ["heart"]
  cfg.cinematic.scenes = cfg.cinematic.scenes.filter((scene) => scene !== "XRayRoom")
  const restricted = modelPlan(cfg, request)
  for (const id of ["WALLET", "HEART", "GAME", "CHICKEN", "HAPPY_WALK", "DOOR_JAM"] as const)
    assert.ok(!restricted.allowed.includes(id))
  assert.equal(restricted.general, undefined)
  assert.equal(
    validate(JSON.stringify(ordinary), { ...request, cfg, secrets, plan: restricted }).variant,
    undefined,
  )
})

test("model cannot change the outcome, invent a pair, ignore tags or switch to an unrelated topic", () => {
  const cfg = defaults()
  const match = { text: "Dok, saldo saya habis buat kos.", outcome: "SEMBUH" as const }
  const p = { ...match, cfg, secrets, plan: modelPlan(cfg, match) }
  for (const patch of [
    { variant: undefined },
    { variant: "UFO" },
    { variant: "GENERAL" },
    { action: "NORMAL_MEDICINE" },
    { variant: "VAN", action: "AMBULANCE" },
    { variant: "HEART" },
    { topic: "game" },
    { outcome: "DIRUJUK" },
    { diagnosisLabel: "Jempol kecanduan mabar" },
    { dialogue: "Saya periksa jempolmu, mabar terus sih." },
  ])
    assert.throws(() => validate(JSON.stringify({ ...money, ...patch }), p))
  cfg.cinematic.variants.WALLET.enabled = false
  assert.throws(() => validate(JSON.stringify(money), { ...p, plan: modelPlan(cfg, match) }))
  cfg.cinematic.variants.WALLET.enabled = true
  cfg.cinematic.variants.WALLET.tags = ["heart"]
  assert.throws(() => validate(JSON.stringify(money), { ...p, plan: modelPlan(cfg, match) }))
})

// Real provider, queue, moderation, validation and playback, with only the
// HTTP response and audio synthesized locally for repeatable tests.
async function harness() {
  const s = new Store(mkdtempSync("data/integration-model-"))
  const q = new Queue(s)
  const calls: { system: string; user: unknown }[] = []
  const responses: unknown[] = []
  const spoken: string[] = []
  const server = createServer(async (req, res) => {
    let data = ""
    for await (const b of req) data += b
    const [system, user] = JSON.parse(data).messages
    calls.push({ system: system.content, user: JSON.parse(user.content) })
    const value = responses.shift()
    const content = typeof value === "string" ? value : JSON.stringify(value)
    res.end(JSON.stringify({ message: { content } }))
  })
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  const address = server.address()
  assert.ok(address && typeof address !== "string")
  const old = process.env.AI_ORIGINS
  process.env.AI_ORIGINS = s.cfg.ai.baseURL = "http://127.0.0.1:" + address.port
  s.cfg.ai.provider = "ollama"
  s.cfg.game.idle = 0
  const p = new Pipeline(q, secrets)
  p.say = async (_id, text) => {
    spoken.push(text)
    return null
  }
  const settle = async () => {
    p.tick()
    for (let i = 0; i < 300 && p.live.size; i++) await wait(10)
    assert.equal(p.live.size, 0)
  }
  let n = 0
  function add(text: string, outcome: Outcome = "RAWAT_INAP") {
    const id = q.add({ username: "tes" + ++n, userId: "sim:" + n }, text)!
    s.run("UPDATE patients SET outcome=? WHERE id=?", outcome, id)
    return id
  }
  return {
    q,
    p,
    s,
    calls,
    responses,
    spoken,
    settle,
    add,
    close() {
      server.close()
      if (old === undefined) delete process.env.AI_ORIGINS
      else process.env.AI_ORIGINS = old
      p.stop()
      s.close()
    },
  }
}

test("Ollama controls queue selection through playback for slang and mixed contexts", async (t) => {
  const app = await harness()
  t.after(app.close)
  const { p, q, s, calls, responses, spoken, settle, add } = app
  assert.ok(!eligible(s.cfg, { text: slang, outcome: "RAWAT_INAP" }).includes("WALLET"))
  responses.push(money)
  const id = add(slang)
  await settle()
  const before = q.row(id)!.bundle
  await settle()
  assert.equal(q.row(id)!.bundle, before)
  assert.equal(calls.length, 1)
  const { system, user } = calls[0]
  assert.deepEqual(user, { keluhan: slang })
  for (const id of variants)
    assert.ok(system.includes(id + " | " + catalogById[id].action + " | "), id)
  assert.ok(!system.includes(catalogById.WALLET.diagnosis))
  assert.match(system, /VAN \| AMBULANCE \| TUTUP/)
  assert.match(system, /variant=GENERAL/)
  const b = p.packet(q.play()!)
  assert.equal(b.sceneSource, "ollama")
  assert.equal(b.variant, "WALLET")
  assert.equal(b.hasSetup, true)
  assert.equal(b.outcome, "RAWAT_INAP")
  assert.equal(b.scene, "XRayRoom")
  assert.equal(b.dialogue, money.dialogue)
  assert.equal(b.diagnosisLines.join(" "), money.diagnosisLabel)
  assert.deepEqual(spoken, [slang, money.dialogue])
  assert.equal(s.read<History>("storyHistory", { used: {} }).last, "WALLET")
  assert.ok(q.done(b.episodeId))
  const mixed = "Dok, tiap Senin saldo saya habis buat bayar kos."
  responses.push({ ...money, dialogue: "Biaya kosnya bikin dompet lemas? Yuk, ke rontgen." })
  const preview = (await control({ p, q, s } as Studio, {
    op: "testAI",
    text: mixed,
    outcome: "RAWAT_INAP",
  })) as any
  assert.equal(preview.variant, "WALLET")
  assert.equal(preview.sceneSource, "ollama")
  assert.equal(preview.outcome, "RAWAT_INAP")
  assert.equal(preview.sceneLabel, catalogById.WALLET.label)
  assert.equal(calls.length, 2)
  assert.ok(calls[1].system.includes("BED_RUNAWAY | HOSPITAL_BED | ingin"))
  assert.equal(s.read<History>("storyHistory", { used: {} }).last, "WALLET")
})

test("one correction for malformed JSON, then neutral fallback on invalid choices and no calls for safety", async (t) => {
  const app = await harness()
  t.after(app.close)
  const { p, q, calls, responses, spoken, settle, add } = app
  responses.push("{", ordinary)
  add(strange, "DIRUJUK")
  await settle()
  const first = p.packet(q.play()!)
  assert.equal(first.variant, "VAN")
  assert.equal(first.sceneSource, "ollama")
  assert.equal(first.isGeneral, true)
  assert.equal(first.hasSetup, false)
  assert.equal(first.diagnosisLabel, ordinary.diagnosisLabel)
  assert.equal(calls.length, 2)
  assert.match(calls[1].system, /Kirim ulang JSON lengkap/)
  assert.ok(q.done(first.episodeId))
  responses.push({ ...money, variant: "VAN", action: "AMBULANCE" }, { ...money, variant: "NOPE" })
  add(slang)
  await settle()
  const second = p.packet(q.play()!)
  assert.equal(second.sceneSource, "fallback")
  assert.equal(second.mockAI, true)
  assert.equal(second.variant, "BED_PUSH")
  assert.equal(second.hasSetup, false)
  assert.equal(second.outcome, "RAWAT_INAP")
  assert.equal(calls.length, 4)
  assert.ok(!spoken.includes(money.dialogue))
  assert.ok(q.done(second.episodeId))
  q.add({ userId: "safe", username: "safe" }, "Dok, saya nyeri dada")
  await settle()
  const safe = p.packet(q.play()!)
  assert.equal(safe.action, "NONE")
  assert.equal(safe.sceneSource, "safe")
  assert.equal(calls.length, 4)
})

test("two prefetched replies cannot bypass repeat prevention or reroll a patient's status", async (t) => {
  const app = await harness()
  t.after(app.close)
  const { p, q, calls, responses, settle, add } = app
  responses.push(money, money, {
    ...ordinary,
    topic: "money",
    dialogue: "Sus, biar dia istirahat dari tagihan kos.",
    diagnosisLabel: "Kos menyedot tabungan",
  })
  add(slang)
  add(slang)
  await settle()
  assert.equal(calls.length, 2)
  const first = p.packet(q.play()!)
  assert.equal(first.variant, "WALLET")
  assert.ok(q.done(first.episodeId))
  await settle()
  assert.equal(calls.length, 3)
  assert.match(calls[2].system, /WALLET \| XRAY \| TUTUP/)
  const second = p.packet(q.play()!)
  assert.equal(second.variant, "BED_PUSH")
  assert.equal(second.sceneSource, "ollama")
  assert.equal(second.outcome, "RAWAT_INAP")
  assert.equal(second.diagnosisLabel, "Kos menyedot tabungan")
})

test("a consultation still gets a model-written card when no treatment is available", async (t) => {
  const app = await harness()
  t.after(app.close)
  const { s, p, q, calls, responses, settle, add } = app
  s.cfg.game.actions = ["HOSPITAL_BED"]
  responses.push(ordinary)
  add(strange, "SEMBUH")
  await settle()
  const b = p.packet(q.play()!)
  assert.equal(calls.length, 1)
  assert.equal(b.sceneSource, "ollama")
  assert.equal(b.scene, "ConsultationRoom")
  assert.equal(b.action, "NONE")
  assert.equal(b.variant, "")
  assert.equal(b.dialogue, ordinary.dialogue)
  assert.equal(b.diagnosisLabel, ordinary.diagnosisLabel)
})

test("startup refreshes a legacy READY choice just once, keeping the original outcome", async (t) => {
  const app = await harness()
  t.after(app.close)
  const { s, q, responses, settle, add } = app
  responses.push(money, money)
  const id = add(slang)
  await settle()
  const old = JSON.parse(q.row(id)!.bundle)
  delete old.sceneSource
  s.run("UPDATE patients SET bundle=? WHERE id=?", JSON.stringify(old), id)
  new Pipeline(q, secrets).stop()
  assert.equal(q.row(id)?.status, "WAITING")
  assert.equal(q.row(id)?.outcome, "RAWAT_INAP")
  await settle()
  new Pipeline(q, secrets).stop()
  assert.equal(q.row(id)?.status, "READY")
  assert.equal(q.row(id)?.outcome, "RAWAT_INAP")
})
