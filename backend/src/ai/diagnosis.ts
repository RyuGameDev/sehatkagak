import { catalogById, variants, type Variant } from "../../../shared/stories.ts"
import { pixels } from "../episodes/dialogue.ts"
import { permitted } from "../moderation/index.ts"
import { topicFor } from "./lines.ts"

// Studio previews use the same examples as the full reel. During live play the
// complaint takes precedence over a prop requested by a gift or a manual action.
export function mockDiagnosis(text: string, variant?: Variant) {
  const topic = text ? topicFor(text, variant) : variant
  if (!topic) return "Keluhan di luar silabus"
  if (text) {
    if (topic === "VICTORY_POSE" && !/siang/i.test(text)) return "Kebanyakan naik podium"
    if (topic === "VACATION" && !/bantal/i.test(text)) return "Jatah libur tinggal mitos"
    if (topic === "HEART" && !/mimpi/i.test(text)) return "Gagal hapus riwayat hati"
    if (topic === "BED_PUSH" && !/olahraga/i.test(text)) return "Baterai badan merah"
    if (topic === "VAN" && !/kantor/i.test(text)) return "Lembur lupa waktu"
    if (topic === "SPRINT" && !/alarm/i.test(text)) return "Bangun perlu penonton"
    if (topic === "HOTLINE" && !/kulkas/i.test(text)) return "Bekal pindah tangan"
    if (topic === "DOOR_JAM" && !/puji/i.test(text)) return "Kepala naik ukuran"
  }
  return catalogById[topic].diagnosis
}

// Balance whole words using the same Nunito metrics as the speech bubbles.
// Up to 395 px at size 28 fits the card at size 22 with room for kerning.
export function diagnosisLines(label: string) {
  if (pixels(label) <= 310) return [label]
  const words = label.split(" ")
  let width = Infinity,
    rows: string[] = []
  for (let i = 1; i < words.length; i++) {
    const halves = [words.slice(0, i).join(" "), words.slice(i).join(" ")]
    const longest = Math.max(...halves.map(pixels))
    if (longest < width) {
      width = longest
      rows = halves
    }
  }
  return width <= 395 ? rows : []
}

const titles = new Set(variants.map((id) => catalogById[id].label.toLowerCase()))

export function validDiagnosis(label: unknown, dialogue: string): label is string {
  if (
    typeof label !== "string" ||
    typeof dialogue !== "string" ||
    label.length > 32 ||
    !/^[\p{L}][\p{L}'’-]*(?: [\p{L}][\p{L}'’-]*){1,5}$/u.test(label)
  )
    return false
  const lower = label.toLowerCase()
  return (
    permitted(label) &&
    !/\b(diagnos[ai]s?|status|sembuh|dirujuk|rujuk|rawat|pulang|action|scene|json|variant|backend|cutscene|gestur|dialogue|flu|batuk|demam|tifus|tipes|migrain|maag|insomnia|covid|kolesterol|gejala)\b|catatan dokter|hasil pemeriksaan/i.test(
      label,
    ) &&
    !titles.has(lower) &&
    !dialogue.toLowerCase().includes(lower) &&
    diagnosisLines(label).length > 0
  )
}
