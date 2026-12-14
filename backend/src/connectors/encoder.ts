import { spawn, type ChildProcess } from "node:child_process"
import { join, resolve } from "node:path"
import type { Writable } from "node:stream"
import type { Studio } from "../api/studio.ts"
import { InputError } from "../moderation/index.ts"
// JPEGs arrive one at a time, stereo float audio arrives in bursts. Keep
// render order across bursts and only fill gaps after a short grace period.
export class FramePacer {
  pending: Buffer[] = []
  last?: Buffer
  written = 0
  skipped = 0
  repeated = 0
  fps: number
  rate: number
  reserve: number
  constructor(fps: number, rate: number) {
    this.fps = fps
    this.rate = rate
    this.reserve = Math.ceil(fps * 0.1)
  }
  enqueue(frame: Buffer) {
    if (this.pending.length >= this.reserve + 1) {
      this.pending.shift()
      this.skipped++
    }
    this.pending.push(frame)
  }
  drain(bytes: number, pipe: Writable, final = false) {
    const due = Math.round((bytes / 8 / this.rate) * this.fps)
    while (this.written < due && pipe.writable && (final || pipe.writableLength < 1000000)) {
      const next = this.pending.shift()
      if (next) this.last = next
      else {
        if (!this.last || (!final && due - this.written <= this.reserve)) break
        this.repeated++
      }
      pipe.write(this.last)
      this.written++
    }
  }
}

export class Encoder {
  app: Studio
  file = ""
  state = "Off"
  child?: ChildProcess
  pacer?: FramePacer
  get dropped() {
    return this.pacer ? this.pacer.skipped + this.pacer.repeated : 0
  }
  watch?: NodeJS.Timeout
  retry?: NodeJS.Timeout
  failures = 0
  lastFrame = 0
  live = false
  stopping = false
  audioBytes = 0
  constructor(app: Studio) {
    this.app = app
  }
  start(live: boolean) {
    if (this.state !== "Off" || this.child) throw new InputError("Encoder masih bekerja")
    this.live = live
    this.stopping = false
    this.failures = 0
    this.launch()
  }
  launch() {
    const { s, p, hub } = this.app,
      { stream: c, perf } = s.cfg
    if (this.live) {
      if (
        !c.url ||
        !p.k.streamKey ||
        !(process.env.RTMP_HOSTS || "")
          .split(",")
          .map((x) => x.trim())
          .includes(new URL(c.url).hostname)
      )
        throw new InputError("Periksa host RTMP dan stream key")
      if (!s.read("recorded", false))
        throw new InputError("Selesaikan rekaman lokal sebelum siaran")
    }
    const width = Number(perf.output),
      height = (width * 16) / 9,
      rate = Number(hub.metrics.rate || 44100)
    this.file = this.live
      ? ""
      : "rekaman-" + new Date().toISOString().replace(/[:.]/g, "-") + ".mp4"
    const exe =
      process.env.FFMPEG_BIN ||
      (process.platform === "win32" ? resolve("tools/ffmpeg.exe") : "ffmpeg")
    const args = [
      "-hide_banner",
      "-loglevel",
      "error",
      "-nostdin",
      "-threads",
      "1",
      "-filter_threads",
      "1",
      "-f",
      "mjpeg",
      "-framerate",
      String(c.fps),
      "-analyzeduration",
      "0",
      "-probesize",
      "32",
      "-i",
      "pipe:0",
      "-f",
      "f32le",
      "-ar",
      String(rate),
      "-ac",
      "2",
      "-i",
      "pipe:3",
      "-map",
      "0:v",
      "-map",
      "1:a",
      "-vf",
      "scale=" + width + ":" + height + ":flags=bilinear,format=yuv420p",
      "-c:v",
      "libx264",
      "-threads",
      "2",
      "-preset",
      c.preset,
      "-tune",
      "zerolatency",
      "-b:v",
      c.bitrate + "k",
      "-maxrate",
      c.bitrate + "k",
      "-bufsize",
      2 * c.bitrate + "k",
      "-g",
      String(c.keyframe * c.fps),
      "-sc_threshold",
      "0",
      "-c:a",
      "aac",
      "-b:a",
      c.audio + "k",
      "-ar",
      "44100",
      ...(this.live
        ? ["-f", "flv", "-rw_timeout", "12000000", c.url.replace(/\/$/, "") + "/" + p.k.streamKey]
        : ["-movflags", "+faststart", join(s.folder, this.file)]),
    ]
    const child = (this.child = spawn(exe, args, {
      windowsHide: true,
      stdio: ["pipe", "ignore", "pipe", "pipe"],
    }))
    this.state = this.live ? "Streaming" : "Merekam"
    this.audioBytes = 0
    this.pacer = new FramePacer(c.fps, rate)
    this.lastFrame = Date.now()
    let reason = ""
    child.stderr!.on("data", (d) => {
      if (!this.live && reason.length < 300) reason += d.toString().slice(0, 200)
    })
    child.stdin!.on("error", () => {})
    child.stdio[3]!.on("error", () => {})
    child.on("error", () => s.log("Error", "FFmpeg tidak dapat dimulai"))
    const started = Date.now()
    this.watch = setInterval(() => {
      if (Date.now() - this.lastFrame > 7000 || (!this.audioBytes && Date.now() - started > 7000))
        this.stop()
    }, 1500)
    s.log("Video", this.state)
    child.once("close", (code) => {
      clearInterval(this.watch)
      this.child = undefined
      if (this.pacer) {
        this.pacer.last = undefined
        this.pacer.pending.length = 0
      }
      if (code === 0 && this.audioBytes && this.pacer?.written && !this.live) {
        s.write("recorded", true)
        s.log("Video", "Selesai " + this.file)
      } else if (code !== 0) {
        s.log("Error", "Encoder berhenti, kode " + code)
        if (!this.live) console.error("Rekaman gagal", reason.slice(0, 260))
      }
      if (!this.stopping && this.live && c.reconnect && hub.game && this.failures < 5) {
        this.state = "Reconnect"
        this.retry = setTimeout(
          () => {
            try {
              this.launch()
            } catch {
              this.stop()
            }
          },
          Math.min(30000, 1000 * 2 ** ++this.failures),
        )
      } else this.state = "Off"
    })
  }
  push(b: Buffer) {
    if (this.stopping || !this.child) return
    if (b[0] === 255 && b[1] === 216) {
      this.pacer!.enqueue(b)
      this.lastFrame = Date.now()
    }
    if (b[0] === 65 && b.length % 8 === 1) {
      const audio = this.child.stdio[3] as Writable
      if (!audio.writable || audio.writableLength > 2000000) {
        this.stop()
        return
      }
      this.audioBytes += b.length - 1
      audio.write(b.subarray(1))
    }
    this.pacer!.drain(this.audioBytes, this.child.stdin!)
  }
  stop() {
    this.stopping = true
    clearInterval(this.watch)
    clearTimeout(this.retry)
    this.state = "Off"
    const child = this.child
    if (!child) return
    if (child.stdin?.writable) this.pacer?.drain(this.audioBytes, child.stdin, true)
    child.stdin?.end()
    ;(child.stdio[3] as Writable).end()
    setTimeout(() => {
      if (child.exitCode === null) child.kill()
    }, 5500).unref()
  }
}
