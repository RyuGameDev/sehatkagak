import test from "node:test"
import assert from "node:assert/strict"
import { mkdtempSync } from "node:fs"
import { Store } from "../backend/src/database/db.ts"
import { Writable } from "node:stream"
import { FramePacer } from "../backend/src/connectors/encoder.ts"

function record() {
  const values: number[] = []
  const pipe = new Writable({
    write(b, _encoding, done) {
      values.push(b[0])
      done()
    },
  })
  return { values, pipe }
}

test("30 unique frames survive 4096-sample audio bursts and asynchronous JPEG completion", () => {
  const { values, pipe } = record()
  const pace = new FramePacer(30, 44100)
  let samples = 0
  for (let n = 0; n < 30; n++) {
    if (samples + 4096 <= (n + 1) * 1470) {
      samples += 4096
      pace.drain(samples * 8, pipe)
    }
    pace.enqueue(Buffer.from([n]))
    pace.drain(samples * 8, pipe)
  }
  pace.drain(44100 * 8, pipe, true)
  assert.deepEqual(
    values,
    Array.from({ length: 30 }, (_, i) => i),
  )
  assert.equal(pace.repeated + pace.skipped, 0)
})
test("bounded backlog keeps recent frames and fills a real render stall through the last audio sample", () => {
  const { values, pipe } = record()
  const pace = new FramePacer(30, 48000)
  for (let n = 0; n < 10; n++) pace.enqueue(Buffer.from([n]))
  assert.equal(pace.skipped, 6)
  pace.drain(16000 * 8, pipe)
  assert.deepEqual(values, [6, 7, 8, 9, 9, 9, 9])
  pace.drain(16000 * 8, pipe, true)
  assert.equal(values.length, 10)
  assert.equal(pace.repeated, 6)
})

test("existing 25 fps presets and stock mix upgrade once while mutes and custom levels survive", () => {
  const dir = mkdtempSync("data/integration-mix-")
  const first = new Store(dir)
  first.cfg.perf.fps = first.cfg.stream.fps = 25
  first.cfg.tts.sfx = 54
  first.cfg.cinematic.music = 13
  first.cfg.cinematic.duck = 60
  first.write("settings", first.cfg)
  first.write("smoothPlayback", false)
  first.close()
  const saved = new Store(dir)
  assert.equal(saved.cfg.perf.fps, 30)
  assert.equal(saved.cfg.stream.fps, 30)
  assert.equal(saved.cfg.tts.sfx, 74)
  assert.equal(saved.cfg.cinematic.music, 22)
  assert.equal(saved.cfg.cinematic.duck, 38)
  saved.cfg.perf.fps = saved.cfg.stream.fps = 25
  saved.cfg.tts.sfx = 0
  saved.cfg.cinematic.music = 0
  saved.cfg.cinematic.duck = 43
  saved.write("settings", saved.cfg)
  saved.close()
  const custom = new Store(dir)
  assert.equal(custom.cfg.stream.fps, 25)
  assert.equal(custom.cfg.perf.fps, 25)
  assert.equal(custom.cfg.cinematic.music, 0)
  assert.equal(custom.cfg.tts.sfx, 0)
  assert.equal(custom.cfg.cinematic.duck, 43)
  custom.close()
})
