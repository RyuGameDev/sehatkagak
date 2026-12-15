import { test } from "node:test"
import { createServer } from "node:http"
import { once } from "node:events"
import assert from "node:assert/strict"
import { defaults } from "../config/settings.ts"
import { catalogById, variants, type Variant } from "../shared/stories.ts"
import { mkdtempSync } from "node:fs"
import { control } from "../backend/src/api/control.ts"
import type { Studio } from "../backend/src/api/studio.ts"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { ids, outcomes, samples } from "../shared/catalog.ts"
import { cast } from "../scripts/phase4-cast.ts"
import { eligible, plan } from "../backend/src/episodes/stories.ts"
import { comment, doctorBubble } from "../backend/src/episodes/dialogue.ts"
import {
  directorLine,
  fallback,
  validate,
  OllamaCloudProvider,
} from "../backend/src/ai/providers.ts"
import { matchesComplaint } from "../backend/src/ai/lines.ts"

const secrets = { aiKey: "", larasToken: "", streamKey: "" }
const cfg = defaults()
const history = { used: {} }

test("all 25 Studio examples match the spoken setup and card, even without a forced action", () => {
  for (const [id, , , raw] of cast("full")) {
    const story = catalogById[id]
    const text = comment(raw, cfg).displayedComment
    assert.equal(text, story.complaint, id)
    assert.ok(matchesComplaint(id, text), id)
    const phone = directorLine(id, text)
    assert.equal(phone, story.call)
    if (phone) assert.ok(doctorBubble(phone, cfg), id)
    for (const outcome of story.outcomes) {
      const choice = plan(cfg, { text, outcome }, history, () =>
        story.rarity === "RARE" ? 0 : 0.99,
      )
      assert.equal(choice.selected, id, id + " " + outcome)
      const p = { cfg, secrets, text, outcome, plan: choice }
      const reply = fallback(p)
      assert.equal(reply.diagnosisLabel, story.diagnosis, id)
      assert.equal(reply.dialogue, story.cue, id)
      assert.deepEqual(validate(JSON.stringify(reply), p), reply)
    }
  }
})

test("unrelated rare draws, different outcomes and keyword fragments cannot invent a subplot", () => {
  assert.equal(
    plan(
      cfg,
      { text: "Dok, aku lupa jalan pulang habis lembur di kantor.", outcome: "DIRUJUK" },
      history,
      () => 0,
    ).selected,
    "VAN",
  )
  assert.equal(
    plan(cfg, { text: "Dok, aku lupa sama mantan.", outcome: "SEMBUH" }, history, () => 0.97)
      .selected,
    "HEART",
  )
  for (const [text, id] of [
    ["Dok, hari ini aku main hujan sama adik.", "GAME"],
    ["Dok, tadi siang lewat kantor.", "VICTORY_POSE"],
    ["Dok, kulkas saya warna ungu.", "HOTLINE"],
    ["Dok, ganti sepatu dong.", "SHIFT_SWAP"],
    ["Dok, uang buat beli ayam habis.", "CHICKEN"],
    ["Dok, kucingku suka tidur.", "CIRCUS"],
  ] as const) {
    for (const outcome of catalogById[id].outcomes)
      assert.ok(!eligible(cfg, { text, outcome }, history).includes(id), id)
  }
  for (const outcome of outcomes) {
    const request = { text: "Dok, saldo saya tinggal lima ribu.", outcome }
    for (const roll of [0, 0.08, 0.5, 0.99])
      assert.equal(plan(cfg, request, history, () => roll).selected, "WALLET")
    const forced = plan(cfg, { ...request, event: "VIP", forced: "DIRECTOR_CALL" }, history)
    assert.equal(forced.selected, "VIP_CALL")
    const reply = fallback({ ...request, plan: forced, cfg, secrets })
    assert.match(reply.dialogue, /dompet/i)
    assert.doesNotMatch(reply.dialogue + directorLine(forced.selected, request.text), /keponakan/i)
    assert.equal(reply.diagnosisLabel, catalogById.WALLET.diagnosis)
  }
})

