import type { Variant } from "../../../shared/stories.ts"

// The second line of a director call is spoken to the patient, after hanging up.
export const lines: Record<Variant, [string, string]> = {
  HAPPY_WALK: ["gaji|gajian", "Saya juga belum gajian. Nih, coba senyum dulu, bareng saya."],
  VICTORY_POSE: ["juara|siang", "Lombanya jam berapa, kok kamu sempat ikut?"],
  SPRINT: ["alarm", "Wah, kalau cara saya ini biasanya langsung bangun, sih."],
  TABLET_NAP: [
    "tablet|kebesaran|rebahan|kasur",
    "Mau yang praktis, ya? Sus, bawa yang satu itu aja.",
  ],
  WALLET: [
    "lima ribu|5000|5 ribu|saldo|dompet|duit|uang|rekening",
    "Biar nggak nebak, kita cek dompetnya di ruang rontgen, ya.",
  ],
  GAME: [
    "jempol|mabar|kalah|rank|game|gim",
    "Jempolnya masih main sendiri? Kita lihat di rontgen, yuk.",
  ],
  HEART: [
    "mimpi|mantan|patah hati",
    "Coba ke ruang rontgen. Kita lihat siapa yang masih numpang di hati.",
  ],
  CHICKEN: [
    "lapar|ayam|keroncongan|perut.{0,12}(?:bunyi|suara)|kukuruyuk",
    "Dengar, bunyi lagi! Coba ke ruang rontgen, kita cari sumbernya.",
  ],
  CIRCUS: ["kucing", "Kalah sama kucing, ya? Sini, sekarang giliran kamu yang tampil."],
  DOOR_JAM: [
    "topi|helm.*sempit|dipuji|pujian|besar kepala|kepala (?:besar|gede|membesar)",
    "Coba ngaca di sebelah, ya. Sus, puji dia sekali aja.",
  ],
  DRIZZLE: ["galau", "Udah, sini duduk dulu. Nggak usah pura-pura kuat di depan saya."],
  CLOUD_SHELTER: ["mantan", "Pindah kota, ya? Coba keluar sebentar. Masih ada yang ngikutin, tuh."],
  BED_PUSH: ["ngantuk", "Suster, pelan-pelan aja. Kayaknya dari tadi saya ngomong sendiri."],
  BED_RUNAWAY: ["senin", "Saya juga. Suster, tolong antar yang ini. Pelan-pelan, ya."],
  BED_SLEEP: ["lima menit", "Lima menit, ya? Tadi kamu juga bilang gitu jam delapan."],
  FACEPALM: ["lupa", "Aduh, padahal tadi saya udah siap nyatet."],
  PAPER_TRAIL: [
    "jilid|daftar keluhan|catatan (?:sakit|keluhan)|keluhan.{0,18}(?:panjang|banyak|lembar|halaman)",
    "Ada catatannya? Coba kasih sini, saya baca dulu.",
  ],
  HOTLINE: ["bekal|kulkas", "Katanya ada nama kamu di kotaknya. Kok beliau tahu, ya?"],
  VIP_CALL: [
    "bisnis|direktur|om saya",
    "Aduh, maaf, Dik. Kursinya kurang empuk, ya? Suster, sebentar!",
  ],
  GOLD_CHAIR: ["ongkir", "Sampai depan aja? Sini, saya carikan yang paling nyaman."],
  PAPER_STORM: ["struk", "Sebentar, struknya jangan dibuka dulu. Meja saya kecil."],
  VAN: ["kantor|lembur", "Kamu terakhir pulang kapan, sih? Suster, tolong temani, ya."],
  MINI_VAN: ["hemat", "Yang paling murah ada, sih. Bawaannya cuma itu, kan?"],
  VACATION: ["bantal", "Bantal kamu udah dapat izin? Saya dari kemarin belum dibalas."],
  SHIFT_SWAP: ["ganti", "Kamu serius? Sebentar, saya ambil tas dulu."],
}
export const shortLines: Record<Variant, string> = {
  HAPPY_WALK: "Nah, gitu dong. Tadi mukanya tegang banget.",
  VICTORY_POSE: "Wah, boleh juga. Suster, lihat ini sebentar.",
  SPRINT: "Sebentar, kamu jangan ke mana-mana dulu, ya.",
  TABLET_NAP: "Sus, pesanan yang satu itu udah siap?",
  WALLET: "Coba bawa dompetnya ke rontgen, ya.",
  GAME: "Jempolnya kita rontgen dulu, ya.",
  HEART: "Hatinya kita rontgen dulu, ya.",
  CHICKEN: "Bunyinya dari mana? Yuk, rontgen.",
  CIRCUS: "Sebentar, giliran kamu yang tampil. Siap, ya.",
  DOOR_JAM: "Coba ngaca, ya. Sus, puji dia sekali.",
  DRIZZLE: "Pelan-pelan, ya. Saya temani sampai depan.",
  CLOUD_SHELTER: "Tunggu dulu, saya ambil sesuatu buat kamu.",
  BED_PUSH: "Suster, masih ada tempat kosong di sebelah?",
  BED_RUNAWAY: "Suster, tolong antar yang ini dulu, ya.",
  BED_SLEEP: "Mau istirahat dulu? Sini, saya carikan tempat.",
  FACEPALM: "Lah, terus saya mesti gimana sekarang?",
  PAPER_TRAIL: "Catatannya boleh saya baca?",
  HOTLINE: "Tadi Pak Direktur nitip salam buat kamu.",
  VIP_CALL: "Aduh, kenapa nggak bilang dari tadi? Sini, silakan.",
  GOLD_CHAIR: "Suster, tolong temani tamu kita, ya.",
  PAPER_STORM: "Sebentar, saya beresin dulu mejanya.",
  VAN: "Tunggu sebentar, ya. Nanti ada yang jemput.",
  MINI_VAN: "Ada satu lagi yang kosong. Mudah-mudahan cukup.",
  VACATION: "Suster, saya izin pulang lebih awal, ya.",
  SHIFT_SWAP: "Oke, boleh. Saya mau duduk di situ sebentar.",
}

