import catalog from "../game/assets/stories.json" with { type: "json" }
import type { Action, Outcome } from "./catalog.ts"

export const scenes = [
  "ConsultationRoom",
  "HospitalCorridor",
  "HospitalExterior",
  "VIPEntrance",
  "XRayRoom",
  "TreatmentRoom",
  "InpatientRoom",
] as const
export type Scene = (typeof scenes)[number]
export const tags = ["money", "game", "heart", "food", "other"] as const
export type Tag = (typeof tags)[number]
export type Variant = keyof typeof catalog
export interface Story {
  action: Action
  scene: Scene
  outcomes: Outcome[]
  weight: number
  complaint: string
  call?: string
  cue: string
  diagnosis: string
  label: string
  tags: Tag[]
  rarity: "NORMAL" | "RARE"
  cooldown: number
  max: number
  special: boolean
  entry: string
  shots: [number, string][]
  sfx: number[]
  notes: Scene | ""
}
export const catalogById = catalog as unknown as Record<Variant, Story>
export const variants = Object.keys(catalog) as Variant[]
export const avatarNames = [
  "Hoodie",
  "Jas & kumis",
  "Pekerja proyek",
  "Topi santai",
  "Atlet 07",
  "Piyama",
  "Kupluk",
  "Pelajar",
  "Montir",
  "Headphone",
  "Atlet 10",
  "Pahlawan",
  "Pesulap",
  "Koki",
  "Badut",
  "Kelinci",
  "Jenggot",
  "Mohawk",
]
export const shots = [
  "QUEUE_ESTABLISHING",
  "DOCTOR_FRONT_MEDIUM",
  "DOCTOR_FRONT_CLOSE",
  "DOCTOR_LEFT_3Q",
  "DOCTOR_RIGHT_3Q",
  "DOCTOR_SIDE_MEDIUM",
  "PATIENT_FRONT_MEDIUM",
  "PATIENT_LEFT_3Q",
  "PATIENT_RIGHT_3Q",
  "PATIENT_REACTION_CLOSE",
  "TWO_SHOT",
  "HANDOVER",
  "HANDOVER_REVERSE",
  "VICTORY_MEDIUM",
  "PROP_INSERT",
  "TREATMENT_SHOT",
  "QUEUE_DETAIL",
  "ESTABLISHING_WIDE",
  "ROOM_WIDE",
  "PATIENT_MEDIUM",
  "PATIENT_CLOSEUP",
  "DOCTOR_MEDIUM",
  "DOCTOR_CLOSEUP",
  "OVER_SHOULDER_PATIENT",
  "OVER_SHOULDER_DOCTOR",
  "SIDE_TWO_SHOT",
  "PHONE_INSERT",
  "DOOR_TRACKING",
  "TREATMENT_WIDE",
  "TREATMENT_CLOSEUP",
  "EXTERIOR_WIDE",
  "EXIT_TRACKING",
  "CORRIDOR",
  "VIP",
  "XRAY",
  "WARD",
  "ENTRANCE_WIDE",
  "SIDEWALK_TRACKING",
  "AMBULANCE_WIDE",
  "AMBULANCE_PICKUP",
  "AMBULANCE_REAR",
  "AMBULANCE_LOAD",
  "NURSE_CHASE",
  "AMBULANCE_DEPARTURE",
  "LOW_ANGLE_VEHICLE",
  "PATIENT_EXIT_CLOSEUP",
  "EXTERIOR_REACTION",
  "RADIOLOGY_ENTRY",
  "PAPER_READ",
  "SCAN_INSERT",
  "SCAN_REACTION",
  "VIP_LOW",
  "VIP_CATCH",
  "VIP_RETURN",
  "RAIN_WALK",
  "NURSE_ENTRY",
  "TABLET_REVEAL",
  "TABLET_NAP",
  "INJECTION_REVEAL",
  "ESCAPE",
  "PEN_REVEAL",
  "DOOR_PEEK",
  "CORRIDOR_CHASE",
  "DESK_INSERT",
  "WAITING_AREA",
  "EXIT_REACTION",
] as const
export const defaultsById = Object.fromEntries(
  variants.map((id) => {
    const { weight, cooldown, rarity, max, outcomes, tags } = catalogById[id]
    return [id, { weight, cooldown, rarity, max, outcomes, tags, enabled: true }]
  }),
)
