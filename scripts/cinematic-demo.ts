import { mkdtempSync, readFileSync, readdirSync, writeFileSync } from "node:fs"
import { join, resolve } from "node:path"
import { spawn, execFileSync } from "node:child_process"
import { setTimeout as sleep } from "node:timers/promises"
import assert from "node:assert/strict"
import { cast, count } from "./phase4-cast.ts"
const mode = process.argv.includes("--comedy")
  ? "comedy"
  : process.argv.includes("--cards")
    ? "cards"
    : process.argv.includes("--hotfix")
      ? "hotfix"
      : process.argv.includes("--prototype")
        ? "proto"
        : process.argv.includes("--art")
          ? "art"
          : "phase3"
const cards = mode === "cards" || mode === "comedy"
const consultation = mode === "hotfix" || cards
const all = cast(mode)
const acting = mode !== "phase3" || process.argv.includes("--acting")
const dir = mkdtempSync(resolve("data/integration-cinema-"))
const port = acting ? "3276" : "3258",
  url = "http://127.0.0.1:" + port
const env = {
  ...process.env,
  PORT: port,
  RS_DATA: dir,
  RS_MUTE: "1",
  RS_REEL: mode,
  RS_PROFILE: acting ? "1" : "0",
  DEMO: "0",
  ADMIN_TOKEN: "",
  OLLAMA_API_KEY: "",
  LARAS_TOKEN: "",
  OLLAMA_BASE_URL: "https://ollama.com",
  LARAS_URL: "http://127.0.0.1:8080",
}

import { Queue } from "../backend/src/queue/queue.ts"
import { Store } from "../backend/src/database/db.ts"
import { seed } from "../backend/src/moderation/index.ts"
import { catalogById, variants, type Variant } from "../shared/stories.ts"

// Only the isolated demo DB is scripted. Speech, playback, outcome validation,
// prefetch, socket handshake and encoding use the same production pipeline.
const fixtures: [Variant, number, string, string][] = acting
  ? all
  : [
      ["HAPPY_WALK", 3, "nana", "Dok, saya susah bangun kalau belum gajian."],
      ["VAN", 2, "bayu", "Dok, saya lupa jalan pulang setiap habis lembur."],
      ["BED_RUNAWAY", 7, "tika", "Dok, saya alergi sama hari Senin."],
      ["GOLD_CHAIR", 0, "danu", "Dok, saya kecanduan gratis ongkir."],
      ["CLOUD_SHELTER", 11, "kiki", "Dok, saya patah hati tiap lihat mantan."],
      ["WALLET", 9, "riri", "Dok, saldo saya tinggal lima ribu."],
      ["CIRCUS", 16, "doni", "Dok, kucing saya lebih terkenal dari saya."],
      ["HOTLINE", 4, "yuda", "Dok, tiap buka kulkas isinya cuma angin."],
      ["DOOR_JAM", 6, "nadia", "Dok, isi kepala saya kok cuma tanggal libur."],
      ["VACATION", 8, "rahmat", "Dok, bantal saya minta cuti."],
      ["SPRINT", 5, "indah", "Dok, saya kaget tiap alarm bunyi."],
      ["FACEPALM", 12, "dimas", "Dok, saya lupa mau mengeluh apa."],
    ]
const db = new Store(dir),
  q = new Queue(db)
