import { test } from "node:test"
import assert from "node:assert/strict"
import { createServer } from "node:http"
import { once } from "node:events"
import { mkdtempSync } from "node:fs"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { pixels } from "../backend/src/episodes/dialogue.ts"
import { diagnosisLines, mockDiagnosis, validDiagnosis } from "../backend/src/ai/diagnosis.ts"
import { consultationPrompt, defaultPrompt } from "../shared/catalog.ts"
import { variants } from "../shared/stories.ts"

const secrets = { aiKey: "", larasToken: "", streamKey: "" }

test("Ollama writes both fields in one response, with one shared retry for an invalid diagnosis", async () => {
  const db = new Store(mkdtempSync("data/integration-diagnosis-"))
  const q = new Queue(db),
    p = new Pipeline(q, secrets)
  const spoken: string[] = []
  const requests: { url: string; system: string; user: unknown }[] = []
  const labels = [
    "Saldo tinggal kenangan",
    undefined,
    "Dompet mogok kerja",
    "Rawat inap",
    "Kirim gift",
  ]
  const server = createServer(async (req, res) => {
    let data = ""
    for await (const chunk of req) data += chunk
    const { messages } = JSON.parse(data)
    const diagnosisLabel = labels[requests.length]
    requests.push({
      url: req.url!,
      system: messages[0].content,
      user: JSON.parse(messages[1].content),
    })
    const reply = {
      dialogue: "Wah, parkir tadi bayar pakai apa?",
      diagnosisLabel,
      action: "XRAY",
      variant: "WALLET",
      emotion: "amused",
    }
    res.end(JSON.stringify({ message: { content: JSON.stringify(reply) } }))
  })
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  const prev = process.env.AI_ORIGINS
  try {
    db.cfg.ai.baseURL = process.env.AI_ORIGINS =
      "http://127.0.0.1:" + (server.address() as any).port
    db.cfg.ai.provider = "ollama"
    db.cfg.ai.prompt = "Gunakan kalimat singkat yang santai untuk setiap adegan."
    p.say = async (_id, text) => {
      spoken.push(text)
      return null
    }
    for (const id of [1, 2, 3]) {
      const text = "Dok, saldo saya tinggal lima ribu."
      q.add({ username: "pasien" + id, userId: "sim:" + id }, text, undefined, "XRAY")
      await p.build(q.prepare(id)!, new AbortController(), {
        selected: "WALLET",
        allowed: ["WALLET"],
      })
      const b = p.packet(q.play()!)
      assert.equal(requests.length, [1, 3, 5][id - 1])
      assert.equal(b.diagnosisLabel, [labels[0], labels[2], "Krisis uang stadium akhir"][id - 1])
      assert.equal(b.mockAI, id === 3)
      assert.equal(b.outcome, "SEMBUH")
      assert.equal(b.diagnosisLines.join(" "), b.diagnosisLabel)
      assert.deepEqual(spoken.slice(-2), [text, b.dialogue])
      assert.deepEqual(b.subtitles, [text, b.dialogue])
      assert.ok(q.done(b.episodeId))
    }
    assert.match(requests[2].system, /Kirim ulang JSON lengkap/)
    for (const r of requests) {
      assert.equal(r.url, "/api/chat")
      assert.match(r.system, /Wajib isi diagnosisLabel/)
      assert.deepEqual(r.user, { keluhan: "Dok, saldo saya tinggal lima ribu." })
    }
    q.add({ username: "aman", userId: "sim:4" }, "Dok, saya nyeri dada")
    await p.build(q.prepare(4)!, new AbortController())
    const safe = p.packet(q.play()!)
    assert.ok(safe.safe)
    assert.equal(safe.diagnosisLines, undefined)
    assert.equal(safe.stampAt, undefined)
    assert.equal(requests.length, 5)
  } finally {
    if (prev === undefined) delete process.env.AI_ORIGINS
    else process.env.AI_ORIGINS = prev
    server.close()
    p.stop()
    db.close()
  }
})

test("diagnoses fit two rows and mock complaints take priority over a forced action", () => {
  const example = mockDiagnosis("Dok, saldo tinggal lima ribu.", "VAN")
  assert.equal(example, "Krisis uang stadium akhir")
  assert.deepEqual(diagnosisLines(example), ["Krisis uang", "stadium akhir"])
  assert.notEqual(mockDiagnosis("Dok, saya alergi Senin.", "WALLET"), example)
  for (const id of variants) {
    const label = mockDiagnosis("", id)
    assert.ok(validDiagnosis(label, ""), label)
    const rows = diagnosisLines(label)
    assert.equal(rows.join(" "), label)
    assert.ok(rows.length <= 2 && rows.every((row) => pixels(row) <= 395))
  }
})

test("legacy preview titles get rebuilt without rerolling a prepared outcome", async () => {
  const dir = mkdtempSync("data/integration-upgrade-cards-")
  const db = new Store(dir)
  db.cfg.ai.prompt = consultationPrompt
  db.write("settings", db.cfg)
  const q = new Queue(db)
  q.add({ username: "uji", userId: "sim:1" }, "Dok, uang saya habis.", undefined, "XRAY")
  const patient = q.prepare(1)!
  db.run(
    "UPDATE patients SET status='READY', bundle=? WHERE id=1",
    JSON.stringify({
      visualId: "demo",
      doctorLines: ["Tunggu dulu."],
      dialogue: "Tunggu dulu.",
      displayedComment: "Dok, uang saya habis.",
      diagnosisLabel: "Dompet transparan",
    }),
  )
  db.close()
  const reopened = new Store(dir)
  const queue = new Queue(reopened)
  const pipeline = new Pipeline(queue, secrets)
  try {
    assert.equal(reopened.cfg.ai.prompt, defaultPrompt)
    assert.equal(queue.row(1)?.status, "WAITING")
    assert.equal(queue.prepare(1)?.outcome, patient.outcome)
  } finally {
    pipeline.stop()
    reopened.close()
  }
})
