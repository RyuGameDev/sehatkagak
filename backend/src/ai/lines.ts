import { catalogById, type Variant } from "../../../shared/stories.ts"

// Prefer the concrete setup to incidental words like "lupa" in "lupa jalan pulang".
// Only use the visible part of the patient's comment.
const topics: Record<Variant, RegExp> = {
  PAPER_TRAIL:
    /daftar keluhan|catatan (?:sakit|keluhan)|keluhan.{0,25}(?:panjang|banyak|lembar|halaman|jilid)/iu,
  DOOR_JAM:
    /(?:topi|helm).{0,18}(?:sempit|sesak|kecil|muat)|dipuji|pujian|besar kepala|kepala (?:besar|gede|membesar)/iu,
  VIP_CALL: /\b(?:om|paman) (?:saya|aku)|\b(?:omku|pamanku|keponakan direktur)\b/iu,
  HOTLINE:
    /(?:kulkas|bekal).{0,32}(?:angin|raib|lenyap|kosong|habis|hilang)|(?:hilang|kosong|habis).{0,16}(?:kulkas|bekal)/iu,
  MINI_VAN:
    /(?:jemput|antar|ongkos|kendaraan|ambulans?).{0,24}(?:irit|murah|hemat|ekonomis)|(?:murah|hemat).{0,18}(?:jemput|ongkos)/iu,
  VAN: /lembur|(?:pulang|rumah).{0,28}kantor|kantor.{0,24}(?:pulang|rumah)/iu,
  SHIFT_SWAP:
    /(?:gantian|tukar|ganti|jadi|mau).{0,22}(?:periksa|dokter|shift)|(?:periksa|dokter).{0,16}gantian/iu,
  PAPER_STORM: /struk|nota belanja|bon belanja/iu,
  GOLD_CHAIR: /ongkir|gratis (?:di)?antar/iu,
  CLOUD_SHELTER: /pindah.{0,48}(?:mantan|patah hati)|(?:mantan|patah hati).{0,48}pindah/iu,
  DRIZZLE: /galau|(?:patah hati|mantan).{0,30}(?:basah|hujan)/iu,
  HEART:
    /\b(?:mantan|gebetan|cinta|putus cinta|jomblo|cemburu)\b|(?:patah|sakit|patahkan) hati|(?:hati|hatiku) (?:patah|retak|hancur)/iu,
  CIRCUS:
    /kucing.{0,36}(?:populer|viral|terkenal|tenar|seleb|followers|pamor)|(?:viral|terkenal|tenar|pamor).{0,28}kucing/iu,
  CHICKEN:
    /(?:perut|lapar).{0,28}(?:bunyi|suara|ayam|kokok)|(?:bunyi|suara).{0,16}perut|keroncongan|kukuruyuk|berkokok/iu,
  GAME: /\b(?:mabar|game|gim|gaming|ranked|push rank|mobile legends|main ml|main ff)\b|jempol.{0,22}(?:gerak|main|pencet)/iu,
  WALLET:
    /\b(?:saldo|dompet|duit|uang|rekening|cicilan|utang|hutang|bokek|tabungan|atm|paylater)\w*|tanggal tua|lima ribu|5[. ]?000|5 ribu/iu,
  HAPPY_WALK: /\bgaji(?:an|ku|nya)?\b/iu,
  VICTORY_POSE: /\b(?:juara|menang lomba|piala)\b/iu,
  VACATION: /\b(?:cuti|libur|liburan)\b/iu,
  BED_RUNAWAY: /\bsenin\b/iu,
  BED_SLEEP: /(?:tidur|rebahan|merem|ngantuk).{0,20}(?:lima|5) menit|(?:lima|5) menit lagi/iu,
  TABLET_NAP: /rebahan|mager|malas gerak|kasur|tablet/iu,
  SPRINT: /alarm|susah bangun|kesiangan|absen pagi/iu,
  BED_PUSH: /ngantuk|mengantuk|kecapekan|capek|pegal/iu,
  FACEPALM:
    /lupa.{0,20}(?:keluh|bilang|cerita|ngomong|apa)|(?:sering|suka|gampang) lupa|lupa[,!.?…]*$/iu,
}
export function matchesComplaint(id: Variant, text: string) {
  return topics[id].test(text)
}
const priority = Object.keys(topics) as Variant[]
export function topicFor(text: string, selected?: Variant) {
  if (selected && matchesComplaint(selected, text)) return selected
  return priority.find((id) => matchesComplaint(id, text))
}

