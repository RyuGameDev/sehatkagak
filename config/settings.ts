import { personalities, persona } from "../shared/acting.ts"
import { scenes, variants, tags, defaultsById, catalogById } from "../shared/stories.ts"
import { z } from "zod"
import {
  ids,
  defaultPrompt,
  events,
  voices,
  type Action,
  outcomes,
  presets,
} from "../shared/catalog.ts"
const num = (min: number, max: number) => z.int().min(min).max(max)
const dec = (min: number, max: number) => z.number().min(min).max(max)
const bool = z.boolean(),
  text = z.string().trim().min(1).max(200)
const action = z.enum(ids)
const path = z
  .string()
  .max(384)
  .refine(
    (v) => !v || (/^(?:[A-Za-z]:[\\/]|\/(?!\/))[^\0\r\n]+\.wav$/i.test(v) && !v.includes("..")),
    "Gunakan path WAV absolut di server Laras",
  )
export const rule = z
  .strictObject({
    min: num(1, 1e9),
    max: num(1, 1e9).nullable(),
    event: z.enum(events),
    boost: num(0, 1000000),
    duration: num(1, 86400),
    cooldown: num(0, 86400),
    animation: action.nullable(),
    enabled: bool,
    stack: bool,
  })
  .refine((r) => r.max === null || r.max >= r.min, "Rentang koin terbalik")
