import { z } from "zod"
import {
  faces,
  gestureIds,
  cameraHints,
  type Gesture,
  personas,
  persona,
  registry,
} from "../../../shared/acting.ts"
import type { Config } from "../../../config/settings.ts"
import type { Variant } from "../../../shared/stories.ts"
import { seed } from "../moderation/index.ts"
const gesture = z.strictObject({
  id: z.enum(gestureIds),
  at: z.number().min(0).max(1),
  intensity: z.number().min(0).max(1),
})
export const metadata = z.strictObject({
  gestures: z.array(gesture).min(1).max(4).optional(),
  patientReaction: z.enum(faces.map((f) => f.toUpperCase())).optional(),
  cameraHint: z.enum(cameraHints).optional(),
})
export type ActingHints = z.infer<typeof metadata>
type Line = ActingHints & { dialogue: string; emotion: string; variant?: Variant }
const cues: Partial<Record<Variant, Gesture>> = {
  WALLET: "SHAKE_HEAD",
  HEART: "POINT_AT_MONITOR",
  CHICKEN: "COVER_MOUTH_LAUGH",
  GAME: "ADJUST_GLASSES",
  BED_PUSH: "CALL_NURSE",
  BED_RUNAWAY: "CALL_NURSE",
  BED_SLEEP: "CHECK_WATCH",
  SPRINT: "CALL_NURSE",
  PAPER_TRAIL: "READ_PATIENT_FILE",
  DOOR_JAM: "LEAN_BACK",
  CIRCUS: "COVER_MOUTH_LAUGH",
  DRIZZLE: "RUB_CHIN",
  CLOUD_SHELTER: "SHRUG",
  UFO: "LOOK_AT_CAMERA",
  VAN: "POINT_AT_PATIENT",
  MINI_VAN: "SHRUG",
  FACEPALM: "FACEPALM",
  VACATION: "DROP_PEN",
  SHIFT_SWAP: "EXHAUSTED_SIGH",
  VIP_CALL: "CHECK_WATCH",
  GOLD_CHAIR: "CALL_NURSE",
  PAPER_STORM: "POINT_AT_PATIENT",
  HOTLINE: "LEAN_FORWARD",
  PLAZA_DANCE: "NOD_HEAD",
  VICTORY_POSE: "TAP_DESK",
  HAPPY_WALK: "NOD_HEAD",
}
export function shortlist(c: Config, id?: Variant): Gesture[] {
  return [
    ...new Set<Gesture>([
      personas[persona(c.game.personality)][3],
      (id && cues[id]) || "SHRUG",
      "RAISE_EYEBROW",
      "ADJUST_GLASSES",
      "LEAN_FORWARD",
      "SHAKE_HEAD",
      "LOOK_AT_CAMERA",
      "RUB_CHIN",
      "NOD_HEAD",
    ]),
  ]
}
const duration = (audio?: { duration: number } | null, text = "") =>
  audio?.duration || Math.max(1.7, Math.min(14, text.length / 15))
