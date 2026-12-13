import create from "@echogarden/espeak-ng-emscripten"
import { parentPort } from "node:worker_threads"
const module = await create()
const speaker = new module.eSpeakNGWorker()
parentPort.on("message", ({ text, id }) => {
  const female = id.endsWith("female") || id === "nurse"
  const data = []
  if (speaker.set_voice(female ? "id+f3" : "id") !== 0) speaker.set_voice("id")
  speaker.set_rate(id.startsWith("doctor") ? 182 : 173)
  speaker.set_pitch(female ? 63 : id.startsWith("doctor") ? 40 : 56)
  speaker.synthesize(text, (a) => {
    data.push(Buffer.from(a.buffer, a.byteOffset, a.byteLength))
    return false
  })
  parentPort.postMessage({ pcm: Buffer.concat(data), rate: speaker.get_samplerate() })
})
