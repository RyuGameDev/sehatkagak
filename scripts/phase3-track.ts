import { Studio } from "../backend/src/api/studio.ts"
import { appendFileSync } from "node:fs"
import { join } from "node:path"
import { cast, count } from "./phase4-cast.ts"
const fixtures = cast(process.env.RS_REEL)
import assert from "node:assert/strict"
// Only used via --import by the isolated recording harness. Keep production ranking and validation.
const tracked = new WeakSet<Studio>()
const tick = Studio.prototype.tick
Studio.prototype.tick = function () {
  if (!tracked.has(this)) {
    tracked.add(this)
    assert.ok(this.s.folder.includes("integration-cinema-"))
    const orig = this.hub.onMessage
    this.hub.onMessage = (m) => {
      if ((m.type === "phase" || m.type === "done") && this.output.state === "Merekam") {
        const row = {
          t: this.output.audioBytes / 8 / (this.hub.metrics.rate || 44100),
          frame: this.output.pacer?.written ?? 0,
          repeated: this.output.pacer?.repeated ?? 0,
          skipped: this.output.pacer?.skipped ?? 0,
          // WAITING can arrive after selection but belongs to no episode.
          id: m.episodeId ? this.q.active?.id : undefined,
          phase: m.type === "phase" ? m.phase : "done",
          shot: m.type === "phase" ? m.camera : undefined,
        }
        appendFileSync(join(this.s.folder, "cuts.jsonl"), JSON.stringify(row) + "\n")
        if (row.phase === "TREATMENT")
          console.log("Adegan", row.id, fixtures[(row.id ?? 1) - 1]?.[0], row.t.toFixed(2))
      }
      if (m.type === "done" && this.q.active?.id === count(process.env.RS_REEL))
        this.q.manage("pause")
      orig?.(m)
    }
    const build = this.p.build.bind(this.p)
    this.p.build = (p, ctl, choice) => {
      const key = fixtures[p.id - 1][0]
      assert.ok(choice?.allowed.includes(key), key + " " + JSON.stringify(choice))
      if (!choice) throw Error("Demo requires a valid comedy plan")
      this.p.reserved.set(p.id, key)
      return build(p, ctl, { selected: key, allowed: choice.allowed })
    }
  }
  return tick.call(this)
}
