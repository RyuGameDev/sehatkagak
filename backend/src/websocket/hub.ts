import { WebSocket, WebSocketServer } from "ws"
import type { Server } from "node:http"
import { timingSafeEqual, createHash } from "node:crypto"
import { z } from "zod"
import { phases } from "../../../shared/catalog.ts"
export function equal(a: string, b: string) {
  const hash = (s: string) => createHash("sha256").update(s).digest()
  return !!b && timingSafeEqual(hash(a), hash(b))
}
const report = z.discriminatedUnion("type", [
  z.object({
    type: z.literal("heartbeat"),
    fps: z.number().nonnegative(),
    frameMs: z.number(),
    dropped: z.number(),
    memory: z.number(),
    rate: z.number(),
    renderer: z.string().max(220),
    scene: z.string().max(40).optional(),
    shot: z.string().max(40).optional(),
    switchMs: z.number().optional(),
    transitions: z.number().optional(),
    beat: z.string().max(24).optional(),
    time: z.number().optional(),
    draws: z.number().optional(),
    nodes: z.number().optional(),
  }),
  z.object({
    type: z.literal("phase"),
    phase: z.enum(phases),
    episodeId: z.string().max(64),
    camera: z.string().max(30),
  }),
  z.object({
    type: z.literal("prepared"),
    visualId: z.string().max(128),
    episodeId: z.string().max(64),
  }),
  z.object({ type: z.literal("previewDone"), key: z.string().max(64) }),
  z.object({ type: z.literal("done"), episodeId: z.string().max(64) }),
])
export class Hub {
  game?: WebSocket
  admins = new Set<WebSocket>()
  monitors = new Set<WebSocket>()
  last = 0
  metrics: any = {}
  phase = "IDLE"
  camera = "Wide"
  server = new WebSocketServer({ noServer: true, maxPayload: 1400000, perMessageDeflate: false })
  onGame = () => {}
  onMessage = (data: z.infer<typeof report>) => {}
  onBinary = (data: Buffer) => {}
  onLost = () => {}
  constructor(server: Server, admin: string, gameKey: string, origin: string) {
    server.on("upgrade", (req, socket, head) => {
      if (
        req.url !== "/ws" ||
        req.headers.host !== new URL(origin).host ||
        (req.headers.origin && req.headers.origin !== origin) ||
        this.server.clients.size >= 24
      ) {
        socket.destroy()
        return
      }
      this.server.handleUpgrade(req, socket, head, (ws) => {
        let kind = ""
        const auth = setTimeout(() => ws.terminate(), 3500)
        ws.on("error", () => ws.terminate())
        ws.on("close", () => {
          clearTimeout(auth)
          this.admins.delete(ws)
          this.monitors.delete(ws)
          if (this.game === ws) {
            this.game = undefined
            this.phase = "IDLE"
            this.onLost()
          }
        })
        ws.on("message", (raw, binary) => {
          try {
            const data = raw as Buffer
            if (kind === "game" && binary) {
              this.onBinary(data)
              if (data[0] === 255 && data[1] === 216) {
                // Keep slow viewers off the recording path. Audio never leaves the encoder.
                for (const viewer of this.monitors)
                  if (viewer.readyState === WebSocket.OPEN && viewer.bufferedAmount < 192000)
                    viewer.send(data)
              }
              return
            }
            if (binary || data.length > 2048) throw Error()
            const m = JSON.parse(data.toString())
            if (!kind) {
              if (m.role === "game" && equal(String(m.token), gameKey) && !this.game) {
                kind = "game"
                this.game = ws
                this.last = Date.now()
                this.onGame()
              } else if (m.role === "admin" && equal(String(m.token), admin)) {
                kind = "admin"
                this.admins.add(ws)
                ws.send('{"type":"connected"}')
              } else throw Error()
              clearTimeout(auth)
              return
            }
            if (kind === "admin" && m.type === "monitor" && typeof m.enabled === "boolean") {
              if (m.enabled) this.monitors.add(ws)
              else this.monitors.delete(ws)
              return
            }
            if (kind !== "game") throw Error()
            const msg = report.parse(m)
            if (msg.type === "heartbeat") {
              this.metrics = msg
              this.last = Date.now()
            }
            if (msg.type === "phase") {
              this.phase = msg.phase
              this.camera = msg.camera
            }
            this.onMessage(msg)
          } catch {
            ws.close(1008)
          }
        })
      })
    })
  }
  send(msg: unknown) {
    if (this.game?.readyState === 1) this.game.send(JSON.stringify(msg))
  }
  publish(msg: unknown) {
    if (!this.admins.size) return
    const data = JSON.stringify(msg)
    for (const ws of this.admins)
      if (ws.readyState === 1 && ws.bufferedAmount < 512000) ws.send(data)
  }
  close() {
    for (const ws of this.server.clients) ws.terminate()
    this.server.close()
  }
}
