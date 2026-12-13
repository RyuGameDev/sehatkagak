import { existsSync } from "node:fs"
import { join } from "node:path"
import { setTimeout as sleep } from "node:timers/promises"
import { actions, type Action, type Outcome } from "../../../shared/catalog.ts"
import type { Config } from "../../../config/settings.ts"
import { Queue, pending, type Patient } from "../queue/queue.ts"
import { Pool, Breaker, type Secrets } from "./jobs.ts"
import { AudioCache, type Voice, type Clip } from "../tts/providers.ts"
import { resolveAI, MockAIProvider, fallback, safety, type Reply } from "../ai/providers.ts"
import { InputError } from "../moderation/index.ts"
export class Pipeline {
  q: Queue
  k: Secrets
  audio: AudioCache
  ai = new Breaker()
  tts = new Breaker()
  aiJobs: Pool
  ttsJobs: Pool
  live = new Map<number, AbortController>()
  protectedClips = new Map<AbortSignal, Set<string>>()
  fault = { ai: false, tts: false }
  idle?: Clip
  idleAbort?: AbortController
  constructor(q: Queue, k: Secrets) {
    this.q = q
    this.k = k
    this.audio = new AudioCache(q.s.folder)
    this.aiJobs = new Pool(q.s.cfg.ai.concurrency)
    this.ttsJobs = new Pool(q.s.cfg.tts.concurrency)
    for (const row of q.s.all("SELECT id,bundle FROM patients WHERE status='READY'")) {
      const b = JSON.parse(row.bundle)
      if ([b.a, b.b].some((c) => c && !this.exists(c)))
        q.s.run("UPDATE patients SET status='WAITING',bundle=NULL WHERE id=?", row.id)
    }
  }
  exists(c: Clip) {
    return /^[a-f0-9]{64}$/.test(c.key) && existsSync(join(this.audio.dir, c.key + ".wav"))
  }
  get mock() {
    return resolveAI(this.q.s.cfg, this.k) instanceof MockAIProvider
  }
  async doctor(
    id: number,
    text: string,
    outcome: Outcome,
    signal: AbortSignal,
    c = this.q.s.cfg,
    preview = false,
  ): Promise<Reply> {
    const input = { text, outcome, cfg: c, secrets: this.k }
    return this.aiJobs.add(id, signal, async () => {
      try {
        const response = await this.ai.run(signal, c.ai.timeout, async (s) => {
          if (this.fault.ai && !preview) {
            await sleep(55, undefined, { signal: s })
            throw Error("timeout")
          }
          return resolveAI(c, this.k).generate(input, s)
        })
        this.q.s.log(
          "AI",
          (this.mock ? "Mock" : c.ai.provider) + " #" + id + " " + this.ai.latency + " ms",
        )
        return response
      } catch {
        signal.throwIfAborted()
        this.q.s.log("Error", "AI fallback #" + id)
        if (preview) throw new InputError("AI gagal atau JSON ditolak")
        return fallback(input)
      }
    })
  }
  async say(
    id: number,
    text: string,
    voice: Voice,
    signal: AbortSignal,
    c = this.q.s.cfg,
    preview = false,
  ): Promise<Clip | null> {
    return this.ttsJobs.add(id, signal, async () => {
      try {
        const result = await this.tts.run(signal, c.tts.timeout, (s) => {
          if (this.fault.tts && !preview) throw new InputError("Simulasi TTS")
          return this.audio.clip(text, voice, c, this.k, s)
        })
        this.protectedClips.get(signal)?.add(result.key)
        this.q.s.log("TTS", voice + " #" + id + " " + this.tts.latency + " ms")
        return result
      } catch {
        signal.throwIfAborted()
        this.q.s.log("Error", "TTS gagal #" + id)
        if (preview || c.tts.failure === "skip") throw new InputError("Sintesis suara gagal")
        if (c.tts.failure === "mock") {
          const alt = await this.audio.clip(text, voice, c, this.k, signal, true)
          this.protectedClips.get(signal)?.add(alt.key)
          return alt
        }
        return null
      }
    })
  }
  async build(p: Patient, controller: AbortController) {
    const { signal } = controller,
      { s } = this.q,
      c = s.cfg
    this.protectedClips.set(signal, new Set())
    const voice =
      c.tts.patient === "auto" ? (p.avatarSeed % 2 ? "patient_female" : "patient_male") : c.tts.patient
    try {
      const ai = p.safe
        ? Promise.resolve(safety)
        : this.doctor(p.id, p.moderatedComment, p.outcome, signal, c)
      const [a, [reply, b]] = await Promise.all([
        this.say(p.id, p.originalComment, voice, signal, c),
        ai.then(async (reply) => {
          signal.throwIfAborted()
          s.run(
            "UPDATE patients SET reason='Menunggu audio dokter' WHERE id=? AND status='PREPARING'",
            p.id,
          )
          return [reply, await this.say(p.id, reply.dialogue, c.tts.doctor, signal, c)] as const
        }),
      ])
      signal.throwIfAborted()
      if ([a, b].some((clip) => clip && !this.exists(clip))) {
        s.run(
          "UPDATE patients SET status='WAITING', reason='Memulihkan WAV' WHERE id=? AND status='PREPARING'",
          p.id,
        )
        return
      }
      const bundle = {
        ...reply,
        id: p.id,
        episodeId: p.episodeId,
        username: p.username,
        originalComment: p.originalComment,
        avatarSeed: p.avatarSeed,
        safe: !!p.safe,
        outcome: p.outcome,
        a,
        b,
      }
      s.run(
        "UPDATE patients SET status='READY',bundle=?,reason=? WHERE id=? AND status='PREPARING'",
        JSON.stringify(bundle),
        a && b ? "Audio siap" : "Subtitle tanpa audio",
        p.id,
      )
    } catch {
      if (!signal.aborted) {
        controller.abort()
        s.run(
          "UPDATE patients SET status='FAILED',reason='Audio gagal',ended=? WHERE id=? AND status='PREPARING'",
          Date.now(),
          p.id,
        )
      }
    } finally {
      this.protectedClips.delete(signal)
      if (this.live.get(p.id) === controller) this.live.delete(p.id)
      this.q.version++
    }
  }
  tick() {
    const { q } = this,
      c = q.s.cfg
    const rows = q.list(c.perf.prefetch)
    const order = rows.map((p) => p.id)
    this.aiJobs.order = this.ttsJobs.order = order
    this.aiJobs.limit = c.ai.concurrency
    this.ttsJobs.limit = c.tts.concurrency
    for (const [id, ctrl] of this.live)
      if (q.row(id)?.status !== "PREPARING") {
        ctrl.abort()
        this.live.delete(id)
      }
    // Never discard an in-flight bundle merely because it moved. Pending pool jobs are re-ranked.
    for (const row of rows) {
      const promotion =
        row.id === order[0] && Array.from(this.live.keys()).some((id) => !order.includes(id))
      if (row.status !== "WAITING" || this.live.size >= c.perf.workers + (promotion ? 1 : 0)) continue
      const p = q.prepare(row.id)
      if (p) {
        const ctrl = new AbortController()
        this.live.set(row.id, ctrl)
        void this.build(p, ctrl)
      }
    }
    if (c.game.idle && rows.length && !this.idleAbort && !this.idle && !this.fault.tts) {
      const ctl = (this.idleAbort = new AbortController())
      void this.say(-1, "Silakan tulis satu keluhan lucu di komentar!", c.tts.doctor, ctl.signal, c)
        .then((clip) => {
          if (clip && !ctl.signal.aborted) this.idle = clip
        })
        .catch(() => {})
    }
  }
  packet(p: Patient) {
    const b = JSON.parse(p.bundle),
      c = this.q.s.cfg.game
    const action: Action = p.forced || b.action
    const usable = !p.safe && c.actions.includes(action)
    return {
      ...b,
      action: usable ? action : "NONE",
      event: p.event,
      entry: c.entry,
      result: c.result,
      duration: p.safe ? 0.5 : usable ? Math.max(2, Math.min(4, actions[action][0] / c.actionSpeed)) : 2,
    }
  }
  stop() {
    for (const c of this.live.values()) c.abort()
    this.live.clear()
    this.idleAbort?.abort()
    this.idleAbort = undefined
    this.idle = undefined
  }
  update(c: Config, k: Secrets) {
    const { s } = this.q,
      old = s.cfg
    const changed = (a: unknown, b: unknown) => JSON.stringify(a) !== JSON.stringify(b)
    const reroll = changed([c.game.difficulty, c.game.weights], [old.game.difficulty, old.game.weights])
    const reset =
      changed(
        [
          old.ai,
          old.tts.registry,
          old.tts.provider,
          old.tts.baseURL,
          old.tts.doctor,
          old.tts.patient,
          old.tts.takes,
          old.tts.failure,
          old.game.personality,
          old.game.custom,
          old.game.humor,
          old.game.maxDialogue,
          old.game.actions,
          this.k.aiKey,
          this.k.larasToken,
        ],
        [
          c.ai,
          c.tts.registry,
          c.tts.provider,
          c.tts.baseURL,
          c.tts.doctor,
          c.tts.patient,
          c.tts.takes,
          c.tts.failure,
          c.game.personality,
          c.game.custom,
          c.game.humor,
          c.game.maxDialogue,
          c.game.actions,
          k.aiKey,
          k.larasToken,
        ],
      ) || reroll
    s.tx(() => {
      if (reset)
        s.run(
          "UPDATE patients SET status='WAITING',bundle=NULL,reason=NULL,outcome=CASE WHEN ? THEN NULL ELSE outcome END WHERE " +
            pending,
          +reroll,
        )
      s.write("settings", c)
    })
    if (reset) {
      this.stop()
      this.ai.until = this.tts.until = 0
      this.ai.failures = this.tts.failures = 0
    }
    s.cfg = c
    this.k = k
    this.q.version++
  }
  async clean(all = false) {
    const pins = new Set<string>()
    for (const clips of this.protectedClips.values()) for (const key of clips) pins.add(key)
    if (this.idle) pins.add(this.idle.key)
    for (const r of this.q.s.all("SELECT bundle FROM patients WHERE status IN ('READY','PLAYING')")) {
      const b = JSON.parse(r.bundle)
      for (const clip of [b.a, b.b]) if (clip) pins.add(clip.key)
    }
    await this.audio.clean(this.q.s.cfg, pins, all)
  }
}