// A playable intention for Bimo, without giving the model a punchline to repeat.
export const intent: Record<Variant, string> = {
  HAPPY_WALK: "coba buat pasien tersenyum sebelum melanjutkan hari",
  VICTORY_POSE: "beri dia kesempatan merayakan hal kecil",
  SPRINT: "uji sebentar seberapa cepat pasien bereaksi",
  TABLET_NAP: "minta suster membawakan satu pesanan tanpa membocorkan ukuran atau bentuknya",
  WALLET: "ajak pasien membawa dompetnya untuk dirontgen tanpa menyebut hasilnya",
  GAME: "ajak pasien ke rontgen untuk memeriksa jempol yang sibuk sendiri",
  HEART: "ajak pasien ke rontgen untuk melihat isi hatinya tanpa membocorkan hasil",
  CHICKEN: "ajak pasien ke rontgen untuk mencari sumber bunyi perut tanpa membocorkan hasil",
  CIRCUS: "beri pasien kesempatan jadi pusat perhatian di panggung",
  DOOR_JAM: "minta pasien bercermin di sebelah dan minta suster memujinya sekali",
  DRIZZLE: "temani dia menenangkan diri di luar",
  CLOUD_SHELTER: "ajak dia keluar untuk membuktikan apa yang masih mengikutinya",
  BED_PUSH: "minta bantuan mengantar pasien beristirahat",
  BED_RUNAWAY: "minta suster mengantar pasien dengan sangat hati-hati",
  BED_SLEEP: "izinkan dia beristirahat sejenak",
  FACEPALM: "coba tetap profesional walau sudah kehabisan akal",
  PAPER_TRAIL: "tanyakan apakah pasien membawa catatan keluhannya dan minta untuk dibaca",
  HOTLINE: "sampaikan pesan singkat setelah telepon",
  VIP_CALL: "berubah sangat sopan dan tawarkan tempat duduk yang lebih nyaman",
  GOLD_CHAIR: "tawarkan cara paling nyaman untuk sampai ke tujuan",
  PAPER_STORM: "upayakan berkasnya tetap rapi",
  VAN: "atur jemputan untuk perjalanan pulang",
  MINI_VAN: "carikan kendaraan paling hemat",
  VACATION: "coba minta izin istirahat juga",
  SHIFT_SWAP: "tawarkan peranmu sebentar kepada pasien",
}

const topic = Object.fromEntries(
  Object.entries(lines).map(([id, [pattern]]) => [id, new RegExp(pattern, "i")]),
) as Record<Variant, RegExp>
export function matchesComplaint(id: Variant, text: string) {
  return topic[id].test(text)
}
