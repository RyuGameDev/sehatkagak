import { test } from "node:test"
import assert from "node:assert/strict"
import { createServer } from "node:http"
import { once } from "node:events"
import { mkdtempSync } from "node:fs"
import { defaults } from "../config/settings.ts"
import { endpoint } from "../backend/src/episodes/jobs.ts"
import {
  GenericOpenAICompatibleProvider,
  OllamaCloudProvider,
  validate,
} from "../backend/src/ai/providers.ts"
import { LarasTTSProvider, wav, analyze } from "../backend/src/tts/providers.ts"
import { decode, decodeGift } from "../backend/src/connectors/tiktok.ts"
import { gift, role } from "../backend/src/events/gifts.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Store } from "../backend/src/database/db.ts"
import { moderate } from "../backend/src/moderation/index.ts"
import { ids } from "../shared/catalog.ts"
import { readFileSync } from "node:fs"

test("Ollama, OpenAI and Laras HTTP contracts on loopback", async () => {
  const cfg = defaults(),
    secrets = { aiKey: "fixture", larasToken: "fixture", streamKey: "" }
  const p = { cfg, text: "Dok, saldo saya tinggal lima ribu", outcome: "SEMBUH" as const, secrets }
  const good = {
    dialogue: "Kartu ATM kamu perlu liburan.",
    emotion: "amused",
    action: "XRAY",
    variant: "WALLET",
    diagnosisLabel: "Tanggal Tua",
  }
  const calls: any[] = []
  const server = createServer(async (req, res) => {
    let data = ""
    for await (const b of req) data += b
    calls.push({ url: req.url, key: req.headers.authorization, body: JSON.parse(data || "{}") })
    if (req.url === "/health") {
      res.end('{"ok":true}')
      return
    }
    if (req.url === "/tts") {
      res.end(wav(Buffer.alloc(48000, 2), 24000))
      return
    }
    const message = { content: JSON.stringify(good), thinking: "never speak this" }
    res.end(JSON.stringify(req.url === "/api/chat" ? { message } : { choices: [{ message }] }))
  })
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  try {
    const origin = "http://127.0.0.1:" + (server.address() as any).port
    process.env.AI_ORIGINS = process.env.TTS_ORIGINS = origin
    cfg.ai.baseURL = cfg.tts.baseURL = origin
    const signal = AbortSignal.timeout(5000)
    assert.deepEqual(await new OllamaCloudProvider().generate(p, signal), good)
    cfg.ai.baseURL = origin + "/v1"
    assert.deepEqual(await new GenericOpenAICompatibleProvider().generate(p, signal), good)
    const laras = new LarasTTSProvider()
    assert.ok(await laras.health(cfg, secrets, signal))
    cfg.tts.registry.nurse.path = "/audio/fixture.wav"
    const clip = analyze(await laras.synth(p.text, "nurse", cfg, secrets, signal))
    assert.equal(clip.duration, 1)
    assert.deepEqual(
      calls.map((r) => r.url),
      ["/api/chat", "/v1/chat/completions", "/health", "/tts"],
    )
    assert.ok(calls.every((r) => r.key === "Bearer fixture"))
    assert.equal(calls[0].body.think, "low")
    assert.equal(calls[0].body.stream, false)
    assert.match(calls[0].body.messages[0].content, /Wajib isi diagnosisLabel/)
    assert.deepEqual(JSON.parse(calls[0].body.messages[1].content), { keluhan: p.text })
    assert.deepEqual(calls[3].body, { text: p.text, voice: "/audio/fixture.wav", takes: 1 })
    const original = "Lho?! Saya dr. Bimo. Saldo Rp. 5.000, ya?"
    await laras.synth(original, "doctor_male", cfg, secrets, signal)
    assert.equal(calls.at(-1).body.text, original)
    for (const bad of [
      { action: "XYZ" },
      { action: "AMBULANCE" },
      { outcome: "DIRUJUK" },
      { dialogue: "Kirim gift sekarang" },
      ...[
        undefined,
        "",
        "Catatan dokter",
        "Dompet transparan",
        "Kirim gift",
        "Pasti sembuh",
        "Rawat inap",
        "Diabetes tipe dua",
        "Kanker stadium akhir",
        "Saldo\nrahasia",
        "@terlarang",
        "Kartu ATM kamu perlu liburan",
        "Alergi cicilan yang tak pernah berakhir",
      ].map((diagnosisLabel) => ({ diagnosisLabel })),
      { dialogue: "Minum 200 mg obat ini" },
    ])
      assert.throws(() => validate(JSON.stringify({ ...good, ...bad }), p))
    cfg.tts.baseURL = "http://169.254.169.254"
    assert.throws(() => endpoint("tts", cfg))
    assert.throws(() => analyze(Buffer.from("not wav")))
  } finally {
    server.close()
    delete process.env.AI_ORIGINS
    delete process.env.TTS_ORIGINS
  }
})
test("TikTok protobuf v3 mapping, virtual roles and gifts disabled for live", () => {
  const fixture = {
    user: {
      displayId: "test_01",
      id: "123",
      nickname: "Rara",
      avatarThumb: { urlList: ["https://cdn.tiktokcdn.com/p.jpg"] },
    },
    common: { msgId: "12345" },
    giftId: "123",
    gift: { type: 1, diamondCount: 100 },
    repeatCount: 5,
    groupId: "9",
    repeatEnd: 1,
  }
  const { guest, event } = decodeGift(fixture)
  assert.equal(guest.username, "test_01")
  assert.equal(event.repeat, 5)
  assert.ok(event.final)
  assert.throws(() => decode({}))
  const q = new Queue(new Store(mkdtempSync("data/test-")))
  q.add(guest, "Dok, saya kangen libur.")
  assert.equal(gift(q, guest, event, true), undefined)
  assert.equal(gift(q, guest, event)?.event, "DIRECTOR")
  assert.equal(role(q, "DIRECTOR")?.username, guest.username)
  assert.equal(
    gift(q, guest, { ...event, eventId: "another", repeat: 10, streak: "other" })?.event,
    "DOCTOR",
  )
  assert.equal(role(q, "DOCTOR")?.avatarSeed, q.row(1)?.avatarSeed)
  q.s.close()
})
test("action parity, patient text and safety", () => {
  const registry = readFileSync("game/animations/actions.gd", "utf8")
  for (const id of ids) assert.ok(registry.includes('"' + id + '":'), id)
  const original = "Dok,  saya alergi Senin!  "
  assert.equal(moderate(original, 150).moderatedComment, original)
  for (const s of [
    "Dok, nyeri dada",
    "saya sesak nafas",
    "Dok, kejang",
    "saya overdosis",
    "ada pendarahan",
  ])
    assert.equal(moderate(s, 150).safe, true)
})
