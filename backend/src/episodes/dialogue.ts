import table from "../../../game/assets/advances.json" with { type: "json" }
import type { Config } from "../../../config/settings.ts"
import { InputError, moderate } from "../moderation/index.ts"

const segmenter = new Intl.Segmenter("id", { granularity: "grapheme" })
export function clusters(s: string) {
  return Array.from(segmenter.segment(s), (v) => v.segment)
}
const widths: Record<string, number> = table.advances
// Godot FontVariation Nunito 820 @28px. The HUD validates each row with the live font.
function advanceOf(g: string) {
  return (
    widths[g] ??
    Math.max(
      table.size,
      Array.from(g).filter((c) => !/[\p{Mark}\u200d]/u.test(c)).length * table.size,
    )
  )
}
export function pixels(s: string) {
  return clusters(s).reduce((sum, g) => sum + advanceOf(g), 0)
}
export function lines(text: string) {
  const rows: string[] = []
  let line = "",
    width = 0
  for (const g of clusters(text)) {
    const advance = advanceOf(g)
    if (width + advance > table.pixels && line.length) {
      const split = line.lastIndexOf(" ")
      const use = split > 0 && g !== " " && pixels(line.slice(split + 1)) + advance <= table.pixels
      rows.push((use ? line.slice(0, split) : line).trimEnd())
      line = use ? line.slice(split + 1) : ""
      width = pixels(line)
    }
    if (line === "" && g === " ") continue
    line += g
    width += advance
  }
  if (line.trim()) rows.push(line.trimEnd())
  return rows
}

export function comment(raw: string, c: Config, audioLimit?: number) {
  const { safe } = moderate(raw, 1500)
  const f = c.cinematic
  const units = clusters(raw)
  let count = Math.min(c.game.maxComment, units.length)
  let reason: string | null = count < units.length ? "character_limit" : null
  if (audioLimit !== undefined && audioLimit < count) {
    count = Math.max(3, audioLimit)
    reason = "audio_limit"
  }
  let shown = reason
    ? units
        .slice(0, count - 1)
        .join("")
        .trimEnd() + "…"
    : raw
  let rows = lines(shown)
  if (rows.length > f.bubbleLines) {
    reason = "bubble_limit"
    let lo = 0,
      hi = count - 1
    while (lo < hi) {
      const n = Math.ceil((lo + hi) / 2)
      if (lines(units.slice(0, n).join("").trimEnd() + "…").length <= f.bubbleLines) lo = n
      else hi = n - 1
    }
    shown = units.slice(0, lo).join("").trimEnd() + "…"
    rows = lines(shown)
  }
  if (reason && !f.truncation && !safe)
    throw new InputError("Komentar melebihi kapasitas balon percakapan")
  return {
    safe,
    displayedComment: shown,
    patientLines: rows,
    isTruncated: !!reason,
    truncationReason: reason,
  }
}

export function speechPages(text: string) {
  // Keep short phrases together and allocate additional time to punctuation.
  const all = lines(text),
    pages: Array<{ rows: string[]; weight: number }> = []
  for (let i = 0; i < all.length;) {
    const size = all.length - i === 4 ? 2 : Math.min(3, all.length - i)
    const rows = all.slice(i, i + size)
    const weight = rows.reduce(
      (n, line) => n + clusters(line).length + (line.match(/[.,!?]/g)?.length || 0) * 4,
      0,
    )
    pages.push({ rows, weight })
    i += size
  }
  return pages
}
