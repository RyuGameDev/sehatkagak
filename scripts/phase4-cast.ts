import { catalogById, type Variant } from "../shared/stories.ts"
import { fixtures } from "./phase3-cast.ts"
type Cast = [Variant, number, string, string][]
const open: Cast = [
  [
    "HAPPY_WALK",
    8,
    "tio",
    "Dok, senyum saya hilang tiap lihat kalender. Gajian masih dua minggu lagi.",
  ],
  ["PAPER_TRAIL", 3, "mira", "Dok, catatan keluhan saya udah siap. Katanya harus lengkap, kan?"],
  [
    "HOTLINE",
    9,
    "yuda",
    "Dok, tiap buka kulkas isinya cuma angin. Bekal saya kok suka hilang di kantor?",
  ],
]
const episodes: Cast = [
  ...open.slice(0, 2),
  [
    "WALLET",
    1,
    "bayu",
    "Dok, saldo tinggal lima ribu. Kalau dompetnya saya balik, ada harapan uangnya nambah nggak?",
  ],
  [
    "CLOUD_SHELTER",
    11,
    "kiki",
    "Dok, sudah pindah kota buat melupakan mantan. Tiap mau keluar malah hujan di atas kepala saya.",
  ],
  [
    "BED_RUNAWAY",
    7,
    "dina",
    "Dok, saya alergi sama hari Senin. Baru dengar alarm saja rasanya pengin kabur sambil tiduran.",
  ],
  [
    "VIP_CALL",
    12,
    "wulan",
    "Dok, saya pesan antrean kelas bisnis. Katanya direktur sendiri yang bakal jawab telepon saya.",
  ],
  [
    "CIRCUS",
    16,
    "doni",
    "Dok, kucing saya lebih terkenal dari saya. Sekarang kalau saya lewat, orang malah nanya kucingnya mana.",
  ],
  [
    "VAN",
    2,
    "ardi",
    "Dok, saya lupa jalan pulang habis lembur. Di peta alamat rumah saya kok masih kantor?",
  ],
  ["DOOR_JAM", 5, "nadia", "Dok, tiap dipuji, topi saya langsung sempit."],
  ["MINI_VAN", 6, "galih", "Dok, bisa pesan jemputan paling hemat?"],
  [
    "GOLD_CHAIR",
    17,
    "danu",
    "Dok, saya kecanduan gratis ongkir. Boleh minta diantar sampai depan?",
  ],
  ["VACATION", 10, "dimas", "Dok, bantal saya minta cuti."],
  ["VICTORY_POSE", 15, "ria", "Dok, saya juara bangun siang."],
  ["BED_SLEEP", 4, "tata", "Dok, saya mau tidur lima menit lagi."],
  ["GAME", 13, "ino", "Dok, habis mabar jempol saya gerak sendiri."],
]
const clinic: Cast = [
  episodes[0],
  ["WALLET", 1, "bayu", "Dok, saldo saya tinggal lima ribu."],
  episodes[1],
  ["CLOUD_SHELTER", 11, "kiki", "Dok, saya sampai pindah kota biar bisa lupa sama mantan."],
  ["CIRCUS", 16, "doni", "Dok, kucing saya lebih terkenal dari saya."],
  episodes[8],
  [
    "VIP_CALL",
    12,
    "wulan",
    "Dok, saya disuruh langsung masuk sama om saya. Katanya udah kenal dokter.",
  ],
  ...episodes.slice(9),
]
export function cast(mode?: string): Cast {
  if (mode === "full") {
    // Start with the connected stories, then cover the rest of the catalog once.
    const recent = cast("comedy").slice(0, count("comedy"))
    const byId = new Map([...fixtures, ...recent, episodes[8]].map((row) => [row[0], row]))
    const first: Variant[] = ["DOOR_JAM", "PAPER_TRAIL", "CHICKEN", "WALLET", "GAME", "HEART"]
    const ordered = [
      ...first.map((id) => byId.get(id)!),
      ...[...byId.values()].filter(([id]) => !first.includes(id)),
    ]
    return ordered.map(([id, look, name]) => [id, look, name, catalogById[id].complaint])
  }
  if (mode === "comedy") {
    const [vitamin, bed, van, wallet, rain, circus, vip, ...waiting] = cast("cards")
    return [
      vitamin,
      bed,
      van,
      wallet,
      ["TABLET_NAP", 5, "bubu", "Dok, tiap mau olahraga malah rebahan. Ada yang praktis?"],
      ["SPRINT", 4, "riko", "Dok, saya kalau dengar alarm malah tidur lagi."],
      rain,
      circus,
      vip,
      ...waiting,
    ]
  }
  if (mode === "cards") {
    // The first three cases have a single eligible outcome in the catalog.
    return [
      episodes[0],
      episodes[4],
      episodes[7],
      clinic[1],
      clinic[3],
      clinic[4],
      clinic[6],
      ...episodes.slice(9),
    ]
  }
  if (mode === "hotfix") return clinic
  return mode === "proto"
    ? [...open, ...episodes.slice(3, 9)]
    : mode === "art"
      ? episodes
      : fixtures
}
export function count(mode?: string) {
  if (mode === "comedy") return 9
  return mode === "hotfix" || mode === "cards"
    ? 7
    : mode === "proto"
      ? 3
      : mode === "art"
        ? 10
        : fixtures.length
}
