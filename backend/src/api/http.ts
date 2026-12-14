import type { IncomingMessage, ServerResponse } from "node:http"
import { readFile } from "node:fs/promises"
import { join, extname } from "node:path"
import { ZodError } from "zod"
import { wav } from "../tts/providers.ts"
import { save, Studio } from "./studio.ts"
import { equal } from "../websocket/hub.ts"
import { InputError } from "../moderation/index.ts"
import { control } from "./control.ts"
export function handler(app: Studio, origin: string, admin: string) {
  let windowStart = 0,
    n = 0,
    tries = 0
  return async (req: IncomingMessage, res: ServerResponse) => {
    const send = (data: unknown, status = 200, mime = "application/json") => {
      res.writeHead(status, {
        "Content-Type": mime,
        "X-Content-Type-Options": "nosniff",
        "Cache-Control": "no-store",
        "Referrer-Policy": "no-referrer",
        "Content-Security-Policy":
          "default-src 'self'; connect-src 'self' " +
          origin.replace("http", "ws") +
          "; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self' blob:; frame-ancestors 'none'; base-uri 'none'",
      })
      res.end(Buffer.isBuffer(data) || typeof data === "string" ? data : JSON.stringify(data))
    }
    try {
      const url = new URL(req.url || "/", origin),
        path = url.pathname
      if (
        req.headers.host !== new URL(origin).host ||
        (req.headers.origin && req.headers.origin !== origin)
      )
        return send({}, 403)
      if (Date.now() - windowStart > 10000) {
        windowStart = Date.now()
        n = tries = 0
      }
      if (++n > 650) return send({ error: "Batas laju" }, 429)
      if (path === "/health") return send({ ok: true, renderer: !!app.hub.game })
      if (
        req.method === "GET" &&
        (path === "/" || /^\/assets\/[\w.-]+\.(css|js|woff2)$/.test(path))
      ) {
        const data = await readFile(join("dashboard", "dist", path === "/" ? "index.html" : path))
        return send(
          data,
          200,
          (
            { ".css": "text/css", ".js": "text/javascript", ".woff2": "font/woff2" } as Record<
              string,
              string
            >
          )[extname(path)] || "text/html; charset=utf-8",
        )
      }
      const key = (req.headers.authorization || "").replace(/^Bearer /, "")
      if (
        path === "/api/ticket" &&
        req.method === "POST" &&
        equal(key, app.ticket) &&
        Date.now() - app.started <= 600000
      ) {
        app.ticket = ""
        return send({ token: admin })
      }
      if (!equal(key, admin)) return send({ error: "Token tidak valid" }, ++tries > 12 ? 429 : 401)
      const { s, q } = app
      // Only accept raw signed mono PCM from the local authenticated control panel.
      if (req.method === "POST" && path === "/api/music") {
        if (req.headers["content-type"] !== "application/octet-stream") return send({}, 415)
        const size = Number(req.headers["content-length"])
        if (!Number.isSafeInteger(size) || size < 48000 || size > 120 * 48000 || size % 2)
          return send({}, 413)
        const chunks: Buffer[] = []
        let n = 0
        for await (const chunk of req) {
          n += chunk.length
          if (n > size) return send({}, 413)
          chunks.push(chunk)
        }
        if (n !== size) return send({}, 400)
        const raw = Buffer.concat(chunks)
        for (let i = 0; i < 240; i++) {
          const fade = 0.5 - 0.5 * Math.cos((Math.PI * i) / 240)
          for (const offset of [i * 2, n - 2 - i * 2])
            raw.writeInt16LE(Math.round(raw.readInt16LE(offset) * fade), offset)
        }
        save(s.folder, "studio.wav", wav(raw, 24000))
        app.hub.send({ type: "music_changed" })
        return send({ seconds: size / 48000 })
      }
      if (req.method === "GET") {
        if (path === "/api/status") return send(app.status())
        if (path === "/api/config") return send(app.settings())
        if (path === "/api/frame")
          return app.frame ? send(app.frame, 200, "image/jpeg") : send({}, 404)
        if (path === "/api/queue") {
          const search = (url.searchParams.get("q") || "").toLowerCase().slice(0, 32)
          const page = Math.max(0, Number(url.searchParams.get("page")) || 0)
          const rows = q
            .list()
            .map((r, i) => ({ ...r, queuePosition: i + 1 }))
            .filter((r) => r.username.toLowerCase().includes(search))
          return send({ items: rows.slice(page * 50, page * 50 + 50), total: rows.length })
        }
        if (path === "/api/logs")
          return send(s.all("SELECT * FROM logs ORDER BY id DESC LIMIT 3000"))
        if (path === "/api/gifts")
          return send(
            s.all(
              "SELECT event,coins,seen,applied,time,giftId FROM ledger WHERE kind='gift' ORDER BY rowid DESC LIMIT 150",
            ),
          )
        if (/^\/api\/audio\/[0-9a-f]{64}$/.test(path))
          return send(
            await readFile(join(app.p.audio.dir, path.slice(11) + ".wav")),
            200,
            "audio/wav",
          )
      }
      if (path === "/api/control" && req.method === "POST") {
        if (!req.headers["content-type"]?.startsWith("application/json")) return send({}, 415)
        const chunks: Buffer[] = []
        let len = 0
        for await (const chunk of req) {
          len += chunk.length
          if (len > 64000) return send({}, 413)
          chunks.push(chunk)
        }
        const body = JSON.parse(Buffer.concat(chunks).toString())
        if (!body || typeof body !== "object") return send({}, 400)
        return send(await control(app, body))
      }
      send({}, 404)
    } catch (e) {
      if (e instanceof ZodError)
        return send(
          {
            error:
              "Periksa " + e.issues[0].path.join(".") + " • " + e.issues[0].message.slice(0, 140),
          },
          400,
        )
      if (e instanceof InputError) return send({ error: e.message }, 400)
      if (e instanceof SyntaxError) return send({ error: "JSON tidak valid" }, 400)
      app.s.log("Error", "Permintaan gagal")
      send({ error: "Permintaan gagal" }, 500)
    }
  }
}
