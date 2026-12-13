import { mkdirSync, copyFileSync, existsSync } from "node:fs"
import { join } from "node:path"
import sharp, { type OverlayOptions } from "sharp"
import { avatarNames } from "../shared/stories.ts"

const root = process.env.RS_DATA || "data"
const target = "docs/preview/phase2"
mkdirSync(target, { recursive: true })
const src = (s: string) => join(root, s + ".png")
type Shot = [string, string]
async function sheet(id: string, cells: Shot[], cols: number, w: number) {
  const h = Math.round((w * 16) / 9),
    gap = 18,
    cap = 46
  const list: OverlayOptions[] = []
  for (const [i, [label, file]] of cells.entries()) {
    const left = gap + (i % cols) * (w + gap),
      top = gap + Math.floor(i / cols) * (h + gap + cap)
    const input = await sharp(file).resize(w, h).png().toBuffer()
    const caption = Buffer.from(
      '<svg width="' +
        w +
        '" height="' +
        cap +
        '"><text x="8" y="29" font-family="Arial, sans-serif" font-weight="bold" font-size="18" fill="#70f1d3">' +
        label.replaceAll("&", "&amp;").replaceAll("<", "&lt;") +
        "</text></svg>",
    )
    list.push({ input: caption, left, top }, { input, left, top: top + cap })
  }
  await sharp({
    create: {
      width: cols * (w + gap) + gap,
      height: Math.ceil(cells.length / cols) * (h + gap + cap) + gap,
      channels: 3,
      background: "#10263b",
    },
  })
    .composite(list)
    .png()
    .toFile(join(target, id + ".png"))
}
const shots: Shot[] = [
  ["Ruang pemeriksaan", "ESTABLISHING_WIDE"],
  ["Dua arah", "SIDE_TWO_SHOT"],
  ["Melalui bahu dokter", "OVER_SHOULDER_DOCTOR"],
  ["Sudut pasien", "PATIENT_MEDIUM"],
  ["Detail dokter", "DOCTOR_CLOSEUP"],
  ["Telepon merah", "PHONE_INSERT"],
]
for (const [, key] of shots) copyFileSync(src("shots/" + key), join(target, key + ".png"))
await sheet(
  "cameras",
  shots.map(([label, key]) => [label, src("shots/" + key)]),
  3,
  330,
)
await sheet(
  "comparison",
  [
    ["01    Sebelum    /    35ad128", "docs/preview/kamera-lebar.png"],
    ["02    Sesudah    /    Phase 2", src("shots/ESTABLISHING_WIDE")],
  ],
  2,
  480,
)
await sheet(
  "avatars",
  avatarNames.map((name, i) => [name, src("gallery/" + i + "-0")]),
  6,
  213,
)
const frames = [
  ["Serah terima", "HAPPY_WALK-1"],
  ["Suster datang", "SPRINT-2"],
  ["Rontgen", "WALLET-3"],
  ["Di balik tirai", "CIRCUS-3"],
  ["Kepala jumbo", "DOOR_JAM-3"],
  ["Payung berdua", "CLOUD_SHELTER-3"],
  ["Ranjang tanpa rem", "BED_RUNAWAY-2"],
  ["Tepok jidat", "FACEPALM-1"],
  ["Telepon direktur", "HOTLINE-1"],
  ["Lift VIP", "GOLD_CHAIR-2"],
  ["Halaman rumah sakit", "VAN-1"],
  ["Cuti mendadak", "VACATION-3"],
]
await sheet(
  "stories",
  frames.map(([label, key]) => [label, src("gallery/" + key)]),
  4,
  262,
)
const folder = process.argv[2]
if (folder) {
  for (const file of ["cinema.png", "anchors.png", "cinema-mobile.png"])
    if (existsSync(join(folder, file))) copyFileSync(join(folder, file), join(target, file))
}
console.log("Screenshots", target)
