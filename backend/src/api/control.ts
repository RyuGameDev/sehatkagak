import { existsSync } from "node:fs"
import { join } from "node:path"
import { cues, gestureIds, faces, behaviors } from "../../../shared/acting.ts"
import { mockDiagnosis } from "../ai/diagnosis.ts"
import { comment } from "../episodes/dialogue.ts"
import { actingPlan } from "../episodes/acting.ts"
import { scenes, shots, variants, catalogById } from "../../../shared/stories.ts"
import { timeline } from "../episodes/stories.ts"
import { randomUUID } from "node:crypto"
import { z } from "zod"
import { ids, outcomes, voices, type Action } from "../../../shared/catalog.ts"
import { schema } from "../../../config/settings.ts"
import { gift } from "../events/gifts.ts"
import { InputError, moderate } from "../moderation/index.ts"
import { choose } from "../tts/providers.ts"
import { endpoint } from "../episodes/jobs.ts"
import { clearPhotos } from "./photos.ts"
import { Studio, token } from "./studio.ts"
// These examples fit even the 15-character limit on a manually queued patient.
const tiny: Record<Action, string> = {
  NORMAL_MEDICINE: "Gajian kapan?",
  GIANT_TABLET: "Mau rebahan.",
  GIANT_INJECTION: "Kebal alarm.",
  XRAY: "Saldo habis.",
  CLOWN_TRANSFORM: "Kucingku viral.",
  BIG_HEAD: "Topi sempit.",
  BROKEN_HEART: "Lagi galau.",
  HOSPITAL_BED: "Ngantuk, Dok.",
  DOCTOR_FACEPALM: "Saya lupa.",
  DIRECTOR_CALL: "Kulkas kosong.",
  VIP_TREATMENT: "Gratis ongkir?",
  AMBULANCE: "Lembur lagi.",
  DOCTOR_GIVE_UP: "Butuh cuti.",
}
const guest = z
  .string()
  .trim()
  .transform((v) => v.replace(/^@/, ""))
  .pipe(z.string().regex(/^[\w.-]{1,32}$/))
