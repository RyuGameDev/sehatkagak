import { test } from "node:test"
import assert from "node:assert/strict"
import { createServer } from "node:http"
import { once } from "node:events"
import { mkdtempSync, readdirSync } from "node:fs"
import { setTimeout as sleep } from "node:timers/promises"
import { WebSocket } from "ws"
import { Studio, token } from "../backend/src/api/studio.ts"
import { handler } from "../backend/src/api/http.ts"
import { encrypt, decrypt } from "../backend/src/api/secrets.ts"

test("AES-GCM protects provider credentials and detects a wrong admin token", () => {
  const secret = {
      aiKey: "fixture-secret",
      larasToken: "laras-fixture",
      streamKey: "stream-fixture",
    },
    admin = token()
  const payload = encrypt(secret, admin)
  assert.doesNotMatch(payload, /fixture/)
  assert.deepEqual(decrypt(payload, admin), secret)
  assert.throws(() => decrypt(payload, token()))
})
test("admin security, backup, reconnect, recovery and exactly one completion", async () => {
  const server = createServer()
  server.listen(0, "127.0.0.1")
  await once(server, "listening")
  const origin = "http://127.0.0.1:" + (server.address() as any).port
  const admin = token(),
    folder = mkdtempSync("data/test-")
  process.env.DEMO = "0"
  const app = new Studio(folder, server, admin, origin)
  server.on("request", handler(app, origin, admin))
  const send = (op: string, payload = {}) =>
    fetch(origin + "/api/control", {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: "Bearer " + admin },
      body: JSON.stringify({ op, ...payload }),
    })
  const ticks = setInterval(() => app.tick(), 50)
  async function game(key: string, acknowledge = true) {
    const ws = new WebSocket(origin.replace("http:", "ws:") + "/ws")
    const packets: any[] = []
    ws.on("message", (raw) => {
      const m = JSON.parse(raw.toString())
      packets.push(m)
      if (acknowledge && m.type === "preload")
        for (const { visualId, episodeId } of m.list)
          ws.send(JSON.stringify({ type: "prepared", visualId, episodeId }))
    })
    await once(ws, "open")
    ws.send(JSON.stringify({ role: "game", token: key }))
    return { ws, packets }
  }
  async function until(check: () => unknown) {
    for (let i = 0; i < 200; i++) {
      if (check()) return
      await sleep(40)
    }
    throw Error("timeout")
  }
  try {
    assert.equal((await fetch(origin + "/api/status")).status, 401)
    assert.equal(
      (await fetch(origin + "/api/config", { headers: { Origin: "https://other.invalid" } }))
        .status,
      403,
    )
    const wrong = await game("invalid")
    await until(() => wrong.ws.readyState === 3)
    assert.equal(app.hub.game, undefined)
    const first = await game(app.gameKey, false)
    const viewer = new WebSocket(origin.replace("http:", "ws:") + "/ws")
    const frames: Buffer[] = []
    viewer.on("message", (raw, binary) => {
      if (binary) frames.push(raw as Buffer)
    })
    await once(viewer, "open")
    viewer.send(JSON.stringify({ role: "admin", token: admin }))
    viewer.send(JSON.stringify({ type: "monitor", enabled: true }))
    await until(() => first.packets.some((m) => m.type === "capture" && m.monitor))
    first.ws.send(Buffer.alloc(9, 65))
    const still = Buffer.from([255, 216, 1, 255, 217])
    first.ws.send(still)
    await until(() => frames.length > 0)
    assert.deepEqual(frames, [still])
    viewer.send(JSON.stringify({ type: "monitor", enabled: false }))
    await until(() => app.hub.monitors.size === 0)
    viewer.close()
    assert.equal(
      (await send("add", { username: "andi", text: "Dok, saya bosan hari Senin." })).status,
      200,
    )
    assert.equal((await send("clear")).status, 400)
    await until(() => first.packets.some((m) => m.type === "preload" && m.list.length))
    const ready = first.packets.find((m) => m.type === "preload" && m.list.length).list[0]
    first.ws.send(
      JSON.stringify({
        type: "prepared",
        episodeId: ready.episodeId,
        visualId: ready.visualId + "-stale",
      }),
    )
    await sleep(115)
    assert.equal(app.q.active, undefined)
    const rehearsal = await send("preview", {
      mode: "story",
      variant: "VAN",
      scene: "HospitalExterior",
      avatarSeed: 8,
      debug: false,
      shot: "ROOM_WIDE",
    })
    assert.ok(rehearsal.ok)
    await until(() => first.packets.some((m) => m.type === "rehearse"))
    first.ws.send(
      JSON.stringify({ type: "prepared", episodeId: ready.episodeId, visualId: ready.visualId }),
    )
    await sleep(115)
    assert.equal(app.q.active, undefined)
    assert.equal((await send("previewStop")).status, 200)
    await until(() => first.packets.find((m) => m.type === "episode"))
    const episode = first.packets.find((m) => m.type === "episode").bundle
    assert.equal(episode.originalComment, "Dok, saya bosan hari Senin.")
    assert.ok(episode.a.duration > 0)
    first.ws.close()
    await until(() => !app.hub.game)
    assert.equal(app.q.counts().ready, 1)
    const second = await game(app.gameKey)
    await until(() => second.packets.find((m) => m.type === "episode"))
    assert.deepEqual(second.packets.find((m) => m.type === "episode").bundle, episode)
    for (let i = 0; i < 2; i++)
      second.ws.send(JSON.stringify({ type: "done", episodeId: episode.episodeId }))
    await until(() => app.q.counts().total === 1)
    assert.ok((await send("backup")).ok)
    assert.ok(readdirSync(folder).some((f) => f.startsWith("backup-")))
    assert.equal(app.q.counts().total, 1)
    assert.equal((await send("purge", { confirm: true })).status, 200)
    assert.equal(app.q.counts().total, 0)
  } finally {
    clearInterval(ticks)
    app.boot = false
    app.p.stop()
    app.hub.close()
    server.close()
    app.s.close()
  }
})
