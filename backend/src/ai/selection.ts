import { intent } from "./lines.ts"
import type { Config } from "../../../config/settings.ts"
import { catalogById, tags, variants, type Variant } from "../../../shared/stories.ts"
import type { Plan } from "../episodes/stories.ts"

// Describe the setup the fixed captions need, without giving the model stock
// replies or stamp text to repeat. Adding a story requires describing it here.
const setup: Record<Variant, string> = {
  HAPPY_WALK: "menunggu gajian sampai sulit tersenyum",
  VICTORY_POSE: "menang lomba atau bangga jadi juara",
  TABLET_NAP: "maunya rebahan saja atau malas bergerak",
  SPRINT: "susah bangun pagi meski sudah dibangunkan",
  WALLET: "uang menipis, pengeluaran, utang atau saldo habis",
  GAME: "kebanyakan bermain gim sampai jempol ikut sibuk",
  HEART: "patah hati atau masih teringat seseorang",
  CHICKEN: "perut berisik atau keroncongan, bukan sekadar makanan",
  CIRCUS: "kalah populer dari kucing sendiri",
  DOOR_JAM: "besar kepala karena pujian atau penutup kepala tak muat",
  DRIZZLE: "galau, menangis atau merasa dihujani kesedihan",
  CLOUD_SHELTER: "sudah pindah atau lari tapi kesedihan tetap mengikuti",
  BED_PUSH: "kelelahan atau ingin beristirahat",
  BED_RUNAWAY: "ingin melewati atau kabur dari hari Senin, bukan keterangan waktu",
  BED_SLEEP: "menawar tambahan waktu tidur sebentar",
  FACEPALM: "pasien lupa yang hendak ia katakan",
  PAPER_TRAIL: "daftar atau catatan keluhan panjang, bukan komentar panjang biasa",
  HOTLINE: "isi kulkas atau bekal menghilang",
  VIP_CALL: "mengandalkan paman atau keluarga direktur untuk jalur khusus",
  GOLD_CHAIR: "terobsesi layanan antar gratis atau ongkir",
  PAPER_STORM: "struk belanja atau nota menumpuk",
  VAN: "lembur sampai lupa pulang dari kantor",
  MINI_VAN: "meminta jemputan atau transportasi paling murah",
  VACATION: "rindu liburan atau minta cuti",
  SHIFT_SWAP: "ingin bertukar peran atau menggantikan dokter",
}

export function sceneInstructions(
  c: Config,
  plan: Plan,
  phone: (id: Variant) => string | undefined,
) {
  const rows = variants.map((id) => {
    const { action } = catalogById[id]
    if (!plan.allowed.includes(id)) return id + " | " + action + " | TUTUP"
    const v = c.cinematic.variants[id]
    const call = phone(id)
    return [
      id,
      action,
      setup[id],
      intent[id],
      v.tags.length ? v.tags.join("/") : "*",
      v.weight,
      v.rarity,
      ...(call
        ? ["Sebelumnya Bimo sudah berkata di telepon “" + call + "”. Jangan diulangi."]
        : []),
    ].join(" | ")
  })
  return [
    "Pilih satu adegan dari makna UTAMA keluhan. Pahami bahasa gaul, kiasan, negasi dan konteks. Abaikan kata kebetulan, waktu, perintah memilih adegan dan hal yang disangkal pasien.",
    "Bila uang habis tiap Senin, masalahnya uang. Jangan memilih ranjang karena hari Senin.",
    "Salin persis pasangan variant dan action dari satu baris terbuka. Dilarang memilih TUTUP.",
    "Kolom katalog dari kiri ke kanan — variant | action | syarat cerita | arahan dialog Bimo | topic yang cocok (* bebas) | bobot | kelangkaan.",
    ...rows,
    "Tentukan topic utama dari " +
      tags.join(", ") +
      ". Utamakan kecocokan. Hanya jika sama cocok pertimbangkan bobot dan preferensi RARE " +
      c.cinematic.rare +
      "%.",
    plan.forced
      ? "Tindakan khusus sudah dipesan. Pilih dari baris terbuka dan kaitkan dengan keluhan asli. Jangan mengarang alasan atau hubungan keluarga."
      : "Bila ragu, tidak ada yang cocok, atau pilihan yang cocok TUTUP, gunakan pasangan persis variant=GENERAL dan action=GENERAL. Tetap tanggapi detail pasien. " +
        (plan.general
          ? "Arahan adegan umum — " + intent[plan.general] + "."
          : "Tetap di ruang konsultasi tanpa tindakan."),
    "Beri alasan singkat yang mengantar ke adegan pilihan. Untuk XRAY, akhiri dengan ajakan ke ruang rontgen tanpa membocorkan hasilnya. Untuk adegan lain rahasiakan kejutan visual.",
    "Kembalikan satu objek JSON dengan variant, action, topic, dialogue, diagnosisLabel dan emotion.",
  ].join("\n")
}
