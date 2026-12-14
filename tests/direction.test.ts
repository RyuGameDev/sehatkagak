import { test } from "node:test"
import assert from "node:assert/strict"
import { readFileSync, mkdtempSync } from "node:fs"
import { defaults } from "../config/settings.ts"
import { Store } from "../backend/src/database/db.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { clusters, comment, lines, pixels, doctorBubble } from "../backend/src/episodes/dialogue.ts"
import { actingPlan } from "../backend/src/episodes/acting.ts"
import { beatDuration } from "../shared/pacing.ts"
import { cues } from "../shared/acting.ts"
import { fallback, safety, validate } from "../backend/src/ai/providers.ts"
import { catalogById } from "../shared/stories.ts"
import { cast } from "../scripts/phase4-cast.ts"
const secrets = { aiKey: "", larasToken: "", streamKey: "" }
test("moderate hidden suffix before truncating, never split a grapheme", () => {
  const c = defaults()
  c.game.maxComment = 15
  const start = "Dok, halo ya "
  const g = "👨‍👩‍👧‍👦"
  assert.equal(clusters(g).length, 1)
  const raw = start + g + " ayo jajan"
  assert.equal(comment(raw, c).displayedComment, start + g + "…")
  assert.throws(() => comment(raw + " https://example.org", c))
  assert.equal(comment(raw + " saya sesak napas", c).safe, true)
  c.cinematic.truncation = false
  assert.throws(() => comment(raw, c))
  assert.equal(comment(raw + " saya sesak napas", c).safe, true)
})
test("measured font, line wrapping, bubble limit and single complete response", () => {
  const c = defaults()
  c.cinematic.bubbleLines = 2
  const thin = "ilili ".repeat(16).trim(),
    wide = "WMWWW ".repeat(16).trim()
  assert.ok(pixels(thin) < pixels(wide))
  assert.ok(lines(thin).length < lines(wide).length)
  const shown = comment(wide, c)
  assert.equal(shown.truncationReason, "bubble_limit")
  assert.ok(shown.displayedComment.endsWith("…"))
  assert.ok(shown.patientLines.length <= 2)
  assert.ok(shown.patientLines.every((row) => pixels(row) <= 552))
  const story = "Tunggu sebentar, ini baru daftar isi. ".repeat(10).trim()
  assert.equal(doctorBubble(story, c), undefined)
  assert.equal(doctorBubble(wide, c), undefined)
  assert.equal(doctorBubble("Ya, tunggu sebentar. 1/2", c), undefined)
  assert.equal(doctorBubble("Ya, sebentar. 2 / 2", c), undefined)
  assert.equal(doctorBubble("Ya ".repeat(19).trim(), c), undefined)
  const short = "Jangan dibalik dulu. Kalau jatuh, habis semua tabungan kamu."
  assert.equal(doctorBubble(short, c)?.join(" "), short)
  assert.ok(doctorBubble(thin, c))
  const hud = readFileSync("game/ui/overlay.gd", "utf8")
  assert.doesNotMatch(hud, /doctorPages|subtitle_page|pages\[|Next page/i)
})
test("patient audio limits apply before AI, truncated source stays in SQLite only", async () => {
  const db = new Store(mkdtempSync("data/integration-limit-")),
    q = new Queue(db),
    p = new Pipeline(q, secrets)
  try {
    db.cfg.cinematic.patientSeconds = 3
    const raw = "Dok, saya selalu bangun kesiangan karena jam weker ikut tidur. Ini rahasia."
    const said: string[] = [],
      sent: string[] = []
    const say = p.say.bind(p),
      doctor = p.doctor.bind(p)
    p.say = async (...args) => {
      said.push(args[1])
      return say(...args)
    }
    p.doctor = async (...args) => {
      sent.push(args[1])
      return doctor(...args)
    }
    q.add({ userId: "sim:limit", username: "limit" }, raw)
    await p.build(q.prepare(1)!, new AbortController())
    const row = q.row(1)!,
      b = p.packet(row)
    assert.equal(row.originalComment, raw)
    assert.equal(row.moderatedComment, b.displayedComment)
    assert.equal(b.truncationReason, "audio_limit")
    assert.equal(b.isTruncated, true)
    assert.ok(b.a.duration <= 3)
    assert.deepEqual(sent, [b.displayedComment])
    assert.deepEqual(said.slice(-b.subtitles.length), b.subtitles)
    assert.ok(!JSON.stringify(b).includes("rahasia"))
    assert.equal(b.subtitles[0], b.displayedComment)
    q.add({ userId: "sim:help", username: "help" }, raw + " saya sesak napas", undefined, "XRAY")
    await p.build(q.prepare(2)!, new AbortController())
    const safe = p.packet(q.row(2)!)
    assert.equal(safe.dialogue, safety.dialogue)
    assert.equal(safe.action, "NONE")
    assert.deepEqual(safe.sfx, [])
    assert.equal(sent.length, 1)
  } finally {
    p.stop()
    db.close()
  }
})
test("pacing preserves one speaker shot even for long audio and frequent reactions", () => {
  const cfg = defaults(),
    first = { duration: 9 },
    second = { duration: 13 }
  const durations = ["FAST", "BALANCED", "ENTERTAINMENT", "CUSTOM"].map((mode) => {
    cfg.cinematic.pacing = mode as typeof cfg.cinematic.pacing
    return beatDuration(cfg, "VIP_CALL")
  })
  assert.ok(durations[0] < durations[1] && durations[1] < durations[2])
  assert.equal(durations[3], cfg.cinematic.special)
  cfg.cinematic.reactionRate = 100
  const paper = cast("art")[1],
    input = comment(paper[3], cfg)
  const args = {
    cfg,
    secrets,
    plan: { selected: paper[0], allowed: [paper[0]] },
    text: input.displayedComment,
    outcome: "SEMBUH" as const,
  }
  const reply = fallback({ ...args, cutJoke: true })
  assert.notEqual(reply.dialogue, fallback(args).dialogue)
  const track = actingPlan(cfg, args.text, reply, first, second)
  assert.equal(track.first, 9)
  assert.equal(track.second, 13)
  for (const [keys, prefix] of [
    [track.guest, "PATIENT_"],
    [track.doctor, "DOCTOR_"],
  ] as const) {
    assert.equal(keys.length, 1)
    assert.equal(keys[0].at, 0)
    assert.ok([keys[0].shot, ...keys[0].choices].every((s) => s.startsWith(prefix)))
  }
  assert.doesNotMatch(
    readFileSync("game/animations/dialogue.gd", "utf8"),
    /camera\.(track|go|dialogue|lock_speaker)\(/,
  )
  for (const [id, , , raw] of cast("art")) {
    const inp = {
      ...args,
      text: comment(raw, cfg).displayedComment,
      outcome: catalogById[id].outcomes[0],
      plan: { selected: id, allowed: [id] },
    }
    const b = fallback(inp)
    assert.equal(validate(JSON.stringify(b), inp).variant, id)
  }
})
test("all audio previews map to the engine registry and actual synth patches", () => {
  const sound = readFileSync("game/scripts/sound.gd", "utf8")
  const registry = JSON.parse(sound.match(/const CUES=(.+)/)![1])
  assert.deepEqual(Object.keys(registry), cues)
  for (const key of cues) assert.ok(sound.includes('"' + registry[key] + '":['), key)
  for (const track of ["poli", "sore"])
    assert.equal(readFileSync("game/assets/" + track + ".score").toString("ascii", 0, 4), "OggS")
})
