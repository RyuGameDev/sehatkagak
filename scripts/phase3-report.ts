import { readFileSync, writeFileSync, readdirSync, mkdirSync, existsSync } from "node:fs"
import { join, resolve } from "node:path"
import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { DatabaseSync } from "node:sqlite"
import { cast, count } from "./phase4-cast.ts"
const mode = process.argv[4]
const phase4 = ["proto", "art", "hotfix", "cards", "comedy"].includes(mode)
const clinic = mode === "hotfix" && process.argv.includes("--consultation")
const fixtures = cast(mode).slice(0, count(mode))
import { catalogById } from "../shared/stories.ts"
const dir = resolve(process.argv[2]),
  out = resolve(process.argv[3] || "data/phase3")
mkdirSync(out, { recursive: true })
const get = (f: string) => readFileSync(join(dir, f), "utf8")
const jsonl = (f: string) =>
  get(f)
    .trim()
    .split(/\r?\n/)
    .map((v) => JSON.parse(v))
const cuts = jsonl("cuts.jsonl")
const video = join(
  dir,
  readdirSync(dir).find((f) => f.startsWith("rekaman") && f.endsWith(".mp4"))!,
)
const exe = (name: string) =>
  process.platform === "win32" ? resolve("tools/" + name + ".exe") : name
const probe = (f: string) =>
  JSON.parse(
    execFileSync(
      exe("ffprobe"),
      [
        "-v",
        "error",
        "-show_entries",
        "stream=codec_name,duration,nb_frames,r_frame_rate,width,height:format=size,duration:chapter=start_time,end_time:chapter_tags=title",
        "-of",
        "json",
        f,
      ],
      { encoding: "utf8", windowsHide: true },
    ),
  )
const source = probe(video)
const [numerator, denominator] = source.streams[0].r_frame_rate.split("/").map(Number)
const fps = numerator / denominator
assert.ok(fps > 0 && Number.isFinite(fps))
const msAt = (frame: number) => Math.round((frame * 1000) / fps)
const logs = get("game.log")
assert.ok(!logs.includes("ERROR"))
const { summary, history } = JSON.parse(get("cinema.json"))
assert.equal(summary.final.completed, fixtures.length)
const samples = (values: number[]) => {
  const sorted = values.sort((a, b) => a - b)
  const f = (v: number) => Number(v.toFixed(3))
  return {
    count: sorted.length,
    avg: f(values.reduce((a, b) => a + b, 0) / values.length),
    min: f(sorted[0]),
    p95: f(sorted[Math.ceil(values.length * 0.95) - 1]),
    max: f(sorted.at(-1)!),
  }
}
const frames = Array.from(
  logs.matchAll(/RS_FRAME ([\d.]+) ([A-Z_]+) ([A-Z_0-9]+) ([A-Z_0-9]*) ([^\r\n]+)/g),
)
assert.ok(frames.length > 0, "Run the capture with --acting to log Godot frames")
const frameTimes = frames.map((f) => Number(f[1]))
const rows = fixtures.map(([variant], i) => {
  const find = (phase: string) => cuts.find((r) => r.id === i + 1 && r.phase === phase)
  const sec = (phase: string) => +find(phase).t.toFixed(3)
  const story = catalogById[variant]
  assert.ok(
    history.some((h: any) => h.id === i + 1 && h.variant === variant && h.phase === "TREATMENT"),
  )
  return {
    id: i + 1,
    variant,
    title: story.label,
    location: story.scene,
    rare: story.rarity === "RARE",
    // The audio clock keeps advancing even when the encoder pipe is temporarily full.
    start: i ? Math.floor(sec("PATIENT_ENTER") * fps) + 2 : 0,
    enter: sec("PATIENT_ENTER"),
    patient: sec("PATIENT_TALKING"),
    ...(find("PHONE_RING")
      ? {
          ring: sec("PHONE_RING"),
          phone: sec("DOCTOR_TALKING"),
          hangup: sec("PHONE_DOWN"),
        }
      : {}),
    doctor: +cuts
      .filter((r) => r.id === i + 1 && r.phase === "DOCTOR_TALKING")
      .at(-1)
      .t.toFixed(3),
    action: sec("TREATMENT"),
    result: sec("RESULT"),
    end: sec("done"),
  }
})
const proc = existsSync(join(dir, "precise.jsonl")) ? "precise.jsonl" : "host.jsonl"
const host = existsSync(join(dir, proc))
  ? jsonl(proc).filter((r) => r.groups.FFmpeg && r.groups.Godot)
  : []
const groups = Object.fromEntries(
  Array.from(new Set<string>(host.flatMap((r) => Object.keys(r.groups)))).map((key) => [
    key,
    {
      cpu: samples(host.map((r) => r.groups[key]?.cpu ?? 0)),
      rssMiB: samples(host.map((r) => r.groups[key]?.mb ?? 0)),
    },
  ]),
)
const speech = JSON.parse(get("speech.json"))
const database = new DatabaseSync(join(dir, "clinic.sqlite"), {
  readOnly: true,
})
const aiTimes = database
  .prepare("SELECT msg FROM logs WHERE category = ?")
  .all("AI")
  .flatMap((row) => {
    const match = /^mock #\d+ (\d+) ms$/i.exec(String(row.msg))
    return match ? [Number(match[1])] : []
  })
