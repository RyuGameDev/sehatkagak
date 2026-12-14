import { personas } from "../../../shared/acting.ts"
import { cpus, freemem, totalmem } from "node:os"
import { randomBytes, randomUUID } from "node:crypto"
import { readFileSync, existsSync, writeFileSync, renameSync } from "node:fs"
import { join } from "node:path"
import type { Server } from "node:http"
import { encrypt, decrypt } from "./secrets.ts"
import { Store } from "../database/db.ts"
import { Queue } from "../queue/queue.ts"
import { Pipeline } from "../episodes/pipeline.ts"
import { Hub } from "../websocket/hub.ts"
import { role } from "../events/gifts.ts"
import { TikTokAdapter } from "../connectors/tiktok.ts"
import { Encoder } from "../connectors/encoder.ts"
import type { Secrets } from "../episodes/jobs.ts"
import { photo, cachedPhoto } from "./photos.ts"

function times() {
  return cpus().reduce(
    (x, c) => [x[0] + c.times.idle, x[1] + Object.values(c.times).reduce((a, b) => a + b, 0)],
    [0, 0],
  )
}
export function token() {
  return randomBytes(32).toString("hex")
}
export function save(folder: string, file: string, data: string | Buffer) {
  const dest = join(folder, file),
    temp = dest + "." + randomUUID() + ".tmp"
  writeFileSync(temp, data, { mode: 0o600, flag: "wx" })
  renameSync(temp, dest)
}
export class Studio {
  s: Store
  q: Queue
  p: Pipeline
  hub: Hub
  started = Date.now()
  prev = times()
  cpu = 0
  lastVersion = -1
  lastRole = ""
  lastInfo = ""
  lastMode = ""
  lastPlan = ""
  prepared = new Set<string>()
  expected = new Map<string, string>()
  rehearsal?: { key: string; until: number; label: string; duration: number }
  pausedAt = 0
  frame?: Buffer
  gameKey = token()
  ticket = token()
  persist: (k: Secrets) => void
  shutdown = () => {}
  boot = true
  input = new TikTokAdapter(this)
  output = new Encoder(this)
  constructor(folder: string, server: Server, admin: string, origin: string) {
    const s = (this.s = new Store(folder, process.env))
    const q = (this.q = new Queue(s))
    const file = join(folder, "local.secrets")
    this.persist = (k) => save(folder, "local.secrets", encrypt(k, admin))
    const secrets: Secrets = existsSync(file)
      ? decrypt(readFileSync(file, "utf8"), admin)
      : {
          aiKey: process.env.OLLAMA_API_KEY || "",
          larasToken: process.env.LARAS_TOKEN || "",
          streamKey: process.env.STREAM_KEY || "",
        }
    this.p = new Pipeline(q, secrets)
    const h = (this.hub = new Hub(server, admin, this.gameKey, origin))
    h.onGame = () => {
      this.lastInfo = this.lastMode = this.lastRole = ""
      this.frame = undefined
      this.prepared.clear()
      this.expected.clear()
      this.lastPlan = ""
      this.lastVersion = -1
      this.configure()
      this.sync()
      s.log("Game", "Renderer terhubung")
    }
    h.onLost = () => {
      this.prepared.clear()
      this.expected.clear()
      if (this.boot) {
        this.rehearsal = undefined
        q.recover()
        this.output.stop()
        s.log("Game", "Renderer terputus")
      }
    }
    h.onMessage = (m) => {
      if (m.type === "prepared" && this.expected.get(m.visualId) === m.episodeId)
        this.prepared.add(m.visualId)
      if (m.type === "previewDone" && this.rehearsal?.key === m.key) this.endPreview()
      if (m.type === "done") q.done(m.episodeId)
      if (m.type === "phase") s.log("Scene", m.phase + " • " + m.camera)
    }
    h.onBinary = (data) => {
      if (data[0] === 255 && data[1] === 216) this.frame = data
      if (this.output.state !== "Off") this.output.push(data)
    }
    if (
      !q.counts().queue &&
      (process.argv.includes("--demo") ||
        (process.env.DEMO !== "0" && !s.read("initialized", false)))
    )
      q.bulk(8, !s.read("initialized", false))
    s.write("initialized", true)
    s.log("Game", "Mode simulasi")
  }
  get sim() {
    return this.input.status !== "Online"
  }
  configure() {
    const {
      game,
      tts,
      perf,
      cinematic: { variants, scenes, ...cinematic },
    } = this.s.cfg
    this.hub.send({
      type: "config",
      cinematic: {
        ...cinematic,
        idleGesture: personas[game.personality][5],
        energy: personas[game.personality][1],
      },
      perf,
      legend: game.legend,
      mock: tts.provider === "mock",
      mockAI: this.p.mock,
      volume: tts.volume,
      sfx: tts.sfx,
      demo: this.sim,
      idle: game.idle,
    })
  }
  sync() {
    const { s, q, hub: h, p } = this
    const doctor = role(q, "DOCTOR"),
      director = role(q, "DIRECTOR")
    const legend = s.cfg.gifts.rules
      .filter((r) => r.enabled && ["VIP", "AMBULANCE", "DIRECTOR", "DOCTOR"].includes(r.event))
      .slice(0, 4)
      .map(
        (r) =>
          r.min +
          " " +
          (
            { VIP: "VIP", DIRECTOR: "Direktur", AMBULANCE: "Ambulans", DOCTOR: "Dokter" } as Record<
              string,
              string
            >
          )[r.event],
      )
      .join("   •   ")
    const stats = {
      ...q.counts(),
      waiting: s.cfg.cinematic.waiting
        ? q.list(6).map((r) => ({ id: r.id, seed: r.avatarSeed }))
        : [],
      legend,
      doctor: doctor?.username || s.cfg.game.doctor,
      director: director?.username || s.cfg.game.director,
    }
    const roles = JSON.stringify([doctor, director, stats.director])
    if (roles !== this.lastRole && h.game) {
      this.lastRole = roles
      const packet = {
        type: "roles",
        doctor: doctor?.avatarSeed ?? 0,
        director: director?.avatarSeed ?? 68,
        label: stats.director,
        picture: "",
      }
      h.send(packet)
      if (director?.profilePictureUrl)
        void photo(director.profilePictureUrl).then((picture) => {
          if (roles === this.lastRole) h.send({ ...packet, picture })
        })
    }
    const info = JSON.stringify([stats, this.sim, p.idle?.key])
    if (h.game && info !== this.lastInfo) {
      this.lastInfo = info
      h.send({ type: "stats", stats, demo: this.sim, idleAudio: p.idle })
    }
    const mode = {
      type: "capture",
      fps: s.cfg.stream.fps,
      preview: h.admins.size > 0,
      monitor: h.monitors.size > 0,
      record: this.output.state !== "Off",
    }
    if (h.game && this.lastMode !== JSON.stringify(mode)) {
      this.lastMode = JSON.stringify(mode)
      h.send(mode)
    }
  }
  endPreview() {
    if (this.rehearsal && this.q.active)
      this.s.run(
        "UPDATE patients SET started=started+? WHERE status='PLAYING'",
        Date.now() - this.pausedAt,
      )
    this.rehearsal = undefined
  }
  warm() {
    if (!this.hub.game) return
    const list = this.q
      .list(this.s.cfg.perf.prefetch)
      .filter((r) => r.status === "READY")
      .map((r) => {
        const { visualId, episodeId, scene, variant, avatarSeed, nextScene } = this.p.packet(
          this.q.row(r.id)!,
        )
        return { visualId, episodeId, scene, variant, avatarSeed, nextScene }
      })
    const signature = JSON.stringify(list)
    if (this.lastPlan !== signature) {
      this.lastPlan = signature
      this.expected = new Map(list.map((r) => [r.visualId, r.episodeId]))
      for (const id of this.prepared)
        if (!list.some((r) => r.visualId === id)) this.prepared.delete(id)
      this.hub.send({ type: "preload", list })
    }
  }
  tick() {
    if (this.rehearsal && Date.now() > this.rehearsal.until) {
      this.hub.send({ type: "previewStop" })
      this.endPreview()
    }
    const { q, p, hub: h } = this
    const active = q.active
    if (
      h.game &&
      (Date.now() - h.last > 10000 ||
        (!this.rehearsal && active && Date.now() - active.started > 120000))
    ) {
      h.game.terminate()
      return
    }
    if (this.lastVersion !== q.version) {
      this.lastVersion = q.version
      p.tick()
      for (const row of q.list(q.s.cfg.perf.prefetch))
        if (row.status === "WAITING" || row.status === "PREPARING") {
          const url = q.row(row.id)?.profilePictureUrl
          if (url) void photo(url)
        }
      this.warm()
      this.sync()
    }
    if (h.game && !active && !this.rehearsal) {
      const first = q.list(1)[0]
      if (first?.status !== "READY" || !this.prepared.has(p.packet(q.row(first.id)!).visualId))
        return
      const row = q.play()
      if (row) {
        const bundle = p.packet(row)
        this.prepared.delete(bundle.visualId)
        this.expected.delete(bundle.visualId)
        h.send({ type: "episode", bundle, picture: cachedPhoto(row.profilePictureUrl) })
      }
    }
  }
  meter() {
    const curr = times()
    this.cpu = Math.max(
      0,
      Math.min(
        100,
        Math.round(100 * (1 - (curr[0] - this.prev[0]) / Math.max(1, curr[1] - this.prev[1]))),
      ),
    )
    this.prev = curr
    this.sync()
    this.input.health()
    if (this.hub.admins.size) this.hub.publish({ type: "status", ...this.status() })
  }
  status() {
    const { q, p, s, hub: h } = this,
      active = q.active,
      first = q.list(1)[0],
      c = s.cfg
    const count = p.ai.calls + p.tts.calls
    const m = h.game ? h.metrics : {}
    return {
      version: q.version,
      now: Date.now(),
      game: !!h.game,
      phase: h.phase,
      camera: m.shot || h.camera,
      scene: m.scene,
      sceneMs: m.switchMs,
      sceneChanges: m.transitions,
      beat: m.beat,
      sceneTime: m.time,
      draws: m.draws,
      nodes: m.nodes,
      prepared: this.prepared.size,
      rehearsal: this.rehearsal,
      history: s.read("storyHistory", { used: {} }),
      fps: m.fps || 0,
      frameMs: m.frameMs || 0,
      dropped: m.dropped || 0,
      renderer: m.renderer || "",
      gameMemory: m.memory || 0,
      cpu: this.cpu,
      ram: totalmem() - freemem(),
      totalRam: totalmem(),
      rss: process.memoryUsage().rss,
      active: active
        ? {
            id: active.id,
            username: active.username,
            comment: active.moderatedComment,
            ...JSON.parse(active.bundle),
            a: undefined,
            b: undefined,
          }
        : null,
      ...q.counts(),
      delay: !h.game
        ? "Menunggu Godot"
        : s.read("paused", false)
          ? "Antrean dijeda"
          : first && first.status !== "READY"
            ? "#" + first.id + " · " + (first.reason || "Menunggu worker")
            : "",
      ai: p.mock ? "Mock" : p.ai.last,
      tts: c.tts.provider === "mock" ? "Mock" : p.tts.last,
      sim: this.sim,
      tt: this.input.status,
      stream: this.output.state,
      video: this.output.file,
      lost: this.output.dropped,
      aiMs: p.ai.latency,
      ttsMs: p.tts.latency,
      speech: {
        firstMs: p.audio.firstAudioMs,
        totalMs: p.audio.synthMs,
        seconds: p.audio.seconds,
        rendered: p.audio.rendered,
        rtf: p.audio.seconds ? p.audio.synthMs / 1000 / p.audio.seconds : 0,
        hits: p.audio.hits,
        misses: p.audio.misses,
      },
      cache: Math.round((p.audio.hits / Math.max(1, p.audio.hits + p.audio.misses)) * 100),
      cacheMB: p.audio.size / 1048576,
      error: Math.round(((p.ai.errors + p.tts.errors) / Math.max(count, 1)) * 1000) / 10,
      uptime: (Date.now() - this.started) / 1000,
      fault: p.fault,
      role: { doctor: role(q, "DOCTOR")?.username, director: role(q, "DIRECTOR")?.username },
      next: q.list(5),
      preview: !!this.frame,
    }
  }
  settings() {
    const k = this.p.k
    return {
      config: this.s.cfg,
      importedMusic: existsSync(join(this.s.folder, "studio.wav")),
      keys: { aiKey: !!k.aiKey, larasToken: !!k.larasToken, streamKey: !!k.streamKey },
      reviewed: process.env.LIVE_GIFTS_REVIEWED === "1",
    }
  }
}
