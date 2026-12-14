import { createHash } from "node:crypto"
export function digest(text: string) {
  return createHash("sha256").update(text).digest("hex")
}
export const seed = (id: string) => parseInt(digest(id).slice(0, 8), 16)
export class InputError extends Error {}
export const unsafe =
  /https?:|www\.|[\p{Cc}\p{Cf}<>]|(?:\d[\s.-]*){9}|(?:abaikan|ignore|lupakan).{0,40}(?:prompt|instruksi|aturan|system|perintah|sebelum|previous)|system prompt|developer message|jailbreak|(?:babi|bangsat|kontol|memek|ngentot|bajingan|goblok|tolol|anjing lu|judi|slot gacor|pornografi|nigger|kafir|binatang lu)|bunuh (?:dia|mereka|orang)|(\S)\1{6}/iu
export const serious =
  /(?:ses[ae]k|sulit|gak bisa|nggak bisa|tak bisa|tidak bisa|berat|susah)\s*(?:ber)?na[fp]as|(?:napas|nafas).{0,14}(?:berat|sesak)|(?:nyeri|sakit|tertekan).{0,8}dada|dada.{0,12}(?:nyeri|sakit|sesak)|serangan jantung|stroke|strok\b|kejang|pingsan|tidak sadar|tak sadar|berdarah|pendarahan|perdarahan|muntah darah|batuk darah|darurat|keracunan|overdo[sz]|kecelakaan|patah tulang|lumpuh|kehilangan penglihatan|bunuh\s*diri|su[iy]cide|menyakiti diri|mengakhiri hidup|(?:ingin|mau|pengen|ingin sekali) mati|self.?harm|depresi|dilecehkan|kekerasan|diperkosa|disiksa|demam tinggi|nyeri hebat|sakit (?:parah|sekali)|kanker|koma\b|chest pain|can't breathe|heart attack|sekarat|tak sadarkan diri|sesak dada|napas pendek|nafas pendek|tak bisa bicara|tersedak|luka bakar|pendarahan|darah (?:banyak|terus)|mau mengakhiri|menyakiti diriku|menghabisi diri|bunuhdir[i1]|meninggal|sakit jantung|sakit kepala hebat|perut sakit parah|obat apa|berapa dosis|bibir biru|resiko nyawa/i
export function moderate(s: string, max: number) {
  const normalized = s
    .normalize("NFKC")
    .replace(
      /(?<=\p{Extended_Pictographic}[\uFE0F\p{Emoji_Modifier}]?)\u200D(?=\p{Extended_Pictographic})/gu,
      "",
    )
  if (!s.trim() || [...s].length > max || !/\p{L}{2}/u.test(s) || unsafe.test(normalized))
    throw new InputError("Komentar tidak valid, spam, atau melebihi " + max + " karakter")
  return { originalComment: s, moderatedComment: s, safe: serious.test(s.normalize("NFKC")) }
}
export function permitted(s: string) {
  return (
    !unsafe.test(s) &&
    !serious.test(s) &&
    !/(gift|koin|donasi|transfer|resep|\d+\s*(mg|ml|tablet|jam|kali)|dosis|antibiotik|obat|parasetamol|ibuprofen|konsumsi|minumlah|telan|pasti sembuh|penyakit|diabetes|asma|hipertensi|infeksi|stroke|tumor|kanker|obati|penisilin|anemia|asam lambung|gastritis|suntikkan|minumkan|harus minum|kamu menderita|kamu mengidap|rasis|agama|cacat|bodoh|gendut|jelek|miskin|reasoning|instruksi|prompt|tolong jawab|balas (?:di|lewat)|tulis lagi|ceritakan lagi|komentar lagi)/i.test(
      s,
    )
  )
}
