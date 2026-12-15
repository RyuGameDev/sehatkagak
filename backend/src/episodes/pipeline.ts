import { matchesComplaint } from "../ai/lines.ts"
import { validDiagnosis } from "../ai/diagnosis.ts"
import { comment, clusters, doctorBubble } from "./dialogue.ts"
import { actingPlan } from "./acting.ts"
import { existsSync } from "node:fs"
import { join } from "node:path"
import { setTimeout as sleep } from "node:timers/promises"
import {
  plan,
  eligible,
  modelPlan,
  timeline,
  type History,
  type Match,
  type Plan,
} from "./stories.ts"
import type { Variant } from "../../../shared/stories.ts"
import { type Outcome } from "../../../shared/catalog.ts"
import type { Config } from "../../../config/settings.ts"
import { Queue, pending, type Patient } from "../queue/queue.ts"
import { Pool, Breaker, type Secrets } from "./jobs.ts"
import { AudioCache, type Voice, type Clip } from "../tts/providers.ts"
import {
  resolveAI,
  MockAIProvider,
  directorLine,
  fallback,
  safety,
  type Reply,
} from "../ai/providers.ts"
import { InputError } from "../moderation/index.ts"
export class Pipeline {
  q: Queue
  k: Secrets
  audio: AudioCache
  ai = new Breaker()
  tts = new Breaker()
  aiJobs: Pool
  ttsJobs: Pool
  reserved = new Map<number, Variant>()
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
      if (
        !b.visualId ||
        (!b.safe && typeof b.hasSetup !== "boolean") ||
        (!b.safe && !this.mock && (!b.sceneSource || b.sceneSource === "mock")) ||
        !b.doctorLines ||
        !b.displayedComment ||
        (!b.safe && !validDiagnosis(b.diagnosisLabel, b.dialogue)) ||
        [b.a, b.b, b.call?.audio].some((c) => c && !this.exists(c))
      )
        q.s.run("UPDATE patients SET status='WAITING',bundle=NULL WHERE id=?", row.id)
    }
  }
  exists(c: Clip) {
    return /^[a-f0-9]{64}$/.test(c.key) && existsSync(join(this.audio.dir, c.key + ".wav"))
  }
  get mock() {
    return resolveAI(this.q.s.cfg, this.k) instanceof MockAIProvider
  }
  scenePlan(c: Config, p: Match, h: History): Plan {
    return resolveAI(c, this.k) instanceof MockAIProvider ? plan(c, p, h) : modelPlan(c, p, h)
  }
  async doctor(
    id: number,
    text: string,
    outcome: Outcome,
    signal: AbortSignal,
    c = this.q.s.cfg,
    preview = false,
    choice?: Plan,
    cut = false,
  ): Promise<Reply & { mockAI?: boolean }> {
    const input = {
      cutJoke: cut && Math.random() * 100 < c.cinematic.cutJoke,
      text,
      outcome,
      cfg: c,
      secrets: this.k,
      plan: choice ?? this.scenePlan(c, { text, outcome }, { used: {} }),
    }
    if (!input.plan.model && !input.plan.selected) return { ...fallback(input), mockAI: true }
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
        return { ...fallback(input), mockAI: true }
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
  async build(p: Patient, controller: AbortController, choice?: Plan) {
    const { signal } = controller,
      { s } = this.q,
      c = s.cfg
    this.protectedClips.set(signal, new Set())
    const voice =
      c.tts.patient === "auto"
        ? p.avatarSeed % 2
          ? "patient_female"
          : "patient_male"
        : c.tts.patient
    try {
      // Keep the individual voice bounded before revealing the visible prefix to the doctor.
      // Different patients still run in parallel, sorted by queue priority.
      let visible = comment(p.originalComment, c)
      const speakPatient = () => this.say(p.id, visible.displayedComment, voice, signal, c)
      let a = await speakPatient()
      for (let retry = 0; a && a.duration > c.cinematic.patientSeconds; retry++) {
        if (!c.cinematic.truncation || retry === 3) {
          a = null
          break
        }
        const limit = Math.floor(
          ((clusters(visible.displayedComment).length * c.cinematic.patientSeconds) / a.duration) *
            0.9,
        )
        const shorter = comment(p.originalComment, c, limit)
        if (shorter.displayedComment === visible.displayedComment) {
          a = null
          break
        }
        visible = shorter
        a = await speakPatient()
      }
      signal.throwIfAborted()
      const text = visible.displayedComment
      if (text !== p.moderatedComment) {
        s.run(
          "UPDATE patients SET moderatedComment=? WHERE id=? AND status='PREPARING'",
          text,
          p.id,
        )
        choice = undefined
        this.reserved.delete(p.id)
      }
      if (!p.safe && !choice) {
        const match = { text, outcome: p.outcome, forced: p.forced, event: p.event }
        choice = this.scenePlan(c, match, s.read<History>("storyHistory", { used: {} }))
        if (choice.selected && this.live.get(p.id) === controller)
          this.reserved.set(p.id, choice.selected)
      }
      const reply: Reply & { mockAI?: boolean } = p.safe
        ? safety
        : await this.doctor(p.id, text, p.outcome, signal, c, false, choice, visible.isTruncated)
      signal.throwIfAborted()
      if (reply.variant && this.live.get(p.id) === controller)
        this.reserved.set(p.id, reply.variant)
      s.run(
        "UPDATE patients SET reason='Menunggu audio dokter' WHERE id=? AND status='PREPARING'",
        p.id,
      )
      const doctorLines = doctorBubble(reply.dialogue, c)
      const phone = directorLine(reply.variant, text)
      const callRows = phone && doctorBubble(phone, c)
      if (!doctorLines || (phone && !callRows)) throw new InputError("Dialog tidak muat")
      const call = phone
        ? {
            dialogue: phone,
            doctorLines: callRows,
            shot: "DOCTOR_LEFT_3Q",
            choices: ["DOCTOR_FRONT_MEDIUM"],
            audio: await this.say(p.id, phone, c.tts.doctor, signal, c),
          }
        : undefined
      const b = await this.say(p.id, reply.dialogue, c.tts.doctor, signal, c)
      signal.throwIfAborted()
      if ([a, b, call?.audio].some((clip) => clip && !this.exists(clip))) {
        s.run(
          "UPDATE patients SET status='WAITING', reason='Memulihkan WAV' WHERE id=? AND status='PREPARING'",
          p.id,
        )
        return
      }
      const source = this.mock ? "mock" : reply.mockAI ? "fallback" : c.ai.provider
      // VIP captions mention an uncle. Only use them with a matching phone line.
      const specific = choice?.model && !choice.forced && reply.variant !== "VIP_CALL"
      const bundle = {
        ...visible,
        hasSetup:
          !!reply.variant &&
          !reply.isGeneral &&
          (specific || matchesComplaint(reply.variant, text)),
        sceneSource: p.safe ? "safe" : source,
        doctorLines,
        call,
        ...reply,
        mockAI: !p.safe && (source === "mock" || source === "fallback"),
        acting: actingPlan(c, text, reply, a, b, !!p.safe),
        action: reply.variant ? reply.action : "NONE",
        variant: reply.variant || "",
        ...timeline(c, reply.variant, p.safe ? undefined : reply.diagnosisLabel),
        visualId: [p.episodeId, reply.variant || "NONE", c.cinematic.variety].join("/"),
        subtitles: [text, ...(phone ? [phone] : []), reply.dialogue],
        id: p.id,
        episodeId: p.episodeId,
        username: p.username,
        originalComment: text,
        avatarSeed: p.avatarSeed,
        safe: !!p.safe,
        outcome: p.outcome,
        a,
        b,
      }
      s.run(
        "UPDATE patients SET status='READY',bundle=?,reason=? WHERE id=? AND status='PREPARING'",
        JSON.stringify(bundle),
        a && b && (!call || call.audio) ? "Audio siap" : "Subtitle tanpa audio",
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
      if (this.live.get(p.id) === controller) {
        this.live.delete(p.id)
        this.reserved.delete(p.id)
      }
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
        this.reserved.delete(id)
      }
    // Never discard an in-flight bundle merely because it moved. Pending pool jobs are re-ranked.
    const history = q.s.read<History>("storyHistory", { used: {} })
    for (const row of rows) {
      const full = q.row(row.id)!
      const match = {
        text: full.moderatedComment,
        forced: full.forced,
        outcome: full.outcome,
        event: full.event,
      }
      const booked = this.reserved.get(row.id) || (full.bundle && JSON.parse(full.bundle).variant)
      if (booked && full.episodeId !== history.episode) {
        // The head can change during prefetch. Recheck playback constraints,
        // without reinterpreting a model's choice using offline keywords.
        const options = this.mock
          ? eligible(c, match, history)
          : modelPlan(c, match, history).allowed
        if (row.id === order[0] && !options.includes(booked)) {
          this.live.get(row.id)?.abort()
          this.live.delete(row.id)
          this.reserved.delete(row.id)
          q.s.run(
            "UPDATE patients SET status='WAITING',bundle=NULL WHERE id=? AND " + pending,
            row.id,
          )
          row.status = "WAITING"
        } else {
          history.last = booked
          history.used[history.last!] = Date.now()
        }
      }
      const promotion =
        row.id === order[0] && Array.from(this.live.keys()).some((id) => !order.includes(id))
      if (row.status !== "WAITING" || this.live.size >= c.perf.workers + (promotion ? 1 : 0))
        continue
      const p = q.prepare(row.id)
      if (p) {
        const ctrl = new AbortController()
        this.live.set(row.id, ctrl)
        const choice = p.safe
          ? undefined
          : this.scenePlan(c, { ...match, outcome: p.outcome }, history)
        if (choice?.selected) {
          history.last = choice.selected
          history.used[history.last] = Date.now()
          this.reserved.set(row.id, history.last)
        }
        void this.build(p, ctrl, choice)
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
    const b = JSON.parse(p.bundle)
    const cfg = this.q.s.cfg
    return {
      ...b,
      ...timeline(cfg, b.variant || undefined, p.safe ? undefined : b.diagnosisLabel),
      acting: actingPlan(cfg, p.moderatedComment, b, b.a, b.b, !!p.safe),
      event: p.event,
    }
  }
  stop() {
    for (const c of this.live.values()) c.abort()
    this.live.clear()
    this.reserved.clear()
    this.idleAbort?.abort()
    this.idleAbort = undefined
    this.idle = undefined
  }
  update(c: Config, k: Secrets) {
    const { s } = this.q,
      old = s.cfg
    const changed = (a: unknown, b: unknown) => JSON.stringify(a) !== JSON.stringify(b)
    const reroll = changed(
      [c.game.difficulty, c.game.weights],
      [old.game.difficulty, old.game.weights],
    )
    const reset =
      changed(
        [
          old.ai,
          old.tts.registry,
          old.tts.style,
          old.tts.expressive,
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
          old.game.maxComment,
          old.cinematic.truncation,
          old.cinematic.bubbleLines,
          old.cinematic.doctorLines,
          old.cinematic.patientSeconds,
          old.cinematic.cutJoke,
          old.game.actions,
          old.cinematic.variants,
          old.cinematic.scenes,
          old.cinematic.rare,
          old.cinematic.prevent,
          old.cinematic.variety,
          this.k.aiKey,
          this.k.larasToken,
        ],
        [
          c.ai,
          c.tts.registry,
          c.tts.style,
          c.tts.expressive,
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
          c.game.maxComment,
          c.cinematic.truncation,
          c.cinematic.bubbleLines,
          c.cinematic.doctorLines,
          c.cinematic.patientSeconds,
          c.cinematic.cutJoke,
          c.game.actions,
          c.cinematic.variants,
          c.cinematic.scenes,
          c.cinematic.rare,
          c.cinematic.prevent,
          c.cinematic.variety,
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
    for (const r of this.q.s.all(
      "SELECT bundle FROM patients WHERE status IN ('READY','PLAYING')",
    )) {
      const b = JSON.parse(r.bundle)
      for (const clip of [b.a, b.b, b.call?.audio]) if (clip) pins.add(clip.key)
    }
    await this.audio.clean(this.q.s.cfg, pins, all)
  }
}
