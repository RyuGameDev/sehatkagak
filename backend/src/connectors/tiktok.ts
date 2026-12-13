import type { EventEmitter } from "node:events"
import type { TikTokLiveConnection } from "tiktok-live-connector"
import type { Studio } from "../api/studio.ts"
import { gift } from "../events/gifts.ts"
import { digest, unsafe } from "../moderation/index.ts"

export function decode(data: any) {
  const u = data.user,
    username = String(u?.displayId || u?.uniqueId || ""),
    uid = u?.id || u?.userId
  const id = data.common?.msgId || data.msgId
  if (!uid || !id || id === "0" || !/^[\w.-]{1,32}$/.test(username) || unsafe.test(username))
    throw Error("invalid")
  const picture = u.avatarThumb?.urlList?.[0] || u.profilePictureUrl || ""
  const guest = {
    username,
    userId: "tt:" + digest(String(uid)),
    displayName: String(u.nickname || username),
    profilePictureUrl: typeof picture === "string" && picture.length <= 2048 ? picture : "",
  }
  return { guest, eventId: "tt:" + String(id).slice(0, 128) }
}
export function decodeGift(data: any) {
  const { guest, eventId } = decode(data)
  const g = data.gift || data.extendedGiftInfo || {},
    giftId = String(data.giftId || g.id || "")
  const streakable = Number(g.type ?? data.giftType) === 1
  const group = String(data.groupId || data.orderId || "")
  const coins = Number(g.diamondCount ?? data.diamondCount ?? data.extendedGiftInfo?.diamond_count)
  const repeat = Number(data.repeatCount ?? 1)
  if (
    !giftId ||
    !Number.isSafeInteger(coins) ||
    coins < 1 ||
    !Number.isSafeInteger(repeat) ||
    repeat < 1 ||
    repeat > 1000
  )
    throw Error("invalid gift")
  if (streakable && (!group || group === "0") && !Number(data.repeatEnd)) throw Error("incomplete")
  return {
    guest,
    event: {
      eventId,
      giftId,
      coins,
      repeat,
      streak: streakable && group && group !== "0" ? "tt:" + group : eventId,
      final: !streakable || !!Number(data.repeatEnd),
    },
  }
}
export class TikTokAdapter {
  app: Studio
  status = "Offline"
  handle?: TikTokLiveConnection
  name = ""
  run = 0
  failures = 0
  started = 0
  retry?: NodeJS.Timeout
  bucket = 0
  last = 0
  constructor(app: Studio) {
    this.app = app
  }
  connect(name: string) {
    this.disconnect()
    this.name = name
    this.failures = 0
    void this.open(++this.run)
  }
  async open(run: number) {
    if (run !== this.run || !this.name) return
    this.status = "Menghubungkan"
    this.started = Date.now()
    try {
      const { TikTokLiveConnection, WebcastEvent, ControlEvent } = await import("tiktok-live-connector")
      if (run !== this.run) return
      const client = (this.handle = new TikTokLiveConnection(this.name, {
        enableExtendedGiftInfo: true,
        processInitialData: false,
      }))
      const emitter = client as unknown as EventEmitter
      const safe = (data: unknown, kind: string, fn: () => void) => {
        if (run !== this.run || !data) return
        if (Date.now() - this.last > 1000) {
          this.bucket = 0
          this.last = Date.now()
        }
        if (++this.bucket > 120) return
        try {
          fn()
        } catch {
          this.app.s.log("TikTok", kind + " dilewati")
        }
      }
      emitter.on(WebcastEvent.CHAT, (data) =>
        safe(data, "Chat", () => {
          const { guest, eventId } = decode(data)
          if (typeof data.content === "string") this.app.q.add(guest, data.content, eventId)
        }),
      )
      emitter.on(WebcastEvent.GIFT, (data) =>
        safe(data, "Gift", () => {
          const { guest, event } = decodeGift(data)
          const fx = gift(this.app.q, guest, event, true)
          if (fx) this.app.hub.send({ type: "gift", ...fx })
        }),
      )
      emitter.on(ControlEvent.ERROR, () => {
        if (run === this.run) this.app.s.log("TikTok", "Kesalahan koneksi")
      })
      emitter.on(ControlEvent.DISCONNECTED, () => this.again(run))
      await client.connect()
      if (run !== this.run) {
        void client.disconnect().catch(() => {})
        return
      }
      this.status = "Online"
      this.failures = 0
      this.app.s.log("TikTok", "Pembaca terhubung")
    } catch {
      this.again(run)
    }
  }
  again(run: number) {
    if (run !== this.run || !this.name) return
    const next = ++this.run
    this.status = "Mencoba ulang"
    const client = this.handle
    this.handle = undefined
    void client?.disconnect().catch(() => {})
    const delay = Math.min(90, 2 ** Math.min(7, ++this.failures))
    this.app.s.log("TikTok", "Koneksi terputus, coba lagi " + delay + " dtk")
    this.retry = setTimeout(() => void this.open(next), delay * 1000)
  }
  health() {
    if (
      (this.status === "Online" && !this.handle?.isConnected) ||
      (this.status === "Menghubungkan" && Date.now() - this.started > 45000)
    )
      this.again(this.run)
  }
  disconnect() {
    this.name = ""
    this.run++
    clearTimeout(this.retry)
    this.status = "Offline"
    void this.handle?.disconnect().catch(() => {})
    this.handle = undefined
  }
}
