import { mkdtempSync, readFileSync, readdirSync, writeFileSync } from "node:fs"
import { join, resolve } from "node:path"
import { spawn, execFileSync } from "node:child_process"
import { setTimeout as sleep } from "node:timers/promises"
import assert from "node:assert/strict"
const dir = mkdtempSync(resolve("data/integration-film-"))
const port = "3239",
  url = "http://127.0.0.1:" + port
const env = {
  ...process.env,
  PORT: port,
  RS_DATA: dir,
  RS_MUTE: "1",
  DEMO: "0",
  ADMIN_TOKEN: "",
  OLLAMA_API_KEY: "",
  LARAS_TOKEN: "",
  OLLAMA_BASE_URL: "https://ollama.com",
  LARAS_URL: "http://127.0.0.1:8080",
}
const child = spawn(process.execPath, ["backend/src/main.ts", "--game"], { env, stdio: "inherit" })
const exe = (id: string) => (process.platform === "win32" ? resolve("tools/" + id + ".exe") : id)
const timeout = Number(process.argv[2] || 25)
async function request(op = "", args = {}) {
  const r = await fetch(url + "/api/" + (op ? "control" : "status"), {
    method: op ? "POST" : "GET",
    headers: {
      "Content-Type": "application/json",
      Authorization: "Bearer " + readFileSync(join(dir, "admin.token"), "utf8").trim(),
    },
    body: op ? JSON.stringify({ op, ...args }) : undefined,
  })
  assert.ok(r.ok, op + " " + r.status)
  return (await r.json()) as any
}
try {
  let ready = false
  for (let i = 0; i < 80; i++) {
    await sleep(400)
    const s = await request().catch(() => null)
    if (s?.game && s.fps) {
      ready = true
      break
    }
    if (child.exitCode !== null) break
  }
  assert.ok(ready, "no graphics renderer")
  if (process.argv.includes("--eco")) {
    const headers = { Authorization: "Bearer " + readFileSync(join(dir, "admin.token"), "utf8").trim() }
    const { config } = (await (await fetch(url + "/api/config", { headers })).json()) as any
    Object.assign(config.perf, { quality: "ULTRA_LOW", width: "320", fps: 15 })
    config.stream.fps = 15
    await request("config", { config })
    await sleep(1400)
  }
  const faults = process.argv.includes("--faults")
  if (faults) {
    await request("fault", { key: "ai" })
    await request("fault", { key: "tts" })
  }
  await request("record")
  await request("add", { username: "kopisusu", text: "Dok, saya sakit hati karena mantan menikah." })
  await request("add", { username: "sultan", text: "Dok, saldo saya tinggal lima ribu." })
  await request("bulk", { count: 10 })
  const bench = spawn(process.execPath, ["scripts/benchmark.ts", String(timeout)], {
    stdio: "inherit",
    env,
  })
  const history = []
  for (let i = 0; i < timeout; i++) {
    await sleep(1000)
    const s = await request()
    history.push([s.phase, s.fps, s.ready, s.stream, s.total, s.active?.id])
    if (faults && i === 3) {
      assert.equal(s.active?.id, 1)
      await request("gift", { id: 6, coins: 30, repeat: 1 })
      await request("gift", { id: 1, coins: 500, repeat: 1 })
      const next = await request()
      assert.equal(next.active?.id, 1)
      assert.equal(next.next[0].id, 6)
      assert.equal(next.role.director, "kopisusu")
    }
    if (s.stream === "Off") {
      bench.kill()
      throw Error("Encoder stopped")
    }
  }
  if(faults){
    const final=await request()
    assert.ok(final.total>0 && final.error>0 && final.failed===0)
    assert.ok(history.some(r=>r[5]===6 && r[0]==="TREATMENT"))
    console.log("Resilience PASS",final.total,"completed during faults")
  }
  await request("stop")
  await sleep(2600)
  console.log(history)
  writeFileSync(join(dir, "history.json"), JSON.stringify(history))
  const f = join(
    dir,
    readdirSync(dir).find((f) => f.endsWith(".mp4"))!,
  )
  const streams = JSON.parse(
    execFileSync(
      exe("ffprobe"),
      [
        "-v",
        "error",
        "-show_entries",
        "stream=codec_name,width,height,duration,nb_frames",
        "-of",
        "json",
        f,
      ],
      { encoding: "utf8" },
    ),
  ).streams
  console.log(f, streams)
  assert.equal(streams[0].codec_name, "h264")
  assert.equal(streams[0].height, 1280)
  assert.equal(streams[1].codec_name, "aac")
  assert.ok(Math.abs(Number(streams[0].duration) - Number(streams[1].duration)) < 0.25)
  assert.ok(!readFileSync(join(dir, "game.log"), "utf8").includes("ERROR"))
  assert.ok(history.some((r) => r[2] >= 3 && r[0].includes("TALKING")))
} finally {
  await request("shutdown").catch(() => child.kill())
}
