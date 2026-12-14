import { variants, catalogById } from "../../../shared/stories.ts"
import type { History } from "../episodes/stories.ts"
import { randomUUID, randomInt } from "node:crypto"
import { samples, type Action, type Outcome } from "../../../shared/catalog.ts"
import { sample } from "../../../config/settings.ts"
import { Store } from "../database/db.ts"
import { comment as present } from "../episodes/dialogue.ts"
import { seed, InputError, unsafe } from "../moderation/index.ts"

export const pending = "status IN ('WAITING','PREPARING','READY')"
export interface Patient {
  id: number
  userId: string
  username: string
  displayName: string
  avatarSeed: number
  profilePictureUrl: string
  originalComment: string
  moderatedComment: string
  queuePosition: number
  priority: number
  joinedAt: number
  status: string
  episodeId: string
  safe: number
  outcome: Outcome
  forced: Action | null
  event: string | null
  bundle: string
  started: number
  reason: string
}
export interface Guest {
  userId: string
  username: string
  displayName?: string
  profilePictureUrl?: string
}
const demoNames = [
  "nadia",
  "budi",
  "icha",
  "dimas",
  "rara",
  "dewi",
  "agus",
  "rio",
  "nadine",
  "dino",
  "fajar",
  "luna",
  "rizky",
  "salsa",
]
export class Queue {
  s: Store
  version = 0
  constructor(store: Store) {
    this.s = store
  }
  insert(g: Guest, comment: string, action: Action | null = null) {
    const { s } = this
    if (!/^[\w.-]{1,32}$/.test(g.username) || unsafe.test(g.username) || g.userId.length > 96)
      throw new InputError("Username tidak valid")
    const { safe, displayedComment } = present(comment, s.cfg)
    const now = Date.now()
    if (
      s.get(
        "SELECT id FROM patients WHERE userId=? AND (" +
          pending +
          " OR status='PLAYING' OR (status='COMPLETED' AND ended>?))",
        g.userId,
        now - s.cfg.game.cooldown * 1000,
      )
    )
      throw new InputError("Pengguna sudah antre atau dalam cooldown")
    const name =
      g.displayName && !unsafe.test(g.displayName) ? g.displayName.slice(0, 45) : g.username
    const id = Number(
      s.run(
        `INSERT INTO patients (userId,username,displayName,profilePictureUrl,originalComment,moderatedComment,avatarSeed,joinedAt,status,episodeId,safe,forced,queuePosition)
 VALUES(?,?,?,?,?,?,?,?,'WAITING',?,?,?,(SELECT coalesce(max(queuePosition),0)+1 FROM patients WHERE ${pending}))`,
        g.userId,
        g.username,
        name,
        g.profilePictureUrl || "",
        comment,
        displayedComment,
        seed(g.userId),
        now,
        randomUUID(),
        +safe,
        safe ? null : action,
      ).lastInsertRowid,
    )
    this.version++
    return id
  }
  add(g: Guest, comment: string, eventId?: string, action: Action | null = null) {
    return this.s.tx(() => {
      if (
        eventId &&
        !this.s.run(
          "INSERT OR IGNORE INTO ledger(eventId,kind,userId,time) VALUES(?,'chat',?,?)",
          eventId,
          g.userId,
          Date.now(),
        ).changes
      )
        return null
      const id = this.insert(g, comment, action)
      this.s.log("Chat", "Masuk #" + id)
      return id
    })
  }
  bulk(n: number, fixture = false) {
    return this.s.tx(() => {
      const prefix = randomUUID().slice(0, 6)
      const options = samples.filter((c) => c.length <= this.s.cfg.game.maxComment)
      for (let i = 0; i < n; i++) {
        const j = fixture ? i : randomInt(demoNames.length)
        const user = demoNames[j % demoNames.length] + "_" + (fixture ? "demo" : prefix + "q" + i)
        this.insert(
          { userId: "sim:" + user, username: user },
          options.length
            ? options[fixture ? i % options.length : randomInt(options.length)]
            : "Dok, lelah.",
        )
      }
      this.s.log("Chat", n + " pasien simulasi")
      return n
    })
  }
  get active(): Patient | undefined {
    return this.s.get("SELECT * FROM patients WHERE status='PLAYING'")
  }
  row(id: number): Patient | undefined {
    return this.s.get("SELECT * FROM patients WHERE id=?", id)
  }
  // Keep priority rankings stable. Interleave the oldest unboosted entry after each quota.
  list(limit = 1000000): Patient[] {
    const { s } = this,
      max = s.cfg.gifts.maxPriority
    let streak = s.read("streak", 0)
    const order: Patient[] = s.all(
      "SELECT id,username,userId,avatarSeed,originalComment,queuePosition,priority,status,reason,event,joinedAt,safe FROM patients WHERE " +
        pending +
        " ORDER BY queuePosition,id LIMIT ?",
      limit,
    )
    if (!order.length) return []
    const prio = order.filter((p) => p.priority)
    if (!prio.length) return order
    const free = order.filter((p) => !p.priority)
    if (limit < 1000000 && free.length < Math.ceil(limit / (max + 1)) + 1) {
      const missing = s.all(
        "SELECT id,username,userId,avatarSeed,originalComment,queuePosition,priority,status,reason,event,joinedAt,safe FROM patients WHERE " +
          pending +
          " AND priority=0 ORDER BY queuePosition,id LIMIT ? OFFSET ?",
        Math.ceil(limit / (max + 1)) + 1,
        free.length,
      )
      free.push(...missing)
    }
    const result: Patient[] = []
    let a = 0,
      b = 0
    while (result.length < limit && (a < prio.length || b < free.length)) {
      if (
        a >= prio.length ||
        (b < free.length && (streak >= max || free[b].queuePosition < prio[a].queuePosition))
      ) {
        result.push(free[b++])
        streak = 0
      } else {
        result.push(prio[a++])
        streak++
      }
    }
    return result
  }
  move(id: number, distance: number, boost = false) {
    const { s } = this
    const arr: Patient[] = s.all(
      "SELECT id,queuePosition FROM patients WHERE " + pending + " ORDER BY queuePosition,id",
    )
    const cur = arr.findIndex((p) => p.id === id)
    if (cur < 0) throw new InputError("Pasien tidak bisa dipindahkan")
    const to = Math.max(0, Math.min(arr.length - 1, cur - distance))
    const set = s.db.prepare("UPDATE patients SET queuePosition=? WHERE id=?")
    for (let i = cur; i !== to; i += Math.sign(to - cur))
      set.run(arr[i].queuePosition, arr[i + Math.sign(to - cur)].id)
    s.run(
      "UPDATE patients SET queuePosition=?,priority=CASE WHEN ? THEN 1 ELSE priority END WHERE id=?",
      arr[to].queuePosition,
      +boost,
      id,
    )
    this.version++
  }
  manage(op: string, id = 0) {
    const { s } = this
    return s.tx(() => {
      if (["up", "down", "first"].includes(op))
        this.move(id, op === "up" ? 1 : op === "down" ? -1 : 1e7)
      else if (op === "clear")
        s.run(
          "UPDATE patients SET status='SKIPPED',ended=?,bundle=NULL WHERE " + pending,
          Date.now(),
        )
      else if (op === "pause" || op === "resume") s.write("paused", op === "pause")
      else if (op === "remove" || op === "skip") {
        const result =
          op === "remove"
            ? s.run("DELETE FROM patients WHERE id=? AND " + pending, id)
            : s.run(
                "UPDATE patients SET status='SKIPPED',ended=?,bundle=NULL WHERE id=? AND " +
                  pending,
                Date.now(),
                id,
              )
        if (!result.changes) throw new InputError("Pasien sudah diputar atau tidak ada")
      } else throw new InputError("Operasi tidak dikenal")
      s.log("Queue", op + " #" + id)
      this.version++
    })
  }
  prepare(id: number) {
    const { s } = this
    return s.tx(() => {
      const p = this.row(id)
      if (p?.status !== "WAITING") return
      s.run(
        "UPDATE patients SET status='PREPARING',outcome=?,reason='Menunggu AI dan suara' WHERE id=?",
        p.safe
          ? null
          : p.outcome ||
              (p.forced && !p.event
                ? variants.map((k) => catalogById[k]).find((v) => v.action === p.forced)
                    ?.outcomes[0]
                : null) ||
              sample(s.cfg.game),
        id,
      )
      this.version++
      return this.row(id)
    })
  }
  play() {
    const { s } = this
    return s.tx(() => {
      if (this.active || s.read("paused", false)) return
      const p = this.list(1)[0]
      if (p?.status !== "READY") return
      s.run(
        "UPDATE patients SET status='PLAYING',started=?,reason=NULL WHERE id=? AND status='READY'",
        Date.now(),
        p.id,
      )
      this.version++
      const current = this.row(p.id)!
      const variant = current.bundle && JSON.parse(current.bundle).variant
      if (variant && variants.includes(variant)) {
        const h = s.read<History>("storyHistory", { used: {} })
        h.last = variant
        h.episode = current.episodeId
        h.used[h.last!] = Date.now()
        s.write("storyHistory", h)
      }
      return current
    })
  }
  done(episodeId: string) {
    const { s } = this
    return s.tx(() => {
      const p = this.active
      if (!p || p.episodeId !== episodeId) return false
      s.run(
        "UPDATE patients SET status='COMPLETED',ended=?,bundle=NULL WHERE id=?",
        Date.now(),
        p.id,
      )
      s.write("streak", p.priority ? s.read("streak", 0) + 1 : 0)
      this.version++
      return true
    })
  }
  recover() {
    this.s.run(
      "UPDATE patients SET status='READY',started=NULL,reason='Renderer tersambung ulang' WHERE status='PLAYING'",
    )
    this.version++
  }
  counts() {
    const rows = this.s.all("SELECT status,count(*) n FROM patients GROUP BY status")
    const n: any = Object.fromEntries(rows.map((r) => [r.status, r.n]))
    const summary = this.s.get(
      "SELECT count(*) total,coalesce(sum(outcome='SEMBUH'),0) SEMBUH,coalesce(sum(outcome='RAWAT_INAP'),0) RAWAT_INAP,coalesce(sum(outcome='DIRUJUK'),0) DIRUJUK,coalesce(avg(ended-started),0)/1000 avg FROM patients WHERE status='COMPLETED'",
    )
    return {
      ...summary,
      queue: (n.WAITING || 0) + (n.READY || 0) + (n.PREPARING || 0),
      ready: n.READY || 0,
      preparing: n.PREPARING || 0,
      failed: n.FAILED || 0,
      paused: this.s.read("paused", false),
    }
  }
}
