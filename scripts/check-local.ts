import { readFileSync } from "node:fs"
import { join } from "node:path"
const root = process.env.RS_DATA || "data"
const token = process.env.ADMIN_TOKEN || readFileSync(join(root, "admin.token"), "utf8").trim()
const body = process.argv[2]
const res = await fetch(
  "http://127.0.0.1:" + (process.env.PORT || 3210) + "/api/" + (body ? "control" : "status"),
  {
    method: body ? "POST" : "GET",
    headers: { Authorization: "Bearer " + token, "Content-Type": "application/json" },
    body,
  },
)
console.log(await res.json())
