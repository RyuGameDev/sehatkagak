import { z } from "zod"
import { Queue, pending, type Guest } from "../queue/queue.ts"
import { seed } from "../moderation/index.ts"
const input = z.object({
  eventId: z.string().min(1).max(160),
  giftId: z.string().max(80),
  coins: z.int().min(1).max(1e6),
  repeat: z.int().min(1).max(1000),
  streak: z.string().max(150).optional(),
  final: z.boolean(),
})
export type Gift = z.infer<typeof input>
export type Role = { username: string; avatarSeed: number; expires: number; profilePictureUrl?: string }
export function role(q: Queue, key: string) {
  const r = q.s.read<Role | null>(key, null)
  return r && r.expires > Date.now() ? r : null
}
export function gift(q: Queue, g: Guest, raw: Gift, live = false) {
  const e = input.parse(raw),
    s = q.s,
    c = s.cfg.gifts,
    now = Date.now()
  if (live && (!c.live || process.env.LIVE_GIFTS_REVIEWED !== "1")) return
  return s.tx(() => {
    const group = e.streak || e.eventId
    if (s.get("SELECT 1 FROM ledger WHERE eventId=?", e.eventId)) return
    const past = s.get(
      "SELECT coalesce(max(seen),0) n,coalesce(sum(applied),0) used FROM ledger WHERE streak=? AND userId=? AND giftId=?",
      group,
      g.userId,
      e.giftId,
    )
    const target = Math.max(past.n, e.repeat) * e.coins
    const diff = !e.final && c.streak === "FINAL" ? 0 : Math.max(0, target - past.used)
    const tiers = c.rules
      .filter((r) => r.enabled && target >= r.min && (r.max === null || target <= r.max))
      .sort((a, b) => b.min - a.min)
    const pick = tiers[0]
    const recent =
      pick?.cooldown &&
      s.get(
        "SELECT 1 FROM ledger WHERE userId=? AND event=? AND time>?",
        g.userId,
        pick.event,
        now - pick.cooldown * 1000,
      )
    const act = diff && pick && !recent ? pick.event : ""
    s.run(
      "INSERT INTO ledger VALUES(?,'gift',?,?,?,?,?,?,?,?)",
      e.eventId,
      g.userId,
      e.giftId,
      group,
      e.coins,
      e.repeat,
      diff,
      act,
      now,
    )
    if (!act) return
    const p = s.get("SELECT id,event,forced FROM patients WHERE userId=? AND " + pending, g.userId)
    const run = pick.stack ? tiers : [pick]
    for (const r of run) {
      if (p) {
        const distance = r.event === "BOOST" ? r.boost * diff : r.boost
        if (distance > 0) q.move(p.id, distance, true)
      }
      if (r.event === "DOCTOR" || r.event === "DIRECTOR") {
        const prev = role(q, r.event)
        const start = r.stack && prev?.username === g.username ? prev.expires : now
        s.write(r.event, {
          username: g.username,
          avatarSeed: seed(g.userId),
          expires: start + r.duration * 1000,
          profilePictureUrl: g.profilePictureUrl || "",
        })
      }
    }
    const combo =
      (p?.event === "VIP" && pick.animation === "DIRECTOR_CALL") ||
      (p?.forced === "DIRECTOR_CALL" && act === "VIP")
    const animation = combo ? "DIRECTOR_CALL" : pick.animation
    if (p && animation) {
      // Rebuild the doctor/audio pair together. Pure priority moves retain their cache.
      s.run(
        "UPDATE patients SET status='WAITING',bundle=NULL,reason='Sinkronisasi cerita gift' WHERE id=? AND safe=0 AND (forced IS NULL OR forced<>? OR ?)",
        p.id,
        animation,
        +combo,
      )
    }
    if (p)
      s.run(
        "UPDATE patients SET forced=coalesce(?,forced),event=? WHERE id=? AND safe=0",
        animation,
        combo ? "VIP" : act,
        p.id,
      )
    s.log("Gift", act + " +" + diff + (p ? " #" + p.id : " • tanpa antrean"))
    q.version++
    return {
      event: act,
      username: g.username,
      coins: diff,
      duration: pick.duration,
      animation: pick.animation,
    }
  })
}
