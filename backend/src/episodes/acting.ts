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
  HEART: "RUB_CHIN",
  CHICKEN: "COVER_MOUTH_LAUGH",
  GAME: "ADJUST_GLASSES",
  BED_PUSH: "CALL_NURSE",
  BED_RUNAWAY: "CALL_NURSE",
  BED_SLEEP: "CHECK_WATCH",
  SPRINT: "CALL_NURSE",
  TABLET_NAP: "CALL_NURSE",
  PAPER_TRAIL: "READ_PATIENT_FILE",
  DOOR_JAM: "LEAN_BACK",
  CIRCUS: "POINT_AT_PATIENT",
  DRIZZLE: "RUB_CHIN",
  CLOUD_SHELTER: "SHRUG",
  UFO: "LOOK_AT_CAMERA",
  VAN: "POINT_AT_PATIENT",
  MINI_VAN: "SHRUG",
  FACEPALM: "FACEPALM",
  VACATION: "DROP_PEN",
  SHIFT_SWAP: "EXHAUSTED_SIGH",
  VIP_CALL: "CALL_NURSE",
  GOLD_CHAIR: "CALL_NURSE",
  PAPER_STORM: "POINT_AT_PATIENT",
  HOTLINE: "LEAN_FORWARD",
  PLAZA_DANCE: "NOD_HEAD",
  VICTORY_POSE: "TAP_DESK",
  HAPPY_WALK: "EXHAUSTED_SIGH",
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
  audio?.duration || Math.max(1.7, Math.min(39, text.length / 14))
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
  const listen: Gesture =
    id === "PAPER_TRAIL"
      ? "OPEN_PATIENT_FILE"
      : shock
        ? "WRITE_PRESCRIPTION"
        : (
            [
              "OPEN_PATIENT_FILE",
              "WRITE_PRESCRIPTION",
              "READ_PATIENT_FILE",
              "CHECK_WATCH",
            ] as Gesture[]
          )[r % 4]
  const react: Gesture = shock
    ? "RAISE_EYEBROW"
    : (["NOD_HEAD", "COVER_MOUTH_LAUGH", "RUB_CHIN", "ADJUST_GLASSES"] as Gesture[])[r % 4]
  const auto: Gesture[] = safe
    ? ["NOD_HEAD"]
    : second < 4.8 || accent === response
      ? [response]
      : [accent, response]
  const phrase = (ids: Gesture[]) =>
    ids.map((key, i) => ({
      id: key,
      at: Math.min(0.88, ((i + 0.05) * delay) / ids.length),
      intensity: i === ids.length - 1 ? 0.98 : 0.82,
    }))
  const valid = f.metadata && !safe && line.gestures?.every((g) => shortlist(c, id).includes(g.id))
  const spoken = valid && line.gestures ? line.gestures.slice(0, 2) : phrase(auto)
  // The answering gesture lands on the second clause, leaving room to react.
  if (!(valid && line.gestures) && !safe && second >= 2.4) {
    const last = spoken.at(-1)!
    const start = line.dialogue.search(/[.,!?] +\S/)
    const clause =
      start < 0 ? 0.38 : Math.max(0.22, Math.min(0.64, (start + 2) / line.dialogue.length))
    last.at = Math.min(0.72, Math.max(spoken.length === 1 ? 0.18 : 0.41, clause))
  }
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
          spec.duration * delay * (g.id === "READ_PATIENT_FILE" && seconds > 6 ? 1.75 : 1),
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
  const listenKeys = fit(
    phrase(
      safe
        ? ["NOD_HEAD"]
        : first > 6
          ? [listen, "NOD_HEAD", "READ_PATIENT_FILE", react]
          : [listen, react],
    ),
    first,
  )
  const speakKeys = fit(spoken, second)
  // Only the first shot is ever scheduled. The game can substitute an
  // equivalent angle once, before playback, using actual playback history.
  const camera = (patient: boolean) => {
    const n = patient ? r : (r * 17 + 13) % 100
    const who = patient ? "PATIENT_" : "DOCTOR_"
    const front = who + "FRONT_MEDIUM"
    if (!f.enabled || !f.dynamic || f.preset === "WIDE" || f.preset === "PORTRAIT" || safe)
      return [{ at: 0, shot: front, choices: [] }]
    const angles = [who + "LEFT_3Q", who + "RIGHT_3Q"]
    const hint = !patient && f.metadata && line.cameraHint?.startsWith("DOCTOR_") && line.cameraHint
    const close = patient ? "PATIENT_REACTION_CLOSE" : "DOCTOR_FRONT_CLOSE"
    const shot =
      hint && (f.closeup || !hint.includes("CLOSE"))
        ? hint
        : f.preset === "SHOULDER"
          ? angles[n % 2]
          : f.closeup && (n * 31 + 11) % 100 < f.closeRate
            ? close
            : n < f.frontWeight
              ? front
              : angles[n % 2]
    const choices = [angles[1 - (n % 2)], front, angles[n % 2]].filter((s) => s !== shot)
    return [{ at: 0, shot, choices }]
  }
  return {
    energy: safe ? 0.62 : energy,
    opening: safe
      ? "friendly"
      : c.game.personality !== "NORMAL_BIMO"
        ? expression
        : shock
          ? "suspicious"
          : id === "PAPER_TRAIL" || id === "CIRCUS"
            ? "confused"
            : "exhausted",
    closing: safe
      ? "friendly"
      : c.game.personality !== "NORMAL_BIMO"
        ? line.emotion
        : id === "PAPER_TRAIL"
          ? "shocked"
          : id === "HAPPY_WALK"
            ? "amused"
            : id === "DOOR_JAM" || id === "CIRCUS"
              ? "smug"
              : line.emotion,
    listener: safe ? "friendly" : shock ? "confused" : expression,
    reaction:
      safe || r >= f.reactionRate
        ? "neutral"
        : f.metadata && line.patientReaction
          ? line.patientReaction.toLowerCase()
          : reaction,
    listen: listenKeys,
    speak: speakKeys,
    guest: camera(true),
    doctor: camera(false),
    first,
    second,
  }
}