const cinematic = z.strictObject({
  enabled: bool,
  intensity: dec(0, 1.5).default(1),
  idleRate: dec(0, 2).default(1),
  head: dec(0, 1.4).default(1),
  listen: bool.default(true),
  reaction: dec(0, 1.5).default(1),
  lips: dec(0, 1).default(0.5),
  crowd: num(0, 5).default(4),
  arrangement: z.enum(["DIAGONAL", "STRAIGHT"]).default("DIAGONAL"),
  barrier: z.enum(["VELVET", "TEAL"]).default("VELVET"),
  idleNPC: bool.default(true),
  theme: z.enum(["DAY", "SUNSET", "DUSK"]).default("DAY"),
  palette: z.enum(["TEAL", "WINE", "INDIGO"]).default("TEAL"),
  furniture: z.enum(["OAK", "MAHOGANY", "WALNUT"]).default("OAK"),
  keyLight: dec(0.65, 1.35).default(1),
  shadowGain: dec(0, 2).default(1),
  establish: bool.default(true),
  repeatShots: bool.default(true),
  frontWeight: num(0, 100).default(55),
  pacing: z.enum(["FAST", "BALANCED", "ENTERTAINMENT", "CUSTOM"]).default("BALANCED"),
  reveal: dec(0.75, 1.7).default(1),
  truncation: bool.default(true),
  cutJoke: num(0, 100).default(45),
  bubbleLines: num(2, 5).default(4),
  doctorLines: num(3, 4).default(4),
  patientSeconds: num(3, 35).default(16),
  bgm: bool.default(true),
  track: z.enum(["POLI", "SORE", "IMPORT"]).default("POLI"),
  seamless: bool.default(true),
  waiting: bool.default(true),
  // Older saves contain the retired background nurse toggle.
  nurse: bool.optional(),
  npcRate: num(2, 15).default(7),
  activity: dec(0, 2).default(1),
  dynamic: bool.default(true),
  closeRate: num(0, 100).default(35),
  reactionRate: num(0, 100).default(74),
  durationScale: dec(0.8, 1.35).default(1),
  doctorGain: num(0, 100).default(100),
  patientGain: num(0, 100).default(100),
  ambience: num(0, 100).default(8),
  music: num(0, 100).default(13),
  duck: num(0, 100).default(60),
  metadata: bool.default(true),
  actingDebug: bool.default(false),
  blend: dec(0.25, 0.5),
  motion: dec(0, 1.3),
  closeup: bool,
  shake: dec(0, 1),
  preset: z.enum(["STORY", "WIDE", "SHOULDER", "PORTRAIT"]),
  normal: dec(2.5, 9),
  special: dec(2.5, 15),
  rare: dec(0, 100),
  prevent: bool,
  variety: num(1, 18),
  speed: dec(0.65, 1.5),
  expression: dec(0, 1.6),
  gestures: bool,
  debug: bool,
  scenes: z
    .array(z.enum(scenes))
    .min(1)
    .refine((a) => a.includes("ConsultationRoom")),
  variants: z
    .record(
      z.enum(variants),
      z.strictObject({
        enabled: bool,
        weight: dec(0, 1000),
        cooldown: num(0, 86400),
        rarity: z.enum(["NORMAL", "RARE"]),
        max: dec(2.5, 15),
        outcomes: z.array(z.enum(outcomes)).min(1),
        tags: z.array(z.enum(tags)).max(5),
      }),
    )
    .refine(
      (v) =>
        variants.every(
          (k) =>
            v[k].max <= catalogById[k].max &&
            v[k].outcomes.every((o) => catalogById[k].outcomes.includes(o)),
        ),
      "Hasil atau durasi varian tidak cocok",
    ),
})
export const cinemaDefaults = cinematic.parse({
  enabled: true,
  blend: 0.41,
  motion: 1,
  closeup: true,
  shake: 0.16,
  preset: "STORY",
  normal: 3.55,
  special: 4.65,
  rare: 17,
  prevent: true,
  variety: 18,
  speed: 1,
  expression: 1,
  gestures: true,
  debug: false,
  scenes,
  variants: defaultsById,
})
export const schema = z.strictObject({
  cinematic: cinematic.default(() => structuredClone(cinemaDefaults)),
  game: z.strictObject({
    difficulty: z.enum(["EASY", "NORMAL", "HARD", "CUSTOM"]),
    weights: z
      .array(num(0, 100))
      .length(3)
      .refine((a) => a.reduce((x, y) => x + y, 0) === 100, "Total hasil harus 100%"),
    personality: z.preprocess(
      (v) =>
        typeof v === "string" &&
        [
          "Friendly",
          "Galak tapi lucu",
          "Sarkastik ringan",
          "Absurd",
          "Dokter capek shift malam",
          "Custom",
        ].includes(v)
          ? persona(v)
          : v,
      z.enum(personalities),
    ),
    custom: z.string().max(350),
    humor: num(0, 10),
    maxDialogue: num(85, 150),
    maxComment: num(15, 180),
    cooldown: num(0, 3600),
    entry: dec(0.5, 1.5),
    result: dec(0.5, 1.5),
    actionSpeed: dec(0.8, 1.25),
    idle: num(0, 900),
    legend: bool,
    actions: z.array(action).min(1),
    doctor: text.max(22),
    director: text.max(22),
  }),
  gifts: z.strictObject({
    rules: z.array(rule).max(40),
    maxPriority: num(1, 20),
    streak: z.enum(["FINAL", "DELTA"]),
    live: bool,
  }),
  ai: z.strictObject({
    provider: z.enum(["ollama", "mock", "openai"]),
    baseURL: z.url().max(256),
    model: text,
    temperature: dec(0, 2),
    effort: z.enum(["low", "medium", "high", "off"]),
    timeout: num(500, 90000),
    concurrency: num(1, 8),
    words: num(10, 25).default(18),
    prompt: z.string().trim().min(20).max(5000),
  }),
  tts: z.strictObject({
    provider: z.enum(["mock", "laras"]),
    style: z.enum(["auto", "normal", "expressive"]).default("auto"),
    expressive: path.default(""),
    baseURL: z.url().max(256),
    doctor: z.enum(voices.slice(0, 2)),
    patient: z.enum(["auto", "patient_male", "patient_female"]),
    registry: z.record(z.enum(voices), z.strictObject({ path, version: num(1, 9999) })),
    takes: num(1, 3),
    volume: num(0, 100),
    sfx: num(0, 100),
    timeout: num(500, 120000),
    concurrency: num(1, 4),
    failure: z.enum(["subtitle", "skip", "mock"]),
    cacheMB: num(16, 2048),
    ttlHours: num(1, 720),
  }),
  perf: z.strictObject({
    quality: z.enum(["ULTRA_LOW", "LOW", "BALANCED", "HIGH"]),
    width: z.enum(["320", "360", "480", "540", "720"]),
    output: z.enum(["540", "720", "1080"]),
    fps: num(15, 30),
    scale: dec(0.6, 1.5),
    shadows: bool,
    visible: num(2, 4),
    prefetch: num(1, 12),
    workers: num(1, 8),
  }),
  stream: z.strictObject({
    url: z
      .string()
      .max(320)
      .refine(
        (v) => !v || /^rtmps?:\/\/[\w.-]+(:\d+)?(\/[\w.-]+)*\/?$/.test(v),
        "URL RTMP tanpa key",
      ),
    bitrate: num(400, 12000),
    audio: num(48, 320),
    fps: num(15, 30),
    preset: z.enum(["ultrafast", "superfast", "veryfast", "faster", "fast"]),
    keyframe: num(1, 10),
    reconnect: bool,
  }),
})
export type Config = z.infer<typeof schema>
export function defaults(env: NodeJS.ProcessEnv = {}): Config {
  const mins = [1, 10, 30, 50, 100, 200, 500, 1000]
  const fx: (Action | null)[] = [
    null,
    null,
    "VIP_TREATMENT",
    "XRAY",
    "AMBULANCE",
    "GIANT_INJECTION",
    "DIRECTOR_CALL",
    "VIP_TREATMENT",
  ]
  return schema.parse({
    game: {
      difficulty: "NORMAL",
      weights: [50, 30, 20],
      personality: "NORMAL_BIMO",
      custom: "",
      humor: 7,
      maxDialogue: 130,
      maxComment: 150,
      cooldown: 30,
      entry: 1.12,
      result: 0.71,
      actionSpeed: 1,
      idle: 55,
      legend: false,
      actions: ids,
      doctor: "Bimo",
      director: "Pak Bos",
    },
    gifts: {
      rules: events.map((event, i) => ({
        min: mins[i],
        max: mins[i + 1] ? mins[i + 1] - 1 : null,
        event,
        boost: i ? 1000000 : 1,
        duration: i >= 6 ? 300 : 4,
        cooldown: 0,
        animation: fx[i],
        enabled: true,
        stack: false,
      })),
      maxPriority: 2,
      streak: "FINAL",
      live: false,
    },
    ai: {
      provider: "ollama",
      baseURL: env.OLLAMA_BASE_URL || "https://ollama.com",
      model: env.OLLAMA_MODEL || "gpt-oss:120b",
      effort: "low",
      temperature: 0.74,
      timeout: Number(env.AI_TIMEOUT_MS || 15000),
      concurrency: 2,
      prompt: defaultPrompt,
    },
    tts: {
      provider: "mock",
      baseURL: env.LARAS_URL || "http://127.0.0.1:8080",
      doctor: "doctor_male",
      patient: "auto",
      registry: Object.fromEntries(voices.map((k) => [k, { path: "", version: 1 }])),
      takes: 1,
      volume: 88,
      sfx: 54,
      timeout: 30000,
      concurrency: 1,
      failure: "subtitle",
      cacheMB: 256,
      ttlHours: 72,
    },
    perf: {
      quality: "LOW",
      width: "360",
      output: "720",
      fps: 25,
      scale: 1,
      shadows: false,
      visible: 4,
      prefetch: 3,
      workers: 3,
    },
    stream: {
      url: "",
      bitrate: 2500,
      audio: 128,
      fps: 25,
      preset: "ultrafast",
      keyframe: 2,
      reconnect: true,
    },
  })
}
export function sample(g: Config["game"], n = Math.random()) {
  const w = g.difficulty === "CUSTOM" ? g.weights : presets[g.difficulty]
  return outcomes[n * 100 < w[0] ? 0 : n * 100 < w[0] + w[1] ? 1 : 2]
}
export function compatible(a: Action, outcome: string) {
  return !(
    {
      AMBULANCE: outcome !== "DIRUJUK",
      HOSPITAL_BED: outcome !== "RAWAT_INAP",
      NORMAL_MEDICINE: outcome !== "SEMBUH",
      DOCTOR_GIVE_UP: outcome === "SEMBUH",
    } as Record<string, boolean>
  )[a]
}