database.close()
const preview = history.filter(
  (v: any) => v.id <= (phase4 ? fixtures.length : 22) && v.phase === "TREATMENT",
)
const lockChecks = Array.from(
  logs.matchAll(/RS_LOCK_PASS (\w+) (\w+) (\d+) (\w+) ([\d.]+)/g),
  ([, speaker, shot, frames, finished, hold]) => ({
    speaker,
    shot,
    frames: Number(frames),
    finished: finished === "true",
    hold: +Number(hold).toFixed(3),
  }),
)
const stats = {
  mode: `Windows ANGLE, Godot 4.8, ${summary.renderWidth ?? 480} px, x264 ultrafast, mock`,
  outputFps: fps,
  repeatedFrames: cuts.at(-1)?.repeated,
  skippedFrames: cuts.at(-1)?.skipped,
  frames: samples(frameTimes),
  fps: summary.fps,
  hostCpu: summary.cpu,
  hostGiB: summary.ram,
  nodeMiB: summary.node,
  godotStaticMiB: summary.godot,
  processSamples: host.length,
  groupSeconds: host.at(-1)?.elapsed,
  cores: host[0]?.cores,
  groups,
  lateFrames: frameTimes.filter((ms) => ms * fps > 1500).length,
  estimatedMissedFrames: frameTimes.reduce(
    (n, ms) => n + (ms * fps > 1500 ? Math.round((ms * fps) / 1000) - 1 : 0),
    0,
  ),
  rendererDroppedCounter: summary.final.dropped,
  encoderBackpressure: summary.final.lost,
  scoreStarts: (logs.match(/RS_SCORE_START/g) ?? []).length,
  scoreLoops: (logs.match(/RS_SCORE_LOOP/g) ?? []).length,
  duckEvents: (logs.match(/RS_DUCK/g) ?? []).length,
  switchMs: !summary.switches.length ? null : samples(summary.switches.map((s: any) => s[1])),
  seconds: samples(rows.map((r) => r.end - r.enter)),
  entrySeconds: samples(rows.map((r) => r.patient - r.enter)),
  delayBetween: samples(rows.slice(1).map((r, i) => r.enter - rows[i].end)),
  ready3: preview.filter((r: any) => r.prepared === 3).length,
  readySamples: preview.length,
  speakerLocks: lockChecks.length,
  framing: Array.from(logs.matchAll(/RS_FRAMING (\w+) ([\d.]+)/g), ([, shot, width]) => ({
    shot,
    faceWidth: Number(width),
  })),
  lockedFrames: lockChecks.reduce((sum, check) => sum + check.frames, 0),
  lockChecks,
  audioCompleted: summary.voices.filter((v: any) => v.completed).length,
  mockAiMs: aiTimes.length ? samples(aiTimes) : null,
  speech,
  acting: [...new Set(frames.map((f) => f[4]).filter(Boolean))],
  shots: [...new Set(frames.map((f) => f[3]))],
  shotFrames: Object.fromEntries(
    [...new Set(frames.map((f) => f[3]))].map((k) => [k, frames.filter((f) => f[3] === k).length]),
  ),
  cues: [...new Set(Array.from(logs.matchAll(/RS_FX (\w+)/g), (m) => m[1]))],
  voices: summary.voices,
  places: [...new Set(history.map((r: { scene: string }) => r.scene).filter(Boolean))],
  episodes: rows,
}
const filename = join(out, mode === "proto" ? "profil-prototipe.json" : "profil.json")
writeFileSync(filename, JSON.stringify(stats, null, 2) + "\n")
console.log(filename, stats.fps, stats.frames, stats.seconds)
for (const [name, part] of phase4
  ? ([
      [
        mode === "comedy"
          ? "Ekspresi"
          : mode === "cards"
            ? "Kartu-Pasien"
            : clinic
              ? "Consultation"
              : mode === "hotfix"
                ? "Hotfix"
                : mode === "proto"
                  ? "Prototipe"
                  : "Demo",
        rows,
      ],
    ] as const)
  : ([
      ["Demo", rows.slice(0, 17)],
      ["Lengkap", rows],
    ] as const)) {
  const stop = phase4
    ? Math.min(Number(source.streams[0].nb_frames), Math.ceil((rows.at(-1)!.end + 0.16) * fps))
    : part.length === rows.length
      ? Number(source.streams[0].nb_frames)
      : rows[part.length].start - 2
  const chapters = [
    ";FFMETADATA1",
    "title=RS. Sehat Kagak · Phase " + (phase4 ? 4 : 3) + " · " + part.length + " episode",
    "comment=Simulasi lokal · MockAI · MockTTS",
  ]
  part.forEach((r, i) =>
    chapters.push(
      "[CHAPTER]",
      "TIMEBASE=1/1000",
      "START=" + msAt(r.start),
      "END=" + msAt(part[i + 1]?.start ?? stop),
      "title=" + String(i + 1).padStart(2, "0") + " · " + r.title + (r.rare ? " · Langka" : ""),
    ),
  )
  const file = join(out, "RS-Sehat-Kagak-Phase" + (phase4 ? 4 : 3) + "-" + name + ".mp4")
  const meta = join(dir, name + ".ffmeta")
  writeFileSync(meta, chapters.join("\n") + "\n")
  execFileSync(
    exe("ffmpeg"),
    [
      "-hide_banner",
      "-v",
      "error",
      "-y",
      "-i",
      video,
      "-f",
      "ffmetadata",
      "-i",
      meta,
      "-t",
      String(stop / fps),
      "-map",
      "0:v:0",
      "-map",
      "0:a:0",
      "-c",
      "copy",
      "-map_metadata",
      "1",
      "-map_chapters",
      "1",
      "-movflags",
      "+faststart",
      file,
    ],
    { windowsHide: true },
  )
  const info = probe(file)
  assert.equal(info.chapters.length, part.length)
  assert.ok(Math.abs(+info.streams[0].duration - Number(info.streams[1].duration)) < 0.16)
  console.log(file, info.format, info.chapters.length)
}
