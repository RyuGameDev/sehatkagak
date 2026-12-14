import registry from "../game/assets/acting.json" with { type: "json" }
export type Gesture = keyof typeof registry.gestures
export type Expression = keyof typeof registry.expressions
export const gestureIds = Object.keys(registry.gestures) as Gesture[]
export const faces = Object.keys(registry.expressions) as Expression[]
export const behaviors = registry.behaviors
export const cameraHints = [
  "DOCTOR_MEDIUM",
  "DOCTOR_CLOSEUP",
  "OVER_SHOULDER_PATIENT",
  "SIDE_TWO_SHOT",
  "ROOM_WIDE",
] as const
export const personalities = [
  "NORMAL_BIMO",
  "FRIENDLY",
  "STRICT",
  "SARCASTIC",
  "EXHAUSTED",
  "CHAOTIC",
  "CUSTOM",
] as const
export type Personality = (typeof personalities)[number]
export const personas = {
  NORMAL_BIMO: [
    "Bimo sudah lelah menjaga poli, tapi tetap peduli. Jawab datar dan sedikit usil seperti dokter yang berusaha tetap serius. Kalau direktur menelepon, mendadak sopan dan sigap. Jangan menyebut kelelahan di setiap jawaban",
    1,
    1,
    "RAISE_EYEBROW",
    "amused",
    "NOD_HEAD",
    false,
  ],
  FRIENDLY: ["hangat dan santai", 0.87, 1.06, "NOD_HEAD", "friendly", "READ_PATIENT_FILE", false],
  STRICT: [
    "tegas, singkat, tanpa merendahkan",
    0.84,
    0.94,
    "TAP_DESK",
    "suspicious",
    "CHECK_WATCH",
    false,
  ],
  SARCASTIC: [
    "sindiran halus, poker face",
    0.95,
    1.06,
    "LOOK_AT_CAMERA",
    "smug",
    "ADJUST_GLASSES",
    true,
  ],
  EXHAUSTED: [
    "lelah jaga malam, humor datar",
    0.81,
    1.15,
    "EXHAUSTED_SIGH",
    "exhausted",
    "LEAN_BACK",
    false,
  ],
  CHAOTIC: [
    "antusias, reaksi cepat dan dramatis",
    1.18,
    0.91,
    "SHRUG",
    "shocked",
    "SHAKE_HEAD",
    true,
  ],
  CUSTOM: ["gaya khusus", 1, 1, "RUB_CHIN", "confused", "READ_PATIENT_FILE", false],
} as const
export function persona(key: string) {
  const legacy: Record<string, Personality> = {
    Friendly: "FRIENDLY",
    "Galak tapi lucu": "STRICT",
    "Sarkastik ringan": "SARCASTIC",
    Absurd: "CHAOTIC",
    "Dokter capek shift malam": "EXHAUSTED",
    Custom: "CUSTOM",
  }
  return legacy[key] ?? personalities.find((n) => n === key) ?? "NORMAL_BIMO"
}
export { registry }

export const cues = [
  "COMEDIC_STING",
  "DRAMATIC_SHOCK",
  "WRONG_ANSWER",
  "RECORD_SCRATCH",
  "CARTOON_BOING",
  "SAD_TROMBONE",
  "COMEDIC_POP",
  "CIRCUS_JINGLE",
  "WHOOSH",
  "ROYAL_FANFARE",
  "SCI_FI_REVEAL",
  "STAMP_APPROVED",
  "STAMP_REJECTED",
  "PHONE_RING",
  "LIFT_DING",
  "DOOR_OPEN",
  "FOOTSTEP",
  "UMBRELLA_OPEN",
  "LIGHT_RAIN",
  "AMBULANCE_SIREN",
  "SCANNER_REVEAL",
] as const
