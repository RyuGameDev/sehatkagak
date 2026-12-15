import {
  consultationPrompt,
  phase4Prompt,
  phase3Prompt,
  previousPrompt,
  defaultPrompt,
  ids,
} from "../../../shared/catalog.ts"
import { DatabaseSync, backup, type SQLInputValue } from "node:sqlite"
import { mkdirSync } from "node:fs"
import { join } from "node:path"
import { defaults, schema, type Config } from "../../../config/settings.ts"

export class Store {
  db: DatabaseSync
  cfg: Config
  folder: string
  constructor(dir: string, env: NodeJS.ProcessEnv = {}) {
    this.folder = dir
    mkdirSync(dir, { recursive: true, mode: 0o700 })
    this.db = new DatabaseSync(join(dir, "clinic.sqlite"))
    this.db.exec(`
 PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA busy_timeout=5000; PRAGMA foreign_keys=ON; PRAGMA secure_delete=FAST;
 CREATE TABLE IF NOT EXISTS kv(k TEXT PRIMARY KEY,v TEXT NOT NULL);
 CREATE TABLE IF NOT EXISTS patients(
 id INTEGER PRIMARY KEY AUTOINCREMENT, userId TEXT, username TEXT,displayName TEXT,profilePictureUrl TEXT,originalComment TEXT, moderatedComment TEXT,
 avatarSeed INTEGER, queuePosition INTEGER, priority INTEGER DEFAULT 0, joinedAt INTEGER,status TEXT CHECK(status IN ('WAITING','PREPARING','READY','PLAYING','COMPLETED','SKIPPED','FAILED')),
 episodeId TEXT UNIQUE,safe INTEGER,outcome TEXT,forced TEXT,event TEXT,bundle TEXT,started INTEGER,ended INTEGER,reason TEXT);
 CREATE UNIQUE INDEX IF NOT EXISTS unique_active ON patients(userId) WHERE status IN ('WAITING','PREPARING','READY','PLAYING');
 CREATE UNIQUE INDEX IF NOT EXISTS only_one ON patients(status) WHERE status='PLAYING';
 CREATE INDEX IF NOT EXISTS order_patients ON patients(queuePosition,id) WHERE status IN ('WAITING','PREPARING','READY');
 CREATE INDEX IF NOT EXISTS by_user ON patients(userId,ended);
 CREATE INDEX IF NOT EXISTS by_status ON patients(status);
 CREATE TABLE IF NOT EXISTS ledger (eventId TEXT PRIMARY KEY,kind TEXT,userId TEXT,giftId TEXT,streak TEXT,coins INTEGER,seen INTEGER,applied INTEGER,event TEXT,time INTEGER);
 CREATE INDEX IF NOT EXISTS streak_key ON ledger(userId,streak,giftId);
 CREATE TABLE IF NOT EXISTS logs(id INTEGER PRIMARY KEY,time INTEGER,category TEXT,msg TEXT);
 UPDATE patients SET status='WAITING',reason='Pemulihan proses' WHERE status='PREPARING';
 UPDATE patients SET status='READY',started=NULL,reason='Putar ulang setelah restart' WHERE status='PLAYING';
 `)
    const saved = this.read("settings", defaults(env))
    // Upgrade only existing catalogs. Preserve custom action lists and duration caps.
    const stories = saved.cinematic?.variants
    if (!stories || !Object.hasOwn(stories, "TABLET_NAP")) {
      const current = defaults(env).cinematic.variants
      if (stories) stories.TABLET_NAP = current.TABLET_NAP
      if (
        ids.every((k) => k === "GIANT_TABLET" || saved.game.actions.includes(k)) &&
        !saved.game.actions.includes("GIANT_TABLET")
      )
        saved.game.actions.push("GIANT_TABLET")
      for (const key of ["SPRINT", "WALLET"] as const) {
        if (stories?.[key]?.max === 7) stories[key].max = current[key].max
      }
    }
    if (stories && (Object.hasOwn(stories, "PLAZA_DANCE") || Object.hasOwn(stories, "UFO"))) {
      for (const id of ["PLAZA_DANCE", "UFO"]) Reflect.deleteProperty(stories, id)
      const next = defaults(env).cinematic.variants
      for (const id of ["WALLET", "GAME", "CHICKEN", "HEART", "PAPER_TRAIL", "DOOR_JAM"] as const) {
        if (stories[id]?.max === (id === "WALLET" ? 10 : 7)) stories[id].max = next[id].max
      }
      // Rebuild only pending episodes with superseded dialogue or animation data.
      this.run(`UPDATE patients SET status='WAITING',bundle=NULL WHERE status='READY'
        AND json_valid(bundle) AND json_extract(bundle,'$.variant') IN
        ('UFO','PLAZA_DANCE','WALLET','GAME','CHICKEN','HEART','PAPER_TRAIL','DOOR_JAM')`)
    }
    // Only migrate persisted Phase 4 limits. New settings still pass strict validation.
    if (saved.game.maxDialogue > 150) saved.game.maxDialogue = 130
    if (saved.ai.words > 25) saved.ai.words = 18
    this.cfg = schema.parse(saved)
    if (
      [consultationPrompt, phase4Prompt, phase3Prompt, previousPrompt].includes(this.cfg.ai.prompt)
    )
      this.cfg.ai.prompt = defaultPrompt
    const old = this.read<Record<string, any>>("settings", {})
    if (old.cinematic && !old.cinematic.pacing) {
      if (this.cfg.cinematic.ambience === 19) this.cfg.cinematic.ambience = 8
      // Preserve an explicit mute from an existing installation.
      if (this.cfg.cinematic.music === 0) this.cfg.cinematic.bgm = false
      for (const key of Object.keys(this.cfg.cinematic.variants) as Array<
        keyof typeof this.cfg.cinematic.variants
      >) {
        const v = this.cfg.cinematic.variants[key]
        if (v.max === 4 || v.max === 6) v.max = defaults(env).cinematic.variants[key].max
      }
    }
    if (!this.read("smoothPlayback", false)) {
      if (old.perf?.fps === 25 && old.stream?.fps === 25) {
        this.cfg.perf.fps = this.cfg.stream.fps = 30
      }
      if (old.tts?.sfx === 54) this.cfg.tts.sfx = 74
      if (old.cinematic?.music === 13) this.cfg.cinematic.music = 22
      if (old.cinematic?.duck === 60) this.cfg.cinematic.duck = 38
    }
    this.write("settings", this.cfg)
    this.write("smoothPlayback", true)
  }
  run(q: string, ...a: SQLInputValue[]) {
    return this.db.prepare(q).run(...a)
  }
  get(q: string, ...a: SQLInputValue[]): any {
    return this.db.prepare(q).get(...a)
  }
  all(q: string, ...a: SQLInputValue[]): any[] {
    return this.db.prepare(q).all(...a)
  }
  tx<T>(f: () => T): T {
    this.db.exec("BEGIN IMMEDIATE")
    try {
      const result = f()
      this.db.exec("COMMIT")
      return result
    } catch (e) {
      this.db.exec("ROLLBACK")
      throw e
    }
  }
  read<T>(k: string, fallback: T): T {
    const r = this.get("SELECT v FROM kv WHERE k=?", k)
    return r ? JSON.parse(r.v) : fallback
  }
  write(k: string, v: unknown) {
    this.run("INSERT OR REPLACE INTO kv VALUES(?,?)", k, JSON.stringify(v))
  }
  log(category: string, msg: string) {
    const r = this.run(
      "INSERT INTO logs(time,category,msg) VALUES(?,?,?)",
      Date.now(),
      category,
      msg.slice(0, 300),
    )
    if (Number(r.lastInsertRowid) % 100 === 0)
      this.run("DELETE FROM logs WHERE id<=?", Number(r.lastInsertRowid) - 3000)
  }
  snapshot() {
    return backup(this.db, join(this.folder, "backup-" + Date.now() + ".sqlite"))
  }
  close() {
    this.db.close()
  }
}
