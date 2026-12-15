import { test } from "node:test"
import assert from "node:assert/strict"
import { mkdtempSync, readFileSync } from "node:fs"
import { setTimeout as wait } from "node:timers/promises"
import { schema, defaults } from "../config/settings.ts"
import { ids, outcomes } from "../shared/catalog.ts"
import { catalogById, scenes, shots, variants } from "../shared/stories.ts"
import { eligible, plan, timeline, type History } from "../backend/src/episodes/stories.ts"
import { validate, fallback } from "../backend/src/ai/providers.ts"
import { Queue } from "../backend/src/queue/queue.ts"
import { Pipeline } from "../backend/src/episodes/pipeline.ts"
import { Store } from "../backend/src/database/db.ts"
import { gift } from "../backend/src/events/gifts.ts"
import { cast, count } from "../scripts/phase4-cast.ts"

const secrets = { aiKey: "", larasToken: "", streamKey: "" }
test("catalog covers 7 sets, 13 actions, direction, assets and timer bounds", () => {
  const a = readFileSync("game/animations/actions.gd", "utf8"),
    c = readFileSync("game/scripts/camera_director.gd", "utf8")
  const room = readFileSync("game/scenes/room.gd", "utf8")
  assert.equal(scenes.length, 7)
  assert.equal(variants.length, 25)
  assert.equal(ids.length, 13)
  for (const id of ids) {
    assert.ok(variants.some((k) => catalogById[k].action === id))
    assert.ok(a.includes('"' + id + '":'))
  }
  for (const loc of scenes) assert(room.includes('"' + loc + '":preload('))
  for (const shot of shots) assert(c.includes('"' + shot + '":['))
  const cfg = defaults()
  for (const id of variants) {
    const v = catalogById[id]
    assert.ok(scenes.includes(v.scene))
    assert.equal(v.shots[0][0], 0)
    let prev = -1
    for (const [t, key] of v.shots) {
      assert.ok(t > prev && t < 1 && shots.some((s) => s === key))
      prev = t
    }
    if (v.action === "AMBULANCE") assert.equal(v.scene, "HospitalExterior")
    if (v.action === "VIP_TREATMENT") assert.equal(v.scene, "VIPEntrance")
    assert.ok(v.sfx.length >= 2 && v.entry)
    assert.ok(timeline(cfg, id).duration <= v.max)
  }
  for (const outcome of outcomes)
    assert(variants.filter((v) => catalogById[v].outcomes.includes(outcome)).length > 2)
})
test("the full reel covers the catalog once and each example can roll in normal play", () => {
  const full = cast("full")
  const ids = full.map(([id]) => id)
  assert.equal(full.length, count("full"))
  assert.equal(full.length, variants.length)
  assert.deepEqual(new Set(ids), new Set(variants))
  assert.deepEqual(ids.slice(0, 6), [
    "DOOR_JAM",
    "PAPER_TRAIL",
    "CHICKEN",
    "WALLET",
    "GAME",
    "HEART",
  ])
  const cfg = defaults()
  for (const [id, , , text] of full) {
    // Let the live planner pick with default settings. No forced action or gift.
    const { rarity, outcomes } = catalogById[id]
    const match = { text, outcome: outcomes[0] }
    const rolls = Array.from({ length: 100 }, (_, i) => (i + 0.5) / 100)
    const reachable = rolls.some((roll) => {
      let first = true
      const random = () => {
        if (!first) return roll
        first = false
        return rarity === "RARE" ? 0 : 0.99
      }
      return plan(cfg, match, { used: {} }, random).selected === id
    })
    assert.ok(reachable, id)
  }
})
test("head inflation respects the rare pool, cooldown and all three outcomes", () => {
  const cfg = defaults()
  const text = "Dok, habis dipuji kok topi saya jadi sempit?"
  for (const outcome of outcomes) {
    const match = { text, outcome }
    assert.equal(plan(cfg, match, { used: {} }, () => 0.1).selected, "DOOR_JAM")
    const history = { used: { DOOR_JAM: 100_000 } }
    assert.ok(!eligible(cfg, match, history, 159_999).includes("DOOR_JAM"))
    assert.ok(eligible(cfg, match, history, 160_000).includes("DOOR_JAM"))
  }
  cfg.cinematic.rare = 0
  assert.ok(!eligible(cfg, { text, outcome: "SEMBUH" }).includes("DOOR_JAM"))
})
test("jumbo props and wallet have compatible triggers and existing choices survive upgrades", () => {
  for (const profile of ["standard", "custom", "legacy"]) {
    const custom = profile === "custom"
    const dir = mkdtempSync("data/integration-tablet-")
    const first = new Store(dir)
    const old = first.cfg
    old.game.actions = custom ? ["GIANT_INJECTION"] : ids.filter((k) => k !== "GIANT_TABLET")
    old.cinematic.variants.SPRINT.max = custom ? 5.5 : 7
    old.cinematic.variants.WALLET.max = 7
    Reflect.deleteProperty(old.cinematic.variants, "TABLET_NAP")
    if (profile === "legacy") Reflect.deleteProperty(old, "cinematic")
    first.write("settings", old)
    first.close()
    const upgraded = new Store(dir)
    const cfg = upgraded.cfg
    try {
      assert.equal(cfg.cinematic.variants.SPRINT.max, custom ? 5.5 : 10)
      assert.equal(cfg.cinematic.variants.WALLET.max, 14)
      assert.equal(cfg.game.actions.includes("GIANT_TABLET"), !custom)
      for (const outcome of outcomes) {
        const arg = { text: "Dok, saya mau rebahan.", outcome }
        assert.equal(
          plan(cfg, { ...arg, forced: "GIANT_INJECTION" }, { used: {} }).selected,
          "SPRINT",
        )
        if (custom) continue
        assert.equal(
          plan(cfg, { ...arg, forced: "GIANT_TABLET" }, { used: {} }).selected,
          "TABLET_NAP",
        )
        assert.equal(
          plan(
            cfg,
            {
              text: "Dok, saldo saya tinggal lima ribu.",
              outcome,
              forced: "XRAY",
            },
            { used: {} },
          ).selected,
          "WALLET",
        )
      }
    } finally {
      upgraded.close()
    }
  }
})
test("retired variants leave the queue and the story catalog without resetting custom settings", () => {
  const folder = mkdtempSync("data/integration-retire-")
  const db = new Store(folder)
  const old = db.cfg.cinematic.variants
  Object.assign(old, { PLAZA_DANCE: old.HAPPY_WALK, UFO: old.VAN })
  old.GAME.max = 7
  old.HEART.max = 6
  old.WALLET.max = 10
  db.write("settings", db.cfg)
  db.write("storyHistory", { last: "UFO", used: {} })
  db.run(
    "INSERT INTO patients (status, outcome, bundle) VALUES ('READY','DIRUJUK',?)",
    JSON.stringify({ variant: "UFO" }),
  )
  db.close()
  const updated = new Store(folder)
  try {
    const stories = updated.cfg.cinematic.variants
    assert.ok(!("UFO" in stories) && !("PLAZA_DANCE" in stories))
    assert.equal(stories.GAME.max, 14)
    assert.equal(stories.WALLET.max, 14)
    assert.equal(stories.HEART.max, 6)
    const pending = updated.get("SELECT * FROM patients")
    assert.equal(pending.status, "WAITING")
    assert.equal(pending.outcome, "DIRUJUK")
    assert.equal(pending.bundle, null)
    assert.ok(
      eligible(
        updated.cfg,
        { text: "Dok, pulang.", outcome: "DIRUJUK" },
        updated.read<History>("storyHistory", { used: {} }),
      ).length,
    )
  } finally {
    updated.close()
  }
})
test("specific gags have a setup and scans are introduced before the room change", () => {
  const cfg = defaults()
  for (const text of ["Dok, hari ini panas.", "Dok, saya mau tidur.", "Dok, saya susah bangun."]) {
    const allowed = eligible(cfg, { text, outcome: "SEMBUH" })
    for (const id of ["CHICKEN", "PAPER_TRAIL", "DOOR_JAM"] as const)
      assert.ok(!allowed.includes(id))
  }
  for (const [id, , , text] of cast("full").slice(0, 6)) {
    const outcome = "SEMBUH" as const
    const allowed = eligible(cfg, { text, outcome })
    const reply = fallback({
      text,
      outcome,
      cfg,
      secrets,
      plan: { selected: id, allowed },
      cutJoke: true,
    })
    if (catalogById[id].action === "XRAY") {
      assert.match(reply.dialogue, /rontgen/i)
      assert.equal(catalogById[id].shots[0][1], "DOOR_TRACKING")
      assert.equal(catalogById[id].shots[1][1], "RADIOLOGY_ENTRY")
    }
    if (id === "PAPER_TRAIL") assert.match(reply.dialogue, /baca/i)
    if (id === "DOOR_JAM") assert.match(reply.dialogue, /puji/i)
  }
})
test("old settings migrate with independent defaults and reject incompatible edits", () => {
  const { cinematic, ...legacy } = defaults()
  const migrated = schema.parse(legacy)
  assert.equal(migrated.perf.prefetch, 3)
  migrated.cinematic.variants.VAN.outcomes = ["SEMBUH"]
  assert.throws(() => schema.parse(migrated))
  assert.deepEqual(defaults().cinematic, cinematic)
})
test("tag, rarity, weights, cooldown, manual priority and repeat prevention", () => {
  const cfg = defaults(),
    c = cfg.cinematic,
    p = { text: "Dok, kok saldo saya hilang?", outcome: "DIRUJUK" as const }
  assert.deepEqual(eligible(cfg, { ...p, forced: "DIRECTOR_CALL", event: "VIP" }), ["VIP_CALL"])
  const ok = eligible(cfg, p)
  assert.ok(ok.includes("WALLET") && !ok.includes("HEART") && !ok.includes("BED_PUSH"))
  const history: History = { last: "VAN", used: {} }
  assert.ok(!eligible(cfg, p, history).includes("MINI_VAN"))
  const forced = { ...p, forced: "AMBULANCE" as const }
  assert.ok(!eligible(cfg, forced, history).includes("VAN"))
  c.rare = 0
  assert.equal(plan(cfg, forced, history).selected, "MINI_VAN")
  c.rare = 100
  assert.equal(plan(cfg, forced, history).selected, "MINI_VAN")
  c.rare = 0
  assert.equal(plan(cfg, forced, { used: {} }, () => 0.01).selected, "VAN")
  assert.equal(plan(cfg, forced, { used: {} }, () => 0.99).selected, "MINI_VAN")
  c.variants.MINI_VAN.enabled = false
  assert.equal(plan(cfg, forced, { used: {} }, () => 0.99).selected, "VAN")
  c.scenes = ["ConsultationRoom"]
  assert.ok(!eligible(cfg, forced).includes("VAN"))
  assert.ok(!eligible(cfg, { ...p, outcome: "SEMBUH" }).includes("DOOR_JAM"))
})
test("doctor dialogue cannot select another shot, even with the same outcome", () => {
  const cfg = defaults()
  const input = {
    text: "Dok, saya alergi Senin",
    cfg,
    outcome: "RAWAT_INAP" as const,
    secrets,
    plan: {
      selected: "BED_RUNAWAY" as const,
      allowed: ["BED_PUSH" as const, "BED_RUNAWAY" as const],
    },
  }
  const result = fallback(input)
  assert.equal(result.variant, "BED_RUNAWAY")
  assert.doesNotMatch(result.dialogue, /remnya|meluncur/)
  assert.deepEqual(validate(JSON.stringify(result), input), result)
  for (const item of [
    { variant: "BED_PUSH" },
    { action: "XRAY" },
    { variant: undefined },
    { dialogue: "Ambulans mini sudah tiba." },
    { dialogue: "Wah, ranjangnya meluncur. Remnya mana?" },
  ])
    assert.throws(() => validate(JSON.stringify({ ...result, ...item }), input))
})
test("a gift rebuilds a READY story without interrupting PLAYING or changing the outcome", async () => {
  const s = new Store(mkdtempSync("data/test-")),
    q = new Queue(s),
    pipe = new Pipeline(q, secrets)
  s.cfg.game.difficulty = "CUSTOM"
  s.cfg.game.weights = [100, 0, 0]
  s.cfg.cinematic.rare = 0
  s.cfg.cinematic.variants.GOLD_CHAIR.weight = 1
  pipe.fault.tts = true
  try {
    q.bulk(4)
    const tick = async () => {
      pipe.tick()
      for (let i = 0; i < 200 && pipe.live.size; i++) await wait(10)
      assert.equal(pipe.live.size, 0)
    }
    await tick()
    const live = q.play()!,
      next = q.row(3)!
    assert.equal(next.status, "READY")
    gift(q, next, {
      eventId: "testgift",
      giftId: "sim",
      coins: 30,
      repeat: 1,
      final: true,
    })
    await tick()
    assert.deepEqual(q.active, live)
    const b = pipe.packet(q.row(3)!)
    assert.equal(b.outcome, next.outcome)
    assert.equal(b.scene, "VIPEntrance")
    assert.equal(b.action, "VIP_TREATMENT")
    assert.deepEqual(b.subtitles, [next.originalComment, b.dialogue])
    assert.doesNotMatch(b.dialogue, /lift VIP|kursi emas/i)
    assert.equal(q.list(1)[0].id, 3)
    assert.ok(q.done(live.episodeId))
    assert.equal(q.play()?.id, 3)
    assert.equal(s.read<History>("storyHistory", { used: {} }).last, b.variant)
  } finally {
    pipe.stop()
    s.close()
  }
})
