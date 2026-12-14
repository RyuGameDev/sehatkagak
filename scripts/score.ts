// Original instrumental arrangements for the clinic. Sample-accurate circular synthesis.
import { execFileSync } from "node:child_process"
import { resolve } from "node:path"
const hz = 24000,
  tau = 2 * Math.PI
const ffmpeg = process.platform === "win32" ? resolve("tools/ffmpeg.exe") : "ffmpeg"
for (const [index, key] of ["poli", "sore"].entries()) {
  const beat = 60 / (index ? 90 : 96)
  const frames = Math.round(hz * beat * 64)
  const mix = new Float32Array(2 * frames)
  let seed = 371
  const noise = () => (seed = (seed * 16807) % 2147483647) / 1073741824 - 1
  const add = (time: number, key: number, len: number, voice: number, gain: number, pan = 0) => {
    const frame = Math.round(time * beat * hz)
    const omega = 440 * tau * 2 ** ((key - 69) / 12)
    const dur = len * beat
    let prev = 0
    for (let i = 0; i < dur * hz; i++) {
      const t = i / hz,
        p = omega * t,
        s = Math.sin
      const n = noise(),
        airy = n - prev
      prev = n
      let value = 0
      if (voice === 0) value = (s(p) + 0.33 * s(2 * p) + 0.067 * s(3 * p)) * Math.exp(-4.1 * t)
      if (voice === 1)
        value =
          (s(p) + 0.32 * s(2.001 * p) + 0.19 * s(3.005 * p) + 0.12 * s(4 * p)) *
            Math.exp(-6.2 * t) +
          0.096 * n * Math.exp(-68 * t)
      if (voice === 2)
        value =
          s(p) * Math.exp(-7.5 * t) +
          (0.34 * s(4.023 * p) + 0.119 * s(6.02 * p)) * Math.exp(-26 * t)
      if (voice === 3)
        value =
          (s(p) + 0.28 * s(2.002 * p) + 0.17 * s(3 * p) + 0.21 * s(1.002 * p)) * Math.exp(-3.9 * t)
      if (voice === 4) value = airy * Math.exp(-48 * t)
      if (voice === 5)
        value =
          (s(2 * tau * 43 * t + 6 * (1 - Math.exp(-37 * t))) + 0.13 * airy) * Math.exp(-19 * t)
      if (voice === 6) value = (s(p) + 0.6 * s(1.57 * p) + 0.21 * n) * Math.exp(-52 * t)
      const k = 2 * ((frame + i) % frames)
      const amp = value * gain * Math.min(1, t / (voice >= 4 ? 0.0012 : 0.004), (dur - t) / 0.035)
      mix[k] += amp * (1 - pan)
      mix[k + 1] += amp * (1 + pan)
    }
  }
  const chord = [
    [38, 57, 60, 65, 69],
    [43, 59, 62, 65, 69],
    [36, 55, 59, 64, 67],
    [45, 55, 60, 64, 67],
    [41, 57, 60, 64, 67],
    [40, 56, 59, 62, 67],
    [38, 57, 60, 65, 69],
    [43, 55, 59, 62, 65],
  ]
  const melody = [
    [72, 76, 79, 76],
    [74, 71, 69, 67],
    [67, 72, 76, 74],
    [72, 69, 64, 67],
    [69, 72, 76, 79],
    [76, 71, 68, 64],
    [65, 69, 72, 76],
    [74, 71, 67, 71],
  ]
  for (let bar = 0; bar < 16; bar++) {
    const t = bar * 4,
      pos = (bar + (index ? 2 : 0)) % 8
    const [bass, ...notes] = chord[pos],
      m = melody[pos]
    const delta = index ? -3 : 0
    const b = bass + delta
    add(t, b, 1.32, 0, 0.44)
    add(t + 2.06, b + (bar % 3 === 0 ? 12 : 7), 0.71, 0, 0.3)
    if (bar % 2 === 1) add(t + 3.55, chord[(pos + 1) % 8][0] + delta - 1, 0.435, 0, 0.17)
    for (const spot of index ? [0.02, 1.55, 2.56] : [0.56, 1.55, 3.04]) {
      for (const [j, n] of notes.entries())
        add(
          t + spot + 0.014 * j,
          n + delta,
          index ? 1.74 : 0.627,
          index ? 3 : 1,
          (index ? 0.065 : 0.078) * (spot > 1 ? 0.8 : 1),
          0.12 * j - 0.21,
        )
    }
    for (let k = 0; k < 4; k++) {
      if (k % 2 === 0) add(t + k, 42, 0.33, 5, 0.126)
      if (k === 1 || k === 3) add(t + k + 0.017, 68, 0.14, 6, index ? 0.047 : 0.075, -0.22)
      add(t + k + 0.562, 0, 0.21, 4, 0.044, 0.27)
      if (bar % 4 === 3) add(t + k + 0.011, 0, 0.22, 4, 0.021, 0.22)
    }
    const rhythm =
      bar % 4 === 3
        ? [0.08, 1.03]
        : bar % 2
          ? [0.08, 0.56, 1.61]
          : bar < 8
            ? [0.061, 1.06, 1.579, 2.566]
            : [0.544, 1.037, 2.063, 3.545]
    rhythm.forEach((at, k) => {
      const note = m[bar >= 8 ? 3 - k : k] + delta
      add(t + at, note, 0.87, index ? 3 : 2, k === 0 ? 0.193 : 0.149, -0.136)
      if (bar % 4 === 2 && k === 2) add(t + at + 0.47, note + 12, 0.421, 2, 0.063, 0.226)
    })
  }
  const pcm = Buffer.alloc(mix.length * 2)
  for (let i = 0; i < mix.length; i++) {
    const tap = (seconds: number) =>
      mix[(mix.length + i - 2 * Math.round(hz * seconds)) % mix.length]
    const val = Math.tanh(
      1.31 * (mix[i] + 0.127 * tap(0.128) + 0.066 * tap(0.214) + 0.05 * tap(0.411)),
    )
    pcm.writeInt16LE(Math.round(val * 32000), i * 2)
  }
  execFileSync(
    ffmpeg,
    [
      "-v",
      "error",
      "-f",
      "s16le",
      "-ar",
      String(hz),
      "-ac",
      "2",
      "-i",
      "pipe:0",
      "-c:a",
      "libvorbis",
      "-q:a",
      "4",
      "-f",
      "ogg",
      "-y",
      "game/assets/" + key + ".score",
    ],
    { input: pcm, windowsHide: true },
  )
  console.log(key, frames / hz)
}
