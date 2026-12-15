import { diagnosisLines } from "../ai/diagnosis.ts"
import { matchesComplaint, topicFor } from "../ai/lines.ts"
import { beatDuration } from "../../../shared/pacing.ts"
import { variants, catalogById, type Tag, type Variant } from "../../../shared/stories.ts"
import type { Outcome, Action } from "../../../shared/catalog.ts"
import type { Config } from "../../../config/settings.ts"

export type History = {
  last?: Variant
  episode?: string
  used: Partial<Record<Variant, number>>
}
export type Match = {
  text: string
  outcome: Outcome
  forced?: Action | null
  event?: string | null
}
export function classify(comment: string): Tag {
  if (matchesComplaint("HEART", comment) || matchesComplaint("DRIZZLE", comment)) return "heart"
  if (matchesComplaint("GAME", comment)) return "game"
  if (matchesComplaint("WALLET", comment) || /belanja|ongkir|gaji/iu.test(comment)) return "money"
  if (
    matchesComplaint("CHICKEN", comment) ||
    /ayam|makan|lapar|mi goreng|kulkas|bakso|nasi/iu.test(comment)
  )
    return "food"
  return "other"
}
const neutral = new Set<Variant>(["HAPPY_WALK", "FACEPALM", "BED_PUSH", "VAN"])
export type Plan = {
  allowed: Variant[]
  selected?: Variant
  model?: boolean
  general?: Variant
  forced?: boolean
}

// Model selection and offline simulation share playback constraints. Only the
// simulator infers the subject of a complaint from local patterns.
function candidates(c: Config, p: Match, h: History, now: number, model: boolean) {
  const f = c.cinematic,
    tag = model ? undefined : classify(p.text)
  const valid = variants.filter((id) => {
    const story = catalogById[id],
      v = f.variants[id]
    if (
      !v.enabled ||
      !v.weight ||
      !c.game.actions.includes(story.action) ||
      !f.scenes.includes(story.scene) ||
      (story.notes && !f.scenes.includes(story.notes))
    )
      return false
    if (!story.outcomes.includes(p.outcome) || !v.outcomes.includes(p.outcome)) return false
    if (tag && v.tags.length && !v.tags.includes(tag)) return false
    if (
      !model &&
      ["DOOR_JAM", "PAPER_TRAIL", "CHICKEN"].includes(id) &&
      !matchesComplaint(id, p.text)
    )
      return false
    if ((h.used[id] ?? 0) + v.cooldown * 1000 > now) return false
    return v.rarity !== "RARE" || f.rare > 0
  })
  // A priority gift cannot rewrite an existing outcome or bypass a disabled location.
  const override =
    p.event === "VIP" && p.forced === "DIRECTOR_CALL" && valid.includes("VIP_CALL")
      ? ["VIP_CALL" as const]
      : valid.filter((id) => catalogById[id].action === p.forced)
  const natural = model
    ? valid
    : valid.filter((id) => matchesComplaint(id, p.text) || neutral.has(id))
  return { pool: override.length ? override : natural, forced: override.length > 0 }
}

function preventRepeat(f: Config["cinematic"], h: History, pool: Variant[]) {
  if (f.prevent && h.last && catalogById[h.last]) {
    const other = pool.filter((id) => catalogById[id].action !== catalogById[h.last!].action)
    if (other.length) pool = other
    else if (pool.length > 1) pool = pool.filter((id) => id !== h.last)
  }
  if (f.prevent && h.last && f.variants[h.last]?.rarity === "RARE" && pool.includes(h.last))
    return pool.filter((id) => id !== h.last)
  return pool
}
export function eligible(c: Config, p: Match, h: History = { used: {} }, now = Date.now()) {
  return preventRepeat(c.cinematic, h, candidates(c, p, h, now, false).pool)
}

const generalScenes: Record<Outcome, Variant[]> = {
  SEMBUH: ["HAPPY_WALK", "FACEPALM"],
  RAWAT_INAP: ["BED_PUSH", "FACEPALM"],
  DIRUJUK: ["VAN", "FACEPALM"],
}

export function modelPlan(c: Config, p: Match, h: History = { used: {} }, now = Date.now()): Plan {
  const { pool, forced } = candidates(c, p, h, now, true)
  const allowed = preventRepeat(c.cinematic, h, pool)
  // A tag restriction makes an otherwise general variant unsuitable as a catch-all.
  const general = generalScenes[p.outcome].find(
    (id) => allowed.includes(id) && !c.cinematic.variants[id].tags.length,
  )
  return { model: true, allowed, general, forced: forced && allowed.length > 0 }
}

export function plan(c: Config, p: Match, h: History, random = Math.random): Plan {
  const f = c.cinematic,
    allowed = eligible(c, p, h)
  const rare = random() * 100 < f.rare
  const tier = allowed.filter((id) => (f.variants[id].rarity === "RARE") === rare)
  const candidates = tier.length ? tier : allowed
  // Do not let a rare draw replace a concrete primary topic (e.g. running
  // out of money on Monday) with an incidental secondary match.
  const focus = topicFor(p.text)
  const direct =
    focus &&
    allowed.includes(focus) &&
    (f.variants[focus].rarity === "NORMAL" || candidates.includes(focus))
      ? [focus]
      : []
  const related = candidates.filter((id) => matchesComplaint(id, p.text))
  const pool = direct.length ? direct : related.length ? related : candidates
  const weight = (id: Variant) => f.variants[id].weight * (f.variants[id].tags.length ? 2 : 1)
  let roll = random() * pool.reduce((sum, id) => sum + weight(id), 0)
  const selected = pool.find((id) => (roll -= weight(id)) < 0) ?? pool.at(-1)
  return { selected, allowed }
}
export function timeline(c: Config, id?: Variant, diagnosis?: string) {
  const f = c.cinematic
  // Give the reader a short lead before stamping, then hold the configured time.
  const stampAt = diagnosis ? 0.48 + 0.09 * diagnosis.split(" ").length : 0
  const timing = {
    entry: c.game.entry,
    result: stampAt + c.game.result,
    ...(diagnosis ? { stampAt, diagnosisLines: diagnosisLines(diagnosis) } : {}),
  }
  if (!id)
    return {
      scene: "ConsultationRoom",
      duration: 0.55,
      ...timing,
      shots: [],
      sfx: [],
    }
  const s = catalogById[id],
    v = f.variants[id]
  // Phone dialogue has its own clock. Only the payoff runs after the stamp.
  const duration =
    id === "VIP_CALL"
      ? Math.min(v.max, beatDuration(c, "GOLD_CHAIR"))
      : id === "HOTLINE"
        ? 0.92
        : beatDuration(c, id)
  return {
    scene: s.scene,
    nextScene: s.notes,
    shots: s.shots,
    sfx: s.sfx,
    anchor: s.entry,
    duration,
    ...timing,
    rarity: v.rarity,
  }
}