db.cfg.ai.provider = "mock"
db.cfg.tts.provider = "mock"
db.cfg.game.idle = 0
db.cfg.cinematic.normal = 3.75
db.cfg.cinematic.special = acting ? 5.35 : 4.85
if (acting) {
  db.cfg.perf.width = cards ? "360" : "480"
  db.cfg.stream.bitrate = 3400
  console.log(dir)
}
if (mode !== "phase3") {
  Object.assign(db.cfg.cinematic, {
    pacing: consultation ? "BALANCED" : "ENTERTAINMENT",
    cutJoke: 100,
    crowd: 5,
    closeRate: consultation ? 21 : 64,
    frontWeight: 45,
    rare: 35,
  })
  db.cfg.game.entry = 1.44
  db.cfg.game.result = 1.08
}
db.cfg.stream.preset = "ultrafast"
for (const id of variants) db.cfg.cinematic.variants[id].enabled = fixtures.some((r) => r[0] === id)
db.write("settings", db.cfg)
q.manage("pause")
for (const [v, look, username, txt] of fixtures) {
  let n = 0
  while (seed("sim:" + username + n) % 18 !== look) n++
  q.add({ userId: "sim:" + username + n, username }, txt, undefined, catalogById[v].action)
}
db.close()
const child = spawn(
  process.execPath,
  [...(acting ? ["--import", "./scripts/phase3-track.ts"] : []), "backend/src/main.ts", "--game"],
  { env, stdio: "inherit" },
)
const exe = (id: string) => (process.platform === "win32" ? resolve("tools/" + id + ".exe") : id)
const timeout = acting ? count(mode) : Number(process.argv[2] || 8)
async function request(op = "", args = {}) {
  const r = await fetch(url + "/api/" + (op ? "control" : "status"), {
    method: op ? "POST" : "GET",
    headers: {
      "Content-Type": "application/json",
      Authorization: "Bearer " + readFileSync(join(dir, "admin.token"), "utf8").trim(),
    },
    body: op ? JSON.stringify({ op, ...args }) : undefined,
  })
  assert.ok(r.ok, op + " " + r.status)
  return (await r.json()) as any
}
try {
  let ready = false
  for (let i = 0; i < 80; i++) {
    await sleep(400)
    const s = await request().catch(() => null)
    if (s?.game && s.fps && s.prepared >= 3) {
      ready = true
      break
    }
    if (child.exitCode !== null) break
  }
  assert.ok(ready, "no graphics renderer")

  if (acting && process.platform === "win32")
    spawn(
      process.env.RS_PWSH || "pwsh.exe",
      [
        "-NoProfile",
        "-NonInteractive",
        "-File",
        resolve("scripts/profile.ps1"),
        "-ServerId",
        String(child.pid),
        "-Directory",
        dir,
      ],
      { windowsHide: true, stdio: "inherit" },
    )
  await request("record")
  await sleep(1150)
  await request("resume")
  const history: Array<{
    sec: number
    id?: number
    variant?: Variant
    phase: string
    beat: string
    scene: string
    shot: string
    ready: number
    prepared: number
    cpu: number
    ms: number
    ram: number
    node: number
    staticMB: number
    nodes: number
    draws: number
    fps: number
    dropped: number
    lost: number
    completed: number
  }> = []
  const start = Date.now()
  while (Date.now() - start < (acting ? 580000 : 200000)) {
    await sleep(400)
    const s = await request()
    assert.equal(s.stream, "Merekam")
    history.push({
      sec: (Date.now() - start) / 1000,
      id: s.active?.id,
      variant: s.active?.variant,
      phase: s.phase,
      beat: s.beat,
      scene: s.scene,
      shot: s.camera,
      ready: s.ready,
      prepared: s.prepared,
      cpu: s.cpu,
      ms: s.frameMs,
      ram: s.ram / 2 ** 30,
      node: s.rss / 2 ** 20,
      staticMB: s.gameMemory / 2 ** 20,
      nodes: s.nodes,
      draws: s.draws,
      fps: s.fps,
      dropped: s.dropped,
      lost: s.lost,
      completed: s.total,
    })
    if (s.total >= timeout) break
  }
  if (acting) {
    const status = await request()
    writeFileSync(join(dir, "speech.json"), JSON.stringify(status.speech))
    await sleep(350)
  }
  await request("stop")
  await sleep(3200)
  const values = (key: keyof (typeof history)[number]) => {
    const a = history.map((r) => Number(r[key])).sort((a, b) => a - b)
    return {
      avg: +(a.reduce((a, b) => a + b, 0) / a.length).toFixed(2),
      min: +a[0].toFixed(2),
      p95: +a[Math.ceil(0.95 * a.length) - 1].toFixed(2),
      max: +a[a.length - 1].toFixed(2),
    }
  }
  const log = readFileSync(join(dir, "game.log"), "utf8")
  const audio = Array.from(log.matchAll(/RS_AUDIO (\w+) ([\d.]+)/g))
  const spoken = Array.from(log.matchAll(/RS_SPOKEN (\w+) ([\d.]+) (\w+)/g))
  const expected =
    timeout * 2 +
    fixtures.slice(0, timeout).filter(([v]) => catalogById[v].action === "DIRECTOR_CALL").length
  assert.ok(spoken.length >= expected)
  if (cards) {
    const sounds = Array.from(
      log.matchAll(/RS_SCENE (RESULT|TREATMENT) |RS_FX (stamp|reject) /g),
      (m) => m[1] || m[2],
    )
    assert.deepEqual(
      sounds,
      fixtures
        .slice(0, timeout)
        .flatMap(([v]) => [
          "RESULT",
          catalogById[v].outcomes[0] === "SEMBUH" ? "stamp" : "reject",
          "TREATMENT",
        ]),
    )
  }
  if (consultation) {
    const locks = Array.from(log.matchAll(/RS_LOCK_PASS (\w+) (\w+) (\d+) (\w+) ([\d.]+)/g))
    assert.equal(locks.length, expected)
    const cuts = readFileSync(join(dir, "cuts.jsonl"), "utf8")
      .trim()
      .split(/\r?\n/)
      .map((row) => JSON.parse(row))
    const turns = cuts.filter((row) => row.phase.endsWith("_TALKING"))
    assert.equal(turns.length, expected)
    for (const [i, lock] of locks.entries()) {
      assert.equal(lock[1], spoken[i][1])
      assert.equal(lock[2], turns[i].shot)
      assert.ok(lock[2].startsWith(lock[1].split("_")[0] + "_"))
      assert.ok(+lock[3] > 1 && lock[4] === "true" && +lock[5] >= 0.14)
    }
    for (let id = 1; id <= timeout; id++) {
      const phases = cuts.filter((row) => row.id === id).map((row) => row.phase)
      const phone = catalogById[fixtures[id - 1][0]].action === "DIRECTOR_CALL"
      assert.deepEqual(phases, [
        "PATIENT_ENTER",
        "PATIENT_TALKING",
        ...(phone ? ["PHONE_RING", "DOCTOR_TALKING", "PHONE_DOWN"] : []),
        "DOCTOR_TALKING",
        "RESULT",
        "TREATMENT",
        "PATIENT_EXIT",
        "NEXT_PATIENT",
        "done",
      ])
    }
  }
  for (let i = 0; i < expected; i++) {
    assert.equal(spoken[i][1], audio[i][1])
    assert.equal(spoken[i][3], "true")
    assert.ok(Number(spoken[i][2]) + 0.08 >= Number(audio[i][2]))
  }
  const switches = Array.from(log.matchAll(/RS_LOCATION (\w+) ([\d.]+) ms/g), (m) => [
    m[1],
    Number(m[2]),
  ]).slice(1)
  const summary = {
    renderWidth: db.cfg.perf.width,
    outputFps: db.cfg.stream.fps,
    voices: spoken.slice(0, expected).map((v, i) => ({
      speaker: v[1],
      duration: +audio[i][2],
      phase: +v[2],
      completed: v[3] === "true",
    })),
    fps: values("fps"),
    ms: values("ms"),
    cpu: values("cpu"),
    ram: values("ram"),
    node: values("node"),
    godot: values("staticMB"),
    nodes: values("nodes"),
    draws: values("draws"),
    switches,
    final: history.at(-1),
  }
  console.log({ ...summary, voices: summary.voices.length })
  writeFileSync(join(dir, "cinema.json"), JSON.stringify({ summary, history }, null, 2))
  assert.equal(history.at(-1)?.completed, timeout) // Finished on the audio clock.
  for (let i = 0; i < timeout; i++)
    assert(
      history.some(
        (r) => r.id === i + 1 && r.phase === "TREATMENT" && r.variant === fixtures[i][0],
      ),
      fixtures[i][0],
    )
  assert(history.some((r) => r.prepared === 3 && r.phase === "TREATMENT"))
  const f = join(
    dir,
    readdirSync(dir).find((f) => f.endsWith(".mp4"))!,
  )
  const streams = JSON.parse(
    execFileSync(
      exe("ffprobe"),
      [
        "-v",
        "error",
        "-show_entries",
        "stream=codec_name,width,height,duration,nb_frames,r_frame_rate",
        "-of",
        "json",
        f,
      ],
      { encoding: "utf8" },
    ),
  ).streams
  console.log(f, streams)
  assert.equal(streams[0].codec_name, "h264")
  assert.equal(streams[0].height, 1280)
  assert.equal(streams[0].r_frame_rate, "30/1")
  assert.equal(streams[1].codec_name, "aac")
  assert.ok(Math.abs(Number(streams[0].duration) - Number(streams[1].duration)) < 0.25)
  assert.ok(!readFileSync(join(dir, "game.log"), "utf8").includes("ERROR"))
  assert.ok(Number(streams[0].duration) > 60)
} finally {
  await request("shutdown").catch(() => child.kill())
}