// These introductions also work for manual actions and gifts without their usual setup.
export const shortLines: Record<Variant, string> = {
  HAPPY_WALK: "Nih, vitamin dulu. Coba senyum sedikit.",
  VICTORY_POSE: "Ini hadiahnya. Coba pose juara dulu!",
  SPRINT: "Sus, absen dulu. Coba lihat refleksnya.",
  TABLET_NAP: "Sus, bawakan satu. Biar dia coba sambil rebahan.",
  WALLET: "Coba bawa dompetnya ke rontgen, ya.",
  GAME: "Jempolnya kita rontgen dulu, ya.",
  HEART: "Hatinya kita rontgen dulu, ya.",
  CHICKEN: "Bunyinya dari mana? Yuk, rontgen.",
  CIRCUS: "Sekarang giliran kamu tampil. Coba ke balik tirai.",
  DOOR_JAM: "Coba ngaca, ya. Sus, puji dia sekali.",
  DRIZZLE: "Coba keluar sebentar. Di luar cerah, lho.",
  CLOUD_SHELTER: "Coba keluar. Ada yang masih ngikut, tuh.",
  BED_PUSH: "Sus, antar ke kamar. Biar dia istirahat.",
  BED_RUNAWAY: "Sus, antar dia sambil rebahan. Pelan, ya.",
  BED_SLEEP: "Saya kasih waktu lima menit buat tidur, ya.",
  FACEPALM: "Duh, saya sampai lupa mau bilang apa.",
  PAPER_TRAIL: "Catatan keluhannya boleh saya baca?",
  HOTLINE: "Kata Pak Direktur, saya juga perlu diperiksa.",
  VIP_CALL: "Kata Pak Direktur, kamu tamu spesial. Sus, silakan.",
  GOLD_CHAIR: "Sus, antar tamu kita. Kasih layanan spesial, ya.",
  PAPER_STORM: "Sus, antar tamu kita. Titip berkasnya, ya.",
  VAN: "Sus, jemputannya sudah siap? Tolong antar, ya.",
  MINI_VAN: "Ada jemputan murah. Mudah-mudahan muat, ya.",
  VACATION: "Duh, kayaknya saya juga perlu cuti.",
  SHIFT_SWAP: "Coba gantiin saya sebentar. Duduk di sini.",
}

// A shared lead-in keeps a different outcome or a priority gift connected to the complaint.
// Never echo an arbitrary part of a live comment into the doctor's voice.
const lead: Record<Variant, string> = {
  HAPPY_WALK: "Gajian masih lama, ya?",
  VICTORY_POSE: "Wah, ada juara!",
  SPRINT: "Susahlah kalau alarmnya aja kalah.",
  TABLET_NAP: "Maunya sambil rebahan, ya?",
  WALLET: "Dompetnya ikut lemas, ya?",
  GAME: "Jempolnya ikut lembur, ya?",
  HEART: "Susah juga urusan hati, ya?",
  CHICKEN: "Saya dengar perutnya, tuh.",
  CIRCUS: "Sabar, sainganmu punya sembilan nyawa.",
  DOOR_JAM: "Waduh, kepalanya mulai membesar?",
  DRIZZLE: "Galau lagi, ya?",
  CLOUD_SHELTER: "Pindahnya jauh, lupanya susah, ya?",
  BED_PUSH: "Capek, ya?",
  BED_RUNAWAY: "Senin memang berat.",
  BED_SLEEP: "Lima menit, katanya.",
  FACEPALM: "Waduh, lupa, ya?",
  PAPER_TRAIL: "Banyak juga catatannya.",
  HOTLINE: "Kok bisa kosong, ya?",
  VIP_CALL: "Oh, kenal orang dalam?",
  GOLD_CHAIR: "Maunya bebas ongkir, ya?",
  PAPER_STORM: "Struknya disimpan dulu, ya.",
  VAN: "Sampai lupa jam pulang, ya?",
  MINI_VAN: "Cari yang hemat, ya?",
  VACATION: "Butuh libur, ya?",
  SHIFT_SWAP: "Mau gantiin saya?",
}

export function responseFor(id: Variant, text: string) {
  const topic = topicFor(text, id)
  if (!topic) return shortLines[id]
  if (topic !== id) return lead[topic] + " " + shortLines[id]
  // A live complaint can have the right theme without every detail of the example.
  if (id === "VICTORY_POSE" && !/siang/i.test(text)) return shortLines[id]
  if (id === "VACATION" && !/bantal/i.test(text))
    return "Kamu juga mau libur? Sebentar, saya duluan yang ngajuin."
  if (id === "BED_PUSH" && !/olahraga/i.test(text))
    return "Capek, ya? Sus, antar ke kamar. Pelan-pelan aja."
  if (id === "BED_RUNAWAY" && !/kabur/i.test(text))
    return "Mau lewatin Senin sambil rebahan? Sus, antar pelan-pelan, ya."
  if (id === "HEART" && !/mimpi/i.test(text))
    return "Coba ke ruang rontgen. Kita lihat siapa yang masih numpang di hati."
  if (id === "DRIZZLE" && !/rambut/i.test(text))
    return "Lagi galau? Coba cari udara segar di luar. Cerah, kok."
  if (id === "SPRINT" && !/alarm/i.test(text)) return shortLines[id]
  if (id === "TABLET_NAP" && !/olahraga/i.test(text)) return shortLines[id]
  if (id === "HOTLINE" && !/kulkas/i.test(text))
    return "Pak Direktur minta maaf. Katanya dikira bekal rapat."
  if (id === "VAN" && !/kantor/i.test(text))
    return "Lembur terus, ya? Sus, pastikan dia naik jemputan yang benar."
  return catalogById[id].cue
}

