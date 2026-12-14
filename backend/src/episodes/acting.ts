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
    : [
        accent === response ? "LEAN_FORWARD" : accent,
        r % 2 ? "ADJUST_GLASSES" : "RUB_CHIN",
        response,
      ]
  if (!safe && second >= 8 && auto.length === 3) {
    auto[1] =
      id === "WALLET"
        ? "POINT_AT_MONITOR"
        : id === "PAPER_TRAIL"
          ? "READ_PATIENT_FILE"
          : id === "HAPPY_WALK"
            ? "POINT_AT_PATIENT"
            : auto[1]
    if (id === "PAPER_TRAIL" || id === "HAPPY_WALK") auto[2] = "LOOK_AT_CAMERA"
  }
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
  const camera = (patient: boolean, seconds: number) => {
    const n = patient ? r : (r * 17 + 13) % 100
    const front = patient ? "PATIENT_FRONT_MEDIUM" : "DOCTOR_FRONT_MEDIUM"
    const angle = patient
      ? ["PATIENT_LEFT_3Q", "PATIENT_RIGHT_3Q"]
      : ["DOCTOR_LEFT_3Q", "DOCTOR_RIGHT_3Q"]
    const main =
      f.preset === "PORTRAIT" || (f.preset !== "SHOULDER" && n < f.frontWeight)
        ? front
        : angle[n % 2]
    if (!f.enabled || f.preset === "WIDE") return [{ at: 0, shot: "TWO_SHOT", choices: [] }]
    const hint = !patient && f.metadata && f.dynamic && line.cameraHint
    const firstShot = hint && (f.closeup || !hint.endsWith("CLOSEUP")) ? hint : main
    const tracks = [
      {
        at: 0,
        shot: firstShot,
        choices:
          hint || !f.dynamic || f.preset === "PORTRAIT"
            ? []
            : ([angle[1 - (n % 2)], front, angle[n % 2]] as string[]),
      },
    ]
    if (safe || !f.dynamic || seconds < 3.65) return tracks
    const add = (at: number, shot: string) => {
      const prev = tracks.at(-1)!
      if (at - prev.at >= 1.41 && seconds - at >= 1.12 && prev.shot !== shot)
        tracks.push({ at, shot, choices: [] })
    }
    if (patient) {
      // Only leave the guest for a meaningful listening reaction.
      if (f.listen && seconds > 4.1 && n < f.reactionRate) {
        const key =
          seconds > 6 ? listenKeys.find((k) => k.id === "READ_PATIENT_FILE") : listenKeys.at(-1)
        add(
          Math.max(1.81, (key?.at ?? seconds * 0.64) - 0.27),
          seconds > 6 ? "DOCTOR_SIDE_MEDIUM" : shock ? "DOCTOR_LEFT_3Q" : "DOCTOR_FRONT_MEDIUM",
        )
        if (seconds > 7.4) add(seconds - 1.88, f.closeup ? "PATIENT_REACTION_CLOSE" : front)
      } else if (seconds > 6.5) {
        add(seconds * 0.54, firstShot === front ? angle[n % 2] : front)
      }
    } else {
      const last = speakKeys.at(-1)
      if (seconds >= 7.6) {
        const turn = speakKeys.find((k) => k.at >= 2.25)
        const hand = turn?.id || ""
        add(
          turn?.at ?? seconds * 0.362,
          /POINT|CALL|TAP|FILE|WRITE/.test(hand)
            ? "DOCTOR_SIDE_MEDIUM"
            : main === front
              ? angle[n % 2]
              : front,
        )
      }
      if (
        seconds > 10.2 &&
        n < f.reactionRate &&
        !/POINT|CALL|FILE|DROP_PEN|CHECK_WATCH|WRITE|TAP_DESK/.test(last?.id || "")
      )
        add(seconds * 0.59, f.closeup ? "PATIENT_REACTION_CLOSE" : "PATIENT_FRONT_MEDIUM")
      const hands = last && /POINT|CALL|FILE|DROP_PEN|CHECK_WATCH|WRITE|TAP_DESK/.test(last.id)
      if (hands)
        add(
          Math.max(seconds * 0.57, (last?.at ?? 0) - 0.25),
          last?.id === "POINT_AT_MONITOR" ? "DOCTOR_SIDE_MEDIUM" : "DOCTOR_LEFT_3Q",
        )
      else if (f.closeup && (n * 31 + 11) % 100 < f.closeRate)
        add(seconds - Math.min(2.66, seconds * 0.425), "DOCTOR_FRONT_CLOSE")
      else if (n < f.reactionRate)
        add(seconds - 1.62, f.closeup ? "PATIENT_REACTION_CLOSE" : "PATIENT_FRONT_MEDIUM")
      if (tracks.at(-1)!.shot.startsWith("PATIENT_") && seconds > 10)
        add(seconds - 1.96, "DOCTOR_FRONT_MEDIUM")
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
    listen: listenKeys,
    speak: speakKeys,
    guest: camera(true, first),
    doctor: camera(false, second),
    first,
    second,
  }
}
