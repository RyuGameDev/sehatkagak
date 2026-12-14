import { test } from "node:test"
import assert from "node:assert/strict"
import { createServer } from "node:http"
import { once } from "node:events"
import { mkdtempSync } from "node:fs"
import { defaults } from "../config/settings.ts"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { doctorBubble } from "../backend/src/episodes/dialogue.ts"
import { actingPlan } from "../backend/src/episodes/acting.ts"
import { directorLine, fallback, safety } from "../backend/src/ai/providers.ts"
import { fixtures } from "../scripts/phase3-cast.ts"
import { cast } from "../scripts/phase4-cast.ts"
import { outcomes } from "../shared/catalog.ts"
import { plan } from "../backend/src/episodes/stories.ts"
import { catalogById } from "../shared/stories.ts"
import { wav } from "../backend/src/tts/providers.ts"

const secrets = { aiKey: "", larasToken: "", streamKey: "" }

test("complaint selects a relevant setup without overriding the active story or gift", () => {
  const cfg = defaults()
  const history = { used: {} }
  const request = { text: "Dok, kucing saya lebih terkenal dari saya.", outcome: "SEMBUH" as const }
  cfg.cinematic.rare = 100
  const story = plan(cfg, request, history, () => 0)
  assert.equal(story.selected, "CIRCUS")
  const reply = fallback({ ...request, cfg, secrets, plan: story })
  assert.match(reply.dialogue, /tampil/)
  assert.doesNotMatch(reply.dialogue, /badut/)
  assert.equal(
    plan(cfg, { ...request, forced: "DIRECTOR_CALL", event: "VIP" }, history).selected,
    "VIP_CALL",
  )
  cfg.cinematic.variants.CIRCUS.enabled = false
  assert.notEqual(plan(cfg, request, history).selected, "CIRCUS")
  cfg.cinematic.rare = 0
  assert.equal(
    plan(cfg, { ...request, text: "Dok, saldo saya tinggal lima ribu." }, history).selected,
    "WALLET",
  )
})

test("Bimo changes expression within the same shot and never adds comedy to safety lines", () => {
  const cfg = defaults()
  const acting = actingPlan(
    cfg,
    "Dok, susah senyum.",
    {
      dialogue: "Saya juga belum gajian. Coba senyum dulu.",
      emotion: "amused",
      variant: "HAPPY_WALK",
    },
    { duration: 3 },
    { duration: 4 },
  )
  assert.equal(acting.opening, "exhausted")
  assert.equal(acting.closing, "amused")
  assert.equal(acting.doctor.length, 1)
  assert.ok(acting.speak.at(-1)!.at > 1)
  const safe = actingPlan(cfg, "", safety, null, null, true)
  assert.equal(safe.opening, "friendly")
  assert.equal(safe.closing, "friendly")
})

test("all mock and safety lines fit the smallest portrait settings, across camera modes", () => {
  const cfg = defaults()
  cfg.ai.words = 10
  cfg.game.maxDialogue = 85
  cfg.cinematic.doctorLines = 3
  for (const line of [safety.dialogue, directorLine("VIP_CALL")!, directorLine("HOTLINE")!])
    assert.equal(doctorBubble(line, cfg)?.join(" "), line)
  for (const [id, , , complaint] of fixtures) {
    for (const text of [complaint, "Dok, kok bisa?", "Dok, saya mau per…"]) {
      const line = fallback({
        text,
        secrets,
        cfg,
        cutJoke: text.endsWith("…"),
        outcome: catalogById[id].outcomes[0],
        plan: { selected: id, allowed: [id] },
      })
      assert.equal(doctorBubble(line.dialogue, cfg)?.join(" "), line.dialogue, id)
      for (const preset of ["WIDE", "STORY", "PORTRAIT", "SHOULDER"] as const) {
        cfg.cinematic.preset = preset
        const track = actingPlan(cfg, text, line, { duration: 32 }, { duration: 25 })
        for (const [who, shots] of [
          ["PATIENT", track.guest],
          ["DOCTOR", track.doctor],
        ] as const) {
          assert.equal(shots.length, 1)
          assert.equal(shots[0].at, 0)
          assert.ok([shots[0].shot, ...shots[0].choices].every((s) => s.startsWith(who + "_")))
        }
      }
    }
  }
})