export const intent: Record<Variant, string> = {
  HAPPY_WALK: "tawarkan vitamin sambil mencoba mengembalikan senyum pasien",
  VICTORY_POSE:
    "buat seolah botol yang akan diberikan adalah hadiah untuk pemenang yang akan difoto",
  SPRINT: "panggil suster untuk absen pagi, buat pasien siaga tanpa menyebut bentuk alat",
  TABLET_NAP:
    "minta suster membawa satu pesanan yang bisa dicoba sambil rebahan, rahasiakan bentuk dan ukurannya",
  WALLET: "ajak pasien membawa dompetnya untuk dirontgen tanpa menyebut hasilnya",
  GAME: "ajak pasien ke rontgen untuk memeriksa jempol yang sibuk sendiri",
  HEART: "ajak pasien ke rontgen untuk melihat isi hatinya tanpa membocorkan hasil",
  CHICKEN: "ajak pasien ke rontgen untuk mencari sumber bunyi perut tanpa membocorkan hasil",
  CIRCUS: "ajak pasien tampil di balik tirai, rahasiakan kostumnya",
  DOOR_JAM: "minta pasien bercermin di sebelah dan minta suster memujinya sekali",
  DRIZZLE: "ajak pasien menghirup udara di luar yang terlihat cerah",
  CLOUD_SHELTER: "ajak dia keluar untuk membuktikan apa yang masih mengikutinya",
  BED_PUSH: "minta bantuan mengantar pasien beristirahat",
  BED_RUNAWAY: "minta suster mengantar pasien sambil rebahan, pesankan pelan-pelan",
  BED_SLEEP: "beri waktu tidur lima menit dan tawar-menawar soal alarm",
  FACEPALM: "ikut kehilangan kata-kata sampai ingin menepuk jidat",
  PAPER_TRAIL: "tanyakan apakah pasien membawa catatan keluhannya dan minta untuk dibaca",
  HOTLINE:
    "setelah menutup telepon, sampaikan satu pengakuan lucu dari direktur yang menjelaskan keluhan",
  VIP_CALL: "setelah menutup telepon, panggil suster untuk mengantar tamu istimewa direktur",
  GOLD_CHAIR: "atur layanan antar gratis dengan bantuan suster tanpa menyebut akhir adegan",
  PAPER_STORM: "panggil suster untuk layanan antar VIP dan titip lembaran belanja pasien",
  VAN: "atur jemputan rujukan dengan suster, jangan menjanjikan pulang ke rumah",
  MINI_VAN: "carikan kendaraan paling hemat",
  VACATION: "ikut ingin mengajukan cuti saat mendengar keluhan",
  SHIFT_SWAP: "ajak pasien bergantian duduk di kursimu sebentar",
}

// Only veto an explicit detour into another storyline. Metaphors and novel
// wordplay with no recognized topic are still up to the language model.
const subjects = [
  /saldo|dompet|rekening|tabungan|\batm\b|celengan|ongkir|belanja|struk|cicilan|duit|\buang\b|gaji|ongkos|tanggal tua|bokek|bayar|hemat|tagihan/i,
  /mantan|patah hati|pindah hati|hati|galau|gebetan|putus cinta|jomblo|cemburu|hujan/i,
  /\bgame|\bgim\b|jempol|mabar|mobile legends|push rank/i,
  /perut|kukuruyuk|berkokok|ayam|keroncongan/i,
  /kucing|meong|pamor/i,
  /kulkas|bekal|lemari es/i,
  /kantor|lembur|senin|bantal|cuti|libur|pulang kerja|tukar shift/i,
  /alarm|absen|kesiangan|tidur|rebah|ngantuk|lima menit|kasur|mager|olahraga|peregangan/i,
  /pujian|dipuji|topi|helm|besar kepala/i,
  /keponakan|paman|\bom\b|orang dalam|jalur keluarga/i,
  /catatan keluhan|daftar keluhan|keluhan berseri/i,
]
export function changesSubject(text: string, response: string, variant?: Variant) {
  const inferred = subjects.filter((re) => re.test(response))
  if (!inferred.length || inferred.some((re) => re.test(text))) return false
  if (
    variant &&
    inferred.some((re) =>
      re.test(matchesComplaint(variant, text) ? catalogById[variant].cue : shortLines[variant]),
    )
  )
    return false
  return subjects.some((re) => re.test(text))
}
