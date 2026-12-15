import { catalogById, variants, type Variant } from "../../../shared/stories.ts"
import { pixels } from "../episodes/dialogue.ts"
import { permitted } from "../moderation/index.ts"
import { matchesComplaint } from "./lines.ts"

// These are for offline play, failed generations and Studio previews only.
// A valid provider label always goes to the card unchanged.
const examples: Record<Variant, string> = {
  HAPPY_WALK: "Senyum nunggu gajian",
  VICTORY_POSE: "Juara kesiangan nasional",
  SPRINT: "Kebal bunyi alarm",
  TABLET_NAP: "Bakat rebahan kelas berat",
  WALLET: "Krisis uang stadium akhir",
  GAME: "Jempol lembur tanpa upah",
  HEART: "Mantan numpang mimpi",
  CHICKEN: "Perut konser tunggal",
  CIRCUS: "Kalah pamor sama kucing",
  DOOR_JAM: "Alergi pujian",
  DRIZZLE: "Galau musim hujan",
  CLOUD_SHELTER: "Mantan ikut pindah",
  BED_PUSH: "Kelopak mata mode hemat",
  BED_RUNAWAY: "Alergi Senin sejak Minggu",
  BED_SLEEP: "Lima menit rasa semalam",
  FACEPALM: "Ingatan masih di parkiran",
  PAPER_TRAIL: "Keluhan berseri",
  HOTLINE: "Bekal pindah tangan",
  VIP_CALL: "Kebal antre berkat om",
  GOLD_CHAIR: "Ketagihan gratis ongkir",
  PAPER_STORM: "Struk sepanjang skripsi",
  VAN: "Kantor jadi alamat KTP",
  MINI_VAN: "Hemat sampai ke ongkos",
  VACATION: "Bantal minta pesangon",
  SHIFT_SWAP: "Kebelet tukar profesi",
}

export function mockDiagnosis(text: string, variant?: Variant) {
  if (variant && ["DOOR_JAM", "PAPER_TRAIL"].includes(variant) && matchesComplaint(variant, text))
    return examples[variant]
  if (/saldo|dompet|\buang|bokek|rekening|duit|tanggal tua/i.test(text)) return examples.WALLET
  if (/senin/i.test(text)) return examples.BED_RUNAWAY
  if (/mantan/i.test(text))
    return /pindah/i.test(text) ? examples.CLOUD_SHELTER : "Gagal hapus riwayat hati"
  if (/bekal|kulkas/i.test(text)) return examples.HOTLINE
  if (/lembur|kantor/i.test(text)) return examples.VAN
  if (/libur|cuti/i.test(text)) return "Jatah libur tinggal mitos"
  if (/\bgame|\bgim\b|mobile legends/i.test(text)) return examples.GAME
  const topic = variants.find((id) => matchesComplaint(id, text)) ?? variant
  return topic ? examples[topic] : "Keluhan bikin dokter rapat"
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