test("two HTTP attempts at most, then synthesize only the accepted line or short fallback", async () => {
  const db = new Store(mkdtempSync("data/integration-retry-")),
    q = new Queue(db),
    p = new Pipeline(q, secrets)
  const synthesized: string[] = [],
    prompts: string[] = []
  const accepted = "Coba sini dompetnya, saya lihat dulu."
  const server = createServer(async (req, res) => {
    let data = ""
    for await (const b of req) data += b
    const body = JSON.parse(data)
    if (req.url === "/tts") {
      synthesized.push(body.text)
      res.end(wav(Buffer.alloc(48000, 2), 24000))
      return
    }
    prompts.push(body.messages[0].content)
    const dialogue = prompts.length === 2 ? accepted : "WWWWW ".repeat(17).trim()
    const content = JSON.stringify({
      dialogue,
      diagnosisLabel: "Tabungan tinggal struk",
      action: "XRAY",
      variant: "WALLET",
      emotion: "amused",
    })
    res.end(JSON.stringify({ message: { content } }))
  })
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  const oldAI = process.env.AI_ORIGINS,
    oldTTS = process.env.TTS_ORIGINS
  try {
    const origin = "http://127.0.0.1:" + (server.address() as any).port
    db.cfg.ai.provider = "ollama"
    db.cfg.tts.provider = "laras"
    db.cfg.tts.failure = "skip"
    db.cfg.ai.baseURL =
      db.cfg.tts.baseURL =
      process.env.AI_ORIGINS =
      process.env.TTS_ORIGINS =
        origin
    for (const id of [1, 2]) {
      const comment = "Dok, saldo saya tinggal lima ribu" + (id === 1 ? "." : "!")
      q.add({ userId: "sim:retry" + id, username: "test" + id }, comment, undefined, "XRAY")
      await p.build(q.prepare(id)!, new AbortController(), {
        selected: "WALLET",
        allowed: ["WALLET"],
      })
      assert.equal(q.row(id)!.status, "READY")
      const b = p.packet(q.row(id)!)
      assert.equal(prompts.length, id * 2)
      assert.match(prompts.at(-1)!, /65 karakter dan 9 kata/)
      assert.equal(b.doctorLines.join(" "), b.dialogue)
      assert.equal("doctorPages" in b, false)
      assert.equal("call" in b, false)
      assert.equal(b.mockAI, id === 2)
      assert.equal(
        b.diagnosisLabel,
        id === 1 ? "Tabungan tinggal struk" : "Krisis uang stadium akhir",
      )
      assert.equal(b.diagnosisLines.join(" "), b.diagnosisLabel)
      assert.ok(!b.subtitles.includes(b.diagnosisLabel))
      assert.equal(b.dialogue === accepted, id === 1)
      assert.deepEqual(synthesized.slice(-2), [comment, b.dialogue])
    }
    assert.equal(synthesized.length, 4)
  } finally {
    if (oldAI === undefined) delete process.env.AI_ORIGINS
    else process.env.AI_ORIGINS = oldAI
    if (oldTTS === undefined) delete process.env.TTS_ORIGINS
    else process.env.TTS_ORIGINS = oldTTS
    server.close()
    p.stop()
    db.close()
  }
})

test("patient cards keep each patient ID, handle and server outcome through playback", async () => {
  const db = new Store(mkdtempSync("data/integration-cards-")),
    q = new Queue(db),
    p = new Pipeline(q, secrets)
  try {
    db.cfg.ai.provider = "mock"
    db.cfg.tts.provider = "mock"
    for (const [i, [variant, , username, text]] of cast("cards").slice(0, 3).entries()) {
      const id = q.add(
        { userId: "sim:" + username, username },
        text,
        undefined,
        catalogById[variant].action,
      )!
      const patient = q.prepare(id)!
      assert.equal(patient.outcome, outcomes[i])
      await p.build(patient, new AbortController(), { selected: variant, allowed: [variant] })
      const playing = q.play()!
      const packet = p.packet(playing)
      assert.deepEqual(
        [packet.id, packet.username, packet.outcome, packet.safe],
        [id, username, patient.outcome, false],
      )
      assert.equal(packet.diagnosisLines.join(" "), packet.diagnosisLabel)
      assert.ok(packet.stampAt > 0.5 && packet.stampAt < packet.result)
      assert.ok(Math.abs(packet.result - packet.stampAt - db.cfg.game.result) < 0.001)
      assert.ok(q.done(packet.episodeId))
    }
    const counts = q.counts()
    assert.deepEqual(
      outcomes.map((key) => counts[key]),
      [1, 1, 1],
    )
  } finally {
    p.stop()
    db.close()
  }
})

test("prefetch prepares and pins distinct director and patient replies plus VIP resources", async () => {
  const db = new Store(mkdtempSync("data/integration-director-")),
    q = new Queue(db),
    p = new Pipeline(q, secrets)
  try {
    db.cfg.ai.provider = "mock"
    db.cfg.tts.provider = "mock"
    const said: string[] = []
    const say = p.say.bind(p)
    p.say = async (...args) => {
      said.push(args[1])
      return say(...args)
    }
    const raw = "Dok, om saya bilang saya boleh langsung masuk."
    q.add({ username: "test", userId: "sim:direct" }, raw, undefined, "DIRECTOR_CALL")
    await p.build(q.prepare(1)!, new AbortController(), {
      selected: "VIP_CALL",
      allowed: ["VIP_CALL"],
    })
    assert.equal(q.row(1)!.status, "READY")
    const b = p.packet(q.row(1)!)
    assert.deepEqual(said, [raw, b.call.dialogue, b.dialogue])
    assert.deepEqual(b.subtitles, said)
    assert.match(b.call.dialogue, /Pak/)
    assert.notEqual(b.call.audio.key, b.b.key)
    assert.equal(b.call.doctorLines.join(" "), said[1])
    assert.equal(b.doctorLines.join(" "), said[2])
    assert.match(b.call.shot, /^DOCTOR_/)
    assert.equal(b.nextScene, "VIPEntrance")
    await p.clean(true)
    for (const clip of [b.a, b.call.audio, b.b]) assert.ok(p.exists(clip))
    const updated = structuredClone(db.cfg)
    updated.cinematic.doctorLines = 3
    p.update(updated, secrets)
    assert.equal(q.row(1)!.status, "WAITING")
  } finally {
    p.stop()
    db.close()
  }
})