export function actingPlan(
  c: Config,
  text: string,
  line: Line,
  a?: { duration: number } | null,
  b?: { duration: number } | null,
  safe = false,
) {
  const f = c.cinematic,
    id = line.variant,
    r = seed(text + line.dialogue) % 100
  const [, energy, delay, accent, expression] = personas[persona(c.game.personality)]
  const first = duration(a, text),
    second = duration(b, line.dialogue)
  const shock = /saldo|ribu|juta|kalah|mantan|senin|hilang/i.test(text)
  const response = (id && cues[id]) || "NOD_HEAD"
  const listen: Gesture = shock
    ? "WRITE_PRESCRIPTION"
    : (
        ["OPEN_PATIENT_FILE", "WRITE_PRESCRIPTION", "READ_PATIENT_FILE", "CHECK_WATCH"] as Gesture[]
      )[r % 4]
  const react: Gesture = shock
    ? "RAISE_EYEBROW"
    : (["NOD_HEAD", "COVER_MOUTH_LAUGH", "RUB_CHIN", "ADJUST_GLASSES"] as Gesture[])[r % 4]
  const auto: Gesture[] = safe
    ? ["NOD_HEAD"]
    : [
        accent === response ? "LEAN_FORWARD" : accent,
        r % 2 ? "ADJUST_GLASSES" : "RUB_CHIN",
        response,
      ]
  const phrase = (ids: Gesture[]) =>
    ids.map((key, i) => ({
      id: key,
      at: Math.min(0.88, ((i + 0.05) * delay) / ids.length),
      intensity: i === ids.length - 1 ? 0.98 : 0.82,
    }))
  const valid = f.metadata && !safe && line.gestures?.every((g) => shortlist(c, id).includes(g.id))
  const spoken =
    valid && line.gestures
      ? line.gestures
      : phrase(second < 2.6 ? auto.filter((_, i) => i !== 1) : auto)
  const fit = (list: NonNullable<ActingHints["gestures"]>, seconds: number) => {
    let until = 0
    const next = new Map<string, number>()
    return [...list]
      .sort((a, b) => a.at - b.at)
      .flatMap((g, i, sorted) => {
        const spec = registry.gestures[g.id]
        const at = Math.max(until, Math.min(Math.max(0, seconds - 0.38), g.at * seconds))
        if (at < (next.get(g.id) ?? 0) || seconds - at < 0.29) return []
        const limit = Math.max(0.38, (sorted[i + 1]?.at ?? 1) * seconds - at)
        const span = Math.min(
          seconds - at,
          spec.duration * delay,
          spec.interrupt === "finish" ? Math.max(0.67, limit) : limit,
        )
        until = at + span
        next.set(g.id, at + spec.cooldown)
        return [{ ...g, at, duration: span }]
      })
  }
  const reaction = /SPRINT|RUNAWAY|UFO|DOOR_JAM/.test(id || "")
    ? "panic"
    : /HEART|CLOUD|DRIZZLE/.test(id || "")
      ? "sad"
      : /VIP|GOLD/.test(id || "")
        ? "smug"
        : /GAME|WALLET|CIRCUS/.test(id || "")
          ? "embarrassed"
          : ["confused", "friendly", "shocked", "amused"][r % 4]
  const lens = (n: number, who: string) =>
    f.closeup && n < f.closeRate ? who + "_CLOSEUP" : who + "_MEDIUM"
  const hint = f.metadata && line.cameraHint
  const camera = (patient: boolean, seconds: number) => {
    const who = patient ? "PATIENT" : "DOCTOR",
      n = patient ? r : (r * 17 + 13) % 100
    const main =
      f.preset === "SHOULDER" || (f.preset === "STORY" && n % 4 === 0)
        ? "OVER_SHOULDER_" + (patient ? "DOCTOR" : "PATIENT")
        : lens(n, who)
    const firstShot =
      !f.enabled || f.preset === "WIDE"
        ? "ROOM_WIDE"
        : !patient && hint && f.dynamic && (f.closeup || !hint.endsWith("CLOSEUP"))
          ? hint
          : main
    const tracks = [{ at: 0, shot: firstShot }]
    if (
      !safe &&
      f.enabled &&
      f.dynamic &&
      f.preset === "STORY" &&
      seconds >= 2.05 &&
      n < f.reactionRate
    ) {
      if (patient && (shock || n % 2 === 1)) {
        tracks[0].shot = n % 3 === 0 ? "DOCTOR_MEDIUM" : "SIDE_TWO_SHOT"
        tracks.push({ at: Math.max(1.08, seconds * 0.52), shot: main })
      } else
        tracks.push({
          at: seconds - (patient ? 1.29 : 1.61),
          shot: patient ? "DOCTOR_MEDIUM" : n % 2 ? "PATIENT_MEDIUM" : "SIDE_TWO_SHOT",
        })
    }
    return tracks
  }
  return {
    energy: safe ? 0.62 : energy,
    listener: safe ? "friendly" : shock ? "confused" : expression,
    reaction: safe
      ? "neutral"
      : f.metadata && line.patientReaction
        ? line.patientReaction.toLowerCase()
        : reaction,
    listen: fit(phrase(safe ? ["NOD_HEAD"] : [listen, react]), first),
    speak: fit(spoken, second),
    guest: camera(true, first),
    doctor: camera(false, second),
    first,
    second,
  }
}
