import { wav } from "../backend/src/tts/providers.ts"
import { chromium } from "playwright-core"
import { resolve, join } from "node:path"
import { readFileSync } from "node:fs"
import assert from "node:assert/strict"
const folder = resolve(process.env.RS_DATA || "data/integration"),
  port = process.env.PORT || "3238"
if (!folder.includes("integration")) throw Error("Requires a separate integration database")
const browser = await chromium.launch({
  executablePath: process.env.CHROME_BIN || "C:/Program Files/Google/Chrome/Application/chrome.exe",
  headless: true,
  args: ["--disable-gpu"],
})
try {
  const page = await browser.newPage({ viewport: { width: 1360, height: 990 } }),
    errors: string[] = []
  page.on("pageerror", (e) => errors.push(e.message))
  page.setDefaultTimeout(12000)
  const origin = "http://127.0.0.1:" + port
  const token = readFileSync(join(folder, "admin.token"), "utf8").trim()
  const post = async (data: object) => {
    const r = await page.request.post(origin + "/api/control", {
      headers: { Authorization: "Bearer " + token },
      data,
    })
    assert.ok(r.ok())
  }
  const get = (name: string) => page.getByRole("button", { name, exact: true })
  if (process.argv.includes("--ticket")) {
    const url = readFileSync(join(folder, "buka-dashboard.html"), "utf8").match(/url=([^"]+)/)![1]
    await page.goto(url)
  } else {
    await page.goto(origin)
    await page.locator('input[type="password"]').fill(token)
    await get("Buka dashboard").click()
  }
  await page.getByText("Ruang kendali").waitFor()
  await post({ op: "bulk", count: 10 })
  await page.locator(".stage img").waitFor()
  const seen = await page.locator(".stage img").evaluate(async (img) => {
    let frames = 0
    const count = () => frames++
    img.addEventListener("load", count)
    const start = performance.now()
    await new Promise((done) => setTimeout(done, 1700))
    img.removeEventListener("load", count)
    return { frames, fps: Math.round((frames * 10000) / (performance.now() - start)) / 10 }
  })
  console.log("Monitor", seen)
  assert.ok(seen.frames >= 5, "Expected consecutive live JPEGs on the authenticated preview")
  await page.screenshot({ path: join(folder, "dashboard.png") })
  await get("Jeda antrean").click()
  await get("Tambah pasien").click()
  const username = "uji" + Date.now().toString().slice(-6)
  await page.locator(".modal input").fill(username)
  await page.locator(".modal textarea").fill("Dok, saya alergi sama hari Senin.")
  await get("Masuk antrean").click()
  await page.locator("nav button").nth(1).click()
  await page.getByPlaceholder("Cari username").fill(username)
  await page.getByText("@" + username, { exact: true }).waitFor()
  await get("Teratas").click()
  await page.waitForTimeout(650)
  await page.locator("nav button").nth(2).click()
  await page.locator("option").filter({ hasText: username }).waitFor({ state: "attached" })
  const id = await page.locator("option").filter({ hasText: username }).getAttribute("value")
  await page.locator("select").first().selectOption(id!)
  await get("Uji 30 koin").click()
  await page.getByText("Gift simulasi diproses").waitFor()
  await page.locator("nav button").nth(3).click()
  await get("HARD").click()
  await get("Simpan").click()
  await page.getByText("Pengaturan disimpan").waitFor()
  await page.locator("nav button").nth(4).click()
  await get("Jalankan tes").click()
  const aiResult = page.locator(".test")
  await aiResult.getByText("Diagnosis di kartu", { exact: true }).waitFor()
  const preview = await aiResult.innerText()
  assert.match(preview, /Diagnosis di kartu · \S+/)
  if (preview.includes("Mock · ")) assert.match(preview, /Krisis uang stadium akhir/)
  await aiResult.screenshot({ path: join(folder, "diagnosis.png") })
  await page.locator("nav button").nth(5).click()
  await get("Jalankan tes").click()
  await page.locator("audio").waitFor()
  await page.waitForFunction(() => document.querySelector("audio")!.duration > 0)
  await get("Bandingkan takes 1–3").click()
  await page.waitForFunction(
    () =>
      document.querySelectorAll("audio").length === 4 &&
      Array.from(document.querySelectorAll("audio")).every((a) => a.duration > 0),
  )
  for (const i of [6, 7, 0]) {
    await page.locator("nav button").nth(i).click()
    await page.waitForTimeout(250)
  }
  await page.locator("nav button").nth(8).click()
  const first = page.locator(".cin-controls select").first()
  await first.selectOption("AMBULANCE")
  await page.locator(".cin-controls select").nth(1).selectOption("MINI_VAN")
  await page.locator(".cin-controls select").nth(2).selectOption("8")
  await get("Putar adegan").click()
  await get("Akhiri uji").waitFor()
  await page.waitForTimeout(1670)
  await page.screenshot({ path: join(folder, "cinema.png") })
  await get("Putar ulang").click()
  await page.getByLabel("Tampilkan anchor saat uji").check()
  await get("Uji duduk").click()
  await page.waitForTimeout(1470)
  await page.screenshot({ path: join(folder, "anchors.png") })
  await page.getByLabel("Tampilkan anchor saat uji").uncheck()
  await get("Uji kamera").click()
  await page.waitForTimeout(1880)
  await get("Lihat lokasi").click()
  await page.waitForTimeout(1280)
  await get("Akhiri uji").click()
  await get("Uji akting").click()
  for (const name of ["Uji gestur", "Uji ekspresi", "Uji NPC"]) {
    await get(name).click()
    await get("Akhiri uji").waitFor()
    await page.waitForTimeout(name === "Uji gestur" ? 470 : 1110)
    await page.screenshot({ path: join(folder, name.replace(" ", "-") + ".png") })
    await get("Akhiri uji").click()
    await get("Akhiri uji").waitFor({ state: "hidden" })
  }
  await get("Tampilan").click()
  await page.getByLabel("Warna ruang periksa").selectOption("WINE")
  await page.getByLabel("Kayu meja").selectOption("WALNUT")
  await page.getByRole("combobox", { name: "Cahaya" }).selectOption("SUNSET")
  await get("Dialog").click()
  await page.getByLabel("Tempo cerita").selectOption("ENTERTAINMENT")
  await page.getByLabel("Baris balon pasien").press("ArrowLeft")
  await get("Ruang tunggu").click()
  await page.getByLabel("Susunan antrean").selectOption("STRAIGHT")
  await page.getByLabel("Pembatas").selectOption("TEAL")
  assert.equal(await page.getByLabel("Suster pembawa berkas").count(), 0)
  await page.getByLabel("Napas dan kedipan antrean").uncheck()
  await get("Suara").click()
  const pcm = Buffer.alloc(24000 * 4)
  for (let i = 0; i < pcm.length / 2; i++)
    pcm.writeInt16LE(Math.round(Math.sin((2 * Math.PI * i * 330) / 24000) * 3400), 2 * i)
  const audio = { name: "loop.wav", mimeType: "audio/wav", buffer: wav(pcm, 24000) }
  assert.equal((await page.request.post(origin + "/api/music", { data: pcm })).status(), 401)
  await page.locator('input[type="file"]').setInputFiles(audio)
  await page.getByText(/Trek tersimpan/).waitFor()
  assert.equal(readFileSync(join(folder, "studio.wav")).length, audio.buffer.length)
  await page.getByLabel("Efek untuk diuji").selectOption("LIFT_DING")
  await get("Uji efek").click()
  await page.getByText("Pengaturan sinematik disimpan").waitFor()
  await page.getByLabel("Musik (%)", { exact: false }).first().press("ArrowRight")
  await get("Cerita").click()
  await page.getByLabel("Cegah pengulangan").uncheck()
  await get("Simpan").click()
  await page.getByText("Pengaturan sinematik disimpan").waitFor()
  await page.reload()
  await page.locator("nav button").nth(8).click()
  await get("Cerita").click()
  assert.equal(await page.getByLabel("Cegah pengulangan").isChecked(), false)
  await get("Ruang tunggu").click()
  assert.equal(await page.getByLabel("Napas dan kedipan antrean").isChecked(), false)
  assert.equal(await page.getByLabel("Susunan antrean").inputValue(), "STRAIGHT")
  await get("Dialog").click()
  assert.equal(await page.getByLabel("Tempo cerita").inputValue(), "ENTERTAINMENT")
  assert.equal(await page.getByLabel("Baris balon pasien").inputValue(), "3")
  await get("Suara").click()
  assert.equal(await page.getByLabel("Trek musik").inputValue(), "IMPORT")
  await get("Tampilan").click()
  assert.equal(await page.getByLabel("Warna ruang periksa").inputValue(), "WINE")
  await page.getByLabel("Transisi dari ruang periksa").selectOption("DOCTOR_FRONT_MEDIUM")
  await get("Uji kamera").click()
  await get("Akhiri uji").waitFor()
  await page.waitForTimeout(2100)
  await page.screenshot({ path: join(folder, "studio.png"), fullPage: true })
  await get("Akhiri uji").click()
  await get("Akhiri uji").waitFor({ state: "hidden" })
  for (const name of ["Karakter", "Varian", "Lokasi & aksi", "Kamera"]) await get(name).click()
  await page.setViewportSize({ width: 390, height: 860 })
  await page.screenshot({ path: join(folder, "cinema-mobile.png"), fullPage: true })
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth))
  await page.setViewportSize({ width: 1360, height: 990 })
  await page.locator("nav button").nth(0).click()
  await get("Lanjutkan").click()
  await page.setViewportSize({ width: 390, height: 860 })
  await page.waitForTimeout(1400)
  await page.screenshot({ path: join(folder, "mobile.png") })
  assert.ok(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth))
  assert.deepEqual(errors, [])
  console.log(
    "Browser PASS • 9 views, cinema, preview, persistence, queue, gift, HARD, AI, TTS, responsive",
  )
} finally {
  await browser.close()
}
