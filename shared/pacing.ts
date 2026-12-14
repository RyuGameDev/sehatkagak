import type { Config } from "../config/settings.ts"
import { catalogById, type Variant } from "./stories.ts"
export function beatDuration(c: Config, id: Variant) {
  const s = catalogById[id],
    f = c.cinematic,
    v = f.variants[id]
  // Pacing affects visual beats only. Audio completion owns the talk phases.
  const signature: Partial<Record<Variant, number>> = {
    VIP_CALL: 10.65,
    HOTLINE: 6.63,
    GOLD_CHAIR: 9.94,
    PAPER_STORM: 9.96,
    CLOUD_SHELTER: 8.88,
    BED_PUSH: 6.32,
    BED_RUNAWAY: 7.12,
    VAN: 9.54,
    MINI_VAN: 8.95,
    UFO: 7.29,
    DRIZZLE: 5.6,
    HAPPY_WALK: 4.61,
    TABLET_NAP: 9.85,
    SPRINT: 9.25,
    WALLET: 8.92,
    CIRCUS: 5.15,
    DOOR_JAM: 5.23,
    SHIFT_SWAP: 5.27,
    VACATION: 4.7,
    PLAZA_DANCE: 4.943,
    PAPER_TRAIL: 4.57,
  }
  const target =
    f.pacing === "CUSTOM"
      ? s.special
        ? f.special
        : f.normal
      : (signature[id] ?? (s.action === "XRAY" ? 4.821 : s.special ? 5.74 : 3.923))
  const tempo = { FAST: 0.76, BALANCED: 1, ENTERTAINMENT: 1.174, CUSTOM: 1 }[f.pacing]
  return Math.min(
    s.max,
    v.max,
    Math.max(2.5, (target * tempo * f.durationScale) / c.game.actionSpeed),
  )
}
