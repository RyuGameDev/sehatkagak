import { readFileSync, existsSync } from "node:fs"
if (existsSync(".env")) process.loadEnvFile()
const token =
  process.env.ADMIN_TOKEN || readFileSync((process.env.RS_DATA || "data") + "/admin.token", "utf8").trim()
const result = await fetch("http://127.0.0.1:" + (process.env.PORT || 3210) + "/api/control", {
  method: "POST",
  headers: { "Content-Type": "application/json", Authorization: "Bearer " + token },
  body: JSON.stringify({ op: "shutdown" }),
})
if (!result.ok) throw Error("Perintah berhenti ditolak")
console.log("Sesi diakhiri")