export async function control(app: Studio, body: Record<string, unknown>) {
  const { q, p, s, hub: h } = app
  const op = z.string().max(36).parse(body.op)
  const id = () => z.int().positive().parse(body.id)
  const confirm = () => {
    if (body.confirm !== true) throw new InputError("Konfirmasi diperlukan")
  }
  const deadline = AbortSignal.timeout(55000)
  switch (op) {
    case "sfx":
      if (!h.game || !app.sim || app.output.state !== "Off")
        throw new InputError("Uji efek suara saat simulasi berhenti merekam")
      h.send({ type: "sfx", id: z.enum(cues).parse(body.id) })
      break
    case "previewStop":
      h.send({ type: "previewStop" })
      app.endPreview()
      break
    case "preview": {
      if (!h.game || !app.sim || app.output.state !== "Off")
        throw new InputError("Gunakan simulasi dengan Godot aktif dan perekaman berhenti")
      const variant = z.enum(variants).parse(body.variant)
      const story = catalogById[variant]
      const mode = z
        .enum(["story", "camera", "seat", "location", "gesture", "expression", "npc"])
        .parse(body.mode)
      const selection =
        mode === "gesture"
          ? z.enum(gestureIds).parse(body.selection)
          : mode === "expression"
            ? z.enum(faces).parse(body.selection)
            : mode === "npc"
              ? z.enum(behaviors).parse(body.selection)
              : ""
      const avatarSeed = z.int().min(0).max(4294967295).parse(body.avatarSeed)
      const debug = z.boolean().parse(body.debug)
      const shot = z.enum(shots).parse(body.shot)
      const scene = z.enum(scenes).parse(body.scene)
      const key = randomUUID()
      const diagnosisLabel = mode === "story" ? mockDiagnosis("", variant) : undefined
      const bundle = {
        ...timeline(s.cfg, variant, diagnosisLabel),
        variant,
        action: story.action,
        avatarSeed,
        outcome: story.outcomes[0],
        diagnosisLabel: diagnosisLabel ?? story.label,
        displayedComment: story.complaint,
        hasSetup: true,
        previewLabel: diagnosisLabel ? story.label : undefined,
        username: "pratinjau",
        id: 1,
        safe: false,
      }
      const duration = mode === "story" ? bundle.duration + bundle.result : 6
      if (!app.rehearsal) app.pausedAt = Date.now()
      app.rehearsal = {
        key,
        label: mode === "story" ? story.label : mode,
        duration,
        until: Date.now() + duration * 1000 + 3200,
      }
      h.send({ type: "rehearse", mode, selection, bundle, debug, key, shot, scene, duration })
      return app.rehearsal
    }
    case "add": {
      const name = guest.parse(body.username)
      return {
        id: q.add(
          { userId: "sim:" + name.toLowerCase(), username: name },
          z.string().parse(body.text),
        ),
      }
    }
    case "bulk":
      q.bulk(
        z.union([z.literal(1), z.literal(10), z.literal(100), z.literal(1000)]).parse(body.count),
      )
      break
    case "action": {
      const action = z.enum(ids).parse(body.action)
      if (!s.cfg.game.actions.includes(action))
        throw new InputError("Aktifkan tindakan ini di pengaturan")
      const username = "demo_" + token().slice(0, 5)
      const example = variants.find(
        (id) => catalogById[id].action === action && s.cfg.cinematic.variants[id].enabled,
      )
      const sample = example ? catalogById[example].complaint : tiny[action]
      const target = q.add(
        { userId: "sim:" + username, username },
        s.cfg.game.maxComment >= sample.length ? sample : tiny[action],
        undefined,
        action,
      )!
      q.manage("first", target)
      break
    }
    case "up":
    case "down":
    case "first":
    case "skip":
    case "remove":
      q.manage(op, id())
      break
    case "clear":
      confirm()
      q.manage("clear")
      break
    case "pause":
    case "resume":
      q.manage(op)
      break
    case "gift": {
      const target = q.row(id())
      if (
        !target ||
        !target.userId.startsWith("sim:") ||
        !["WAITING", "PREPARING", "READY", "PLAYING"].includes(target.status)
      )
        throw new InputError("Pilih pasien simulasi aktif")
      const coins = z.int().min(1).max(1e6).parse(body.coins),
        repeat = z.int().min(1).max(100).parse(body.repeat)
      const streak = randomUUID()
      for (let i = 1; i <= repeat; i++) {
        const event = gift(q, target, {
          eventId: streak + ":" + i,
          coins,
          giftId: "sim",
          repeat: i,
          streak,
          final: i === repeat,
        })
        if (event) h.send({ type: "gift", ...event })
      }
      break
    }
    case "fault": {
      const key = z.enum(["ai", "tts"]).parse(body.key)
      p.fault[key] = !p.fault[key]
      p[key].until = 0
      p[key].failures = 0
      s.log("Game", "Uji " + key + " " + p.fault[key])
      break
    }
    case "disconnect":
      h.game?.close(1000)
      break
    case "backup":
      await s.snapshot()
      s.log("Database", "Backup selesai")
      break
    case "recover":
      confirm()
      if (q.active) throw new InputError("Jeda dan tunggu episode aktif selesai")
      p.stop()
      s.run("UPDATE patients SET status='WAITING' WHERE status='PREPARING'")
      q.version++
      s.log("Database", "Worker dimulai ulang")
      break
    case "purge":
      confirm()
      if (app.input.status !== "Offline")
        throw new InputError("Putuskan TikTok sebelum menghapus ledger")
      s.tx(() => {
        s.run("DELETE FROM patients WHERE status IN ('COMPLETED','FAILED','SKIPPED')")
        s.run("DELETE FROM ledger")
        s.run("DELETE FROM logs")
        s.run("DELETE FROM kv WHERE k IN ('DIRECTOR','DOCTOR')")
      })
      clearPhotos()
      await p.clean(true)
      q.version++
      break
    case "config": {
      const config = schema.parse(body.config)
      if (config.cinematic.track === "IMPORT" && !existsSync(join(s.folder, "studio.wav")))
        throw new InputError("Impor musik dahulu di Studio sinematik")
      endpoint("ai", config)
      endpoint("tts", config)
      if (config.gifts.live && process.env.LIVE_GIFTS_REVIEWED !== "1")
        throw new InputError("Gift live masih dikunci")
      const newKeys = z
        .object({
          aiKey: z.string().optional(),
          larasToken: z.string().optional(),
          streamKey: z.string().optional(),
        })
        .parse(body.keys || {})
      for (const v of Object.values(newKeys))
        if (v && (!/^[!-~]+$/.test(v) || v.length > 2048))
          throw new InputError("Format kunci tidak valid")
      const k = { ...p.k, ...newKeys }
      if (config.ai.baseURL !== s.cfg.ai.baseURL && newKeys.aiKey === undefined) k.aiKey = ""
      if (config.tts.baseURL !== s.cfg.tts.baseURL && newKeys.larasToken === undefined)
        k.larasToken = ""
      if (config.stream.url !== s.cfg.stream.url && newKeys.streamKey === undefined)
        k.streamKey = ""
      if (
        new URL(config.tts.baseURL).hostname !== "127.0.0.1" &&
        config.tts.provider === "laras" &&
        !k.larasToken
      )
        throw new InputError("Server Laras terpisah memerlukan token")
      if (
        app.output.state !== "Off" &&
        JSON.stringify(config.stream) !== JSON.stringify(s.cfg.stream)
      )
        throw new InputError("Hentikan FFmpeg sebelum mengubah output")
      if (JSON.stringify(k) !== JSON.stringify(p.k)) app.persist(k)
      p.update(config, k)
      app.configure()
      s.log("Game", "Pengaturan disimpan")
      return app.settings()
    }
    case "testAI": {
      const outcome = z.enum(outcomes).default("SEMBUH").parse(body.outcome)
      const text = z.string().parse(body.text)
      const result = comment(text, s.cfg)
      if (result.safe) throw new InputError("Jalur aman aktif, AI dilewati")
      const answer = await p.doctor(
        0,
        result.displayedComment,
        outcome,
        deadline,
        s.cfg,
        true,
        undefined,
        result.isTruncated,
      )
      return {
        ...answer,
        ...result,
        outcome,
        sceneSource: p.mock ? "mock" : s.cfg.ai.provider,
        sceneLabel: answer.variant ? catalogById[answer.variant].label : "Konsultasi saja",
        action: answer.variant ? answer.action : "NONE",
        acting: actingPlan(s.cfg, result.displayedComment, answer),
        mock: p.mock,
        ms: p.ai.latency,
      }
    }
    case "testTTS": {
      const text = z.string().parse(body.text)
      moderate(text, 180)
      const cfg = structuredClone(s.cfg)
      if (body.takes !== undefined) cfg.tts.takes = z.int().min(1).max(3).parse(body.takes)
      const clip = await p.say(0, text, z.enum(voices).parse(body.voice), deadline, cfg, true)
      return { clip, ms: p.tts.latency, takes: cfg.tts.takes }
    }
    case "healthTTS": {
      try {
        const ok = await choose(s.cfg).health(s.cfg, p.k, AbortSignal.timeout(4500))
        if (ok) return { healthy: true }
      } catch {}
      throw new InputError("TTS tidak merespons")
    }
    case "cache":
      await p.clean(true)
      break
    case "connect":
      confirm()
      if (app.rehearsal) throw new InputError("Akhiri pratinjau dulu")
      app.input.connect(guest.parse(body.username))
      break
    case "offline":
      app.input.disconnect()
      break
    case "record":
    case "stream":
      if (op === "stream") confirm()
      if (!h.game || !h.metrics.rate) throw new InputError("Tunggu renderer terhubung")
      if (app.rehearsal) throw new InputError("Akhiri pratinjau dulu")
      app.output.start(op === "stream")
      app.sync()
      break
    case "stop":
      app.output.stop()
      break
    case "shutdown":
      setTimeout(() => app.shutdown(), 150)
      break
    default:
      throw new InputError("Operasi tidak dikenal")
  }
  app.sync()
  return { ok: true }
}