test("live choices across all outcomes keep the visible complaint and a playable reply", () => {
  for (const text of [
    ...samples,
    ...variants.map((id) => catalogById[id].complaint),
    "Dok, kenapa ya?",
    "Dok, ini kok kepot…",
  ]) {
    for (const outcome of outcomes)
      for (const roll of [0, 0.48, 0.99]) {
        const choice = plan(cfg, { text, outcome }, history, () => roll)
        const id = choice.selected!
        assert.ok(id, text)
        const p = {
          cfg,
          secrets,
          text,
          outcome,
          plan: choice,
          cutJoke: text.endsWith("…"),
        }
        const reply = fallback(p)
        assert.ok(catalogById[id].outcomes.includes(outcome))
        assert.ok(
          matchesComplaint(id, text) || ["FACEPALM", "HAPPY_WALK", "BED_PUSH", "VAN"].includes(id),
          id + " " + text,
        )
        assert.doesNotThrow(
          () => validate(JSON.stringify(reply), p),
          id + " " + text + " " + reply.dialogue + " " + reply.diagnosisLabel,
        )
      }
  }
})

test("reject an unrelated provider label or spoken topic while preserving original wordplay", () => {
  const cases: [Variant, string, string][] = [
    ["WALLET", "Mantan masih menumpang", "Saya lihat jempolmu dulu. Main game terus, sih."],
    ["HOTLINE", "Kalah pamor sama kucing", "Waduh, topinya masih sempit?"],
    ["CHICKEN", "Dompet tinggal debu", "Yuk, kita rontgen isi dompetnya."],
    ["GAME", "Kulkas jatah bersama", "Itu perutnya kok berkokok?"],
  ]
  for (const [id, wrongCard, wrongLine] of cases) {
    const text = catalogById[id].complaint
    const p = {
      cfg,
      text,
      outcome: catalogById[id].outcomes[0],
      plan: { selected: id, allowed: [id] },
      secrets,
    }
    const reply = fallback(p)
    for (const patch of [{ diagnosisLabel: wrongCard }, { dialogue: wrongLine }])
      assert.throws(() => validate(JSON.stringify({ ...reply, ...patch }), p), /Topik/)
    const own = { ...reply, diagnosisLabel: "Nasib sedang uji coba" }
    assert.deepEqual(validate(JSON.stringify(own), p), own)
  }
})

test("a same-action topic mismatch gets one Ollama retry without leaking a scripted answer", async () => {
  const prompts: string[] = []
  const local = defaults()
  const request = {
    cfg: local,
    text: catalogById.WALLET.complaint,
    outcome: "SEMBUH" as const,
    secrets,
    plan: { selected: "WALLET" as const, allowed: ["WALLET" as const] },
  }
  const provider = new OllamaCloudProvider()
  const server = createServer(async (req, res) => {
    let body = ""
    for await (const chunk of req) body += chunk
    prompts.push(JSON.parse(body).messages[0].content)
    const reply = {
      ...fallback(request),
      dialogue: "Coba dompetnya ikut masuk ruang rontgen, ya.",
      diagnosisLabel: prompts.length === 2 ? "Isi dompet tinggal angin" : "Jempol kecanduan mabar",
    }
    res.end(JSON.stringify({ message: { content: JSON.stringify(reply) } }))
  })
  const old = process.env.AI_ORIGINS
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  try {
    const addr = server.address()
    assert.ok(addr && typeof addr !== "string")
    local.ai.provider = "ollama"
    process.env.AI_ORIGINS = local.ai.baseURL = "http://127.0.0.1:" + addr.port
    const corrected = await provider.generate(request, AbortSignal.timeout(6000))
    assert.equal(corrected.diagnosisLabel, "Isi dompet tinggal angin")
    assert.equal(prompts.length, 2)
    assert.match(prompts[1], /topiknya berganti/)
    assert.ok(!prompts[0].includes(catalogById.WALLET.diagnosis))
    await assert.rejects(provider.generate(request, AbortSignal.timeout(6000)), /Topik/)
    assert.equal(prompts.length, 4)
  } finally {
    if (old === undefined) delete process.env.AI_ORIGINS
    else process.env.AI_ORIGINS = old
    server.close()
  }
})

test("every manual action queues a matching example at normal and minimum comment lengths", async () => {
  const s = new Store(mkdtempSync("data/integration-examples-"))
  const q = new Queue(s)
  const studio = { s, q, sync() {} } as Studio
  try {
    for (const limit of [150, 15]) {
      s.cfg.game.maxComment = limit
      for (const action of ids) {
        await control(studio, { op: "action", action })
        const row = s.get(
          "SELECT moderatedComment AS text, forced FROM patients ORDER BY id DESC LIMIT 1",
        )
        assert.equal(row.forced, action)
        assert.ok(row.text.length <= limit)
        assert.ok(
          variants.some(
            (id) => catalogById[id].action === action && matchesComplaint(id, row.text),
          ),
          action + " " + row.text,
        )
      }
    }
  } finally {
    s.close()
  }
})
