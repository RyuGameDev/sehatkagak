import { createServer } from "node:http"
import { existsSync, readFileSync, mkdirSync } from "node:fs"
import { spawn, type ChildProcess } from "node:child_process"
import { resolve, join } from "node:path"
import { once } from "node:events"
import { Studio, token, save } from "./api/studio.ts"
import { handler } from "./api/http.ts"

if (existsSync(".env")) process.loadEnvFile()
const dir = resolve(process.env.RS_DATA || "data"),
  port = Number(process.env.PORT || 3210),
  origin = "http://127.0.0.1:" + port
mkdirSync(dir, { recursive: true, mode: 0o700 })
const server = createServer({ requestTimeout: 12000, headersTimeout: 6500 })
server.listen(port, "127.0.0.1")
await once(server, "listening")
const path = join(dir, "admin.token")
if (!process.env.ADMIN_TOKEN && !existsSync(path)) save(dir, "admin.token", token())
const admin = process.env.ADMIN_TOKEN || readFileSync(path, "utf8").trim()
if (!/^[!-~]{24,256}$/.test(admin)) throw Error("Gunakan token admin acak 24–256 karakter")
const app = new Studio(dir, server, admin, origin)
server.on("request", handler(app, origin, admin))
save(
  dir,
  "buka-dashboard.html",
  '<meta charset="utf-8"><meta http-equiv="refresh" content="0; url=' +
    origin +
    "/#" +
    app.ticket +
    '"><title>RS. Sehat Kagak</title>',
)
console.log("Dashboard", origin, "• Masuk lewat", join(dir, "buka-dashboard.html"))
if (process.platform === "win32" && process.argv.includes("--dashboard")) {
  const browser = spawn(
    "powershell.exe",
    ["-NoProfile", "-NonInteractive", "-Command", "Start-Process -FilePath $env:RS_SHORTCUT"],
    {
      env: { ...process.env, RS_SHORTCUT: join(dir, "buka-dashboard.html") },
      stdio: "ignore",
      windowsHide: true,
    },
  )
  browser.on("error", () => console.error("Buka pintasan dashboard secara manual."))
}
const timers = [
  setInterval(() => app.tick(), 150),
  setInterval(() => app.meter(), 1000),
  setInterval(() => {
    void app.p.clean().catch(() => app.s.log("Error", "Cache tidak dapat dibersihkan"))
    const before = Date.now() - 7 * 86400000
    app.s.run("DELETE FROM ledger WHERE time<?", before)
    app.s.run(
      "UPDATE patients SET profilePictureUrl='',originalComment='',moderatedComment='',username='',displayName='',userId=NULL WHERE ended<? AND userId IS NOT NULL",
      before,
    )
  }, 60000),
]
let game: ChildProcess | undefined,
  failures = 0
function launch() {
  if (!app.boot) return
  const win = process.platform === "win32"
  const bin =
    process.env.GODOT_BIN ||
    resolve(win ? "tools/Godot_v4.8-stable_win64.exe" : "tools/Godot_v4.8-stable_linux.x86_64")
  const args = [
    "--path",
    "game",
    "--rendering-method",
    "gl_compatibility",
    "--rendering-driver",
    win ? "opengl3_angle" : "opengl3",
    "--log-file",
    join(dir, "game.log"),
  ]
  if (!win) args.push("--borderless", "--position", "0,0", "--resolution", "720x1280")
  if (process.env.RS_MUTE === "1") args.push("--audio-driver", "Dummy")
  const env = { ...process.env, RS_PORT: String(port), RS_GAME_TOKEN: app.gameKey, RS_DATA: dir }
  for (const k of ["OLLAMA_API_KEY", "LARAS_TOKEN", "ADMIN_TOKEN", "STREAM_KEY"])
    Reflect.deleteProperty(env, k)
  const start = Date.now()
  game = spawn(bin, args, { env, stdio: "ignore", windowsHide: false })
  game.on("error", () => console.error("Godot tidak dapat dijalankan. Periksa setup."))
  game.on("close", (code) => {
    if (!app.boot) return
    if (code === 0) {
      app.s.log("Game", "Jendela ditutup")
      return
    }
    if (Date.now() - start > 60000) failures = 0
    if (++failures <= 5) setTimeout(launch, Math.min(30000, 1000 * 2 ** failures)).unref()
  })
}
app.shutdown = () => {
  if (!app.boot) return
  app.boot = false
  timers.forEach(clearInterval)
  const recording = app.output.state !== "Off"
  app.input.disconnect()
  app.output.stop()
  app.p.stop()
  app.hub.send({ type: "stop" })
  server.close()
  setTimeout(
    () => {
      app.hub.close()
      if (game && game.exitCode === null) game.kill()
      app.s.close()
      process.exit(0)
    },
    recording ? 6500 : 2000,
  )
}
process.on("SIGINT", app.shutdown)
process.on("SIGTERM", app.shutdown)
if (process.argv.includes("--game")) launch()
