import { importMusic } from "./music.ts"
import { beatDuration } from "../../shared/pacing.ts"
import { cues, gestureIds, faces, behaviors } from "../../shared/acting.ts"
import { useState } from "react"
import {
  Clapperboard,
  Play,
  Film,
  Camera,
  Armchair,
  Save,
  MonitorPlay,
  Square,
  SlidersHorizontal,
} from "lucide-react"
import { Card, type Props } from "./ui.tsx"
import { Preview } from "./operations.tsx"
import {
  scenes,
  variants,
  catalogById,
  avatarNames,
  shots,
  tags,
  type Variant,
} from "../../shared/stories.ts"
import { actions, ids, type Action } from "../../shared/catalog.ts"

const locations = [
  "Ruang periksa",
  "Koridor",
  "Halaman RS",
  "Lift VIP",
  "Rontgen",
  "Ruang tindakan",
  "Rawat inap",
]
const locationName = (id: string) => locations[scenes.indexOf(id as any)] || id
export function Cinema({ s, cfg, call }: Props) {
  const [config, set] = useState(() => structuredClone(cfg.config))
  const [dirty, mark] = useState(false)
  const [variant, pick] = useState<Variant>("GOLD_CHAIR")
  const [avatarSeed, dress] = useState(3)
  const [scene, locate] = useState<string>("VIPEntrance")
  const [debug, guides] = useState(false)
  const [shot, angle] = useState<string>("OVER_SHOULDER_DOCTOR")
  const [pickers, changeTest] = useState<Record<string, string>>({
    gesture: "ADJUST_GLASSES",
    expression: "smug",
    npc: "READ_FORM",
  })
  const [tab, select] = useState(0)
  const [cue, selectCue] = useState<string>(cues[0])
  const [musicInfo, report] = useState("")
  const [available, imported] = useState(!!cfg.importedMusic)
  const [busy, lock] = useState(false)
  const f = config.cinematic,
    story = catalogById[variant],
    v = f.variants[variant],
    action = story.action
  const related = (a: Action) => variants.filter((id) => catalogById[id].action === a)
  function choose(id: Variant) {
    pick(id)
    locate(catalogById[id].scene)
  }
  function put(obj: any, k: string, val: any) {
    obj[k] = val
    set({ ...config })
    mark(true)
  }
  async function save() {
    lock(true)
    try {
      const ok = await call("config", { config }, "Pengaturan sinematik disimpan")
      if (ok) mark(false)
      return !!ok
    } finally {
      lock(false)
    }
  }
  const play = async (mode: string) => {
    if (dirty && !(await save())) return
    await call("preview", {
      variant,
      avatarSeed,
      debug,
      scene: mode === "camera" ? "ConsultationRoom" : scene,
      shot,
      mode,
      selection: pickers[mode],
    })
  }
  const enabled = s.game && s.sim && s.stream === "Off" && !busy
  const toggle = (obj: any, key: string, label: string) => (
    <label className="check" key={key}>
      <input type="checkbox" checked={obj[key]} onChange={(e) => put(obj, key, e.target.checked)} />
      {label}
    </label>
  )
  const num = (obj: any, key: string, label: string, min: number, max: number, step = 1) => (
    <label key={key}>
      {label}
      <div className="cin-range">
        <input
          type="range"
          min={min}
          max={max}
          step={step}
          value={obj[key]}
          onChange={(e) => put(obj, key, +e.target.value)}
        />
        <output>{obj[key]}</output>
      </div>
    </label>
  )
  const many = (obj: any, key: string, choices: readonly string[], title = (s: string) => s) => (
    <div className="cin-options">
      {choices.map((id) => (
        <label key={id} className="check">
          <input
            type="checkbox"
            disabled={
              id === "ConsultationRoom" ||
              (obj[key].length === 1 && obj[key].includes(id) && key !== "tags")
            }
            checked={obj[key].includes(id)}
            onChange={(e) =>
              put(
                obj,
                key,
                e.target.checked
                  ? [...obj[key], id]
                  : obj[key].filter((item: string) => item !== id),
              )
            }
          />
          {title(id)}
        </label>
      ))}
    </div>
  )
  const last = s.history?.used?.[variant]
  const duration = beatDuration(config, variant)
  const menu = (key: string, label: string, options: Record<string, string>) => (
    <label>
      {label}
      <select
        value={f[key as keyof typeof f] as string}
        onChange={(e) => put(f, key, e.target.value)}
      >
        {Object.entries(options).map(([k, v]) => (
          <option key={k} value={k}>
            {v}
          </option>
        ))}
      </select>
    </label>
  )
  const pacing = menu("pacing", "Tempo cerita", {
    FAST: "Cepat",
    BALANCED: "Seimbang",
    ENTERTAINMENT: "Hiburan",
    CUSTOM: "Kustom",
  })
  async function upload(file: File) {
    lock(true)
    report("Mengolah audio…")
    try {
      const seconds = await importMusic(file)
      imported(true)
      put(f, "track", "IMPORT")
      report("Trek tersimpan · " + seconds.toFixed(1) + " detik. Simpan untuk menerapkan pilihan.")
    } catch (e) {
      report(e instanceof Error && e.name === "Error" ? e.message : "Format audio tidak didukung.")
    } finally {
      lock(false)
    }
  }
  return (
    <>
      <div className="save">
        <span>
          {dirty
            ? "Ada perubahan. Putar untuk menyimpan dan menguji."
            : "Preferensi studio tersimpan di server lokal."}
        </span>
        <button disabled={!dirty || busy} onClick={save} className="primary">
          <Save />
          Simpan
        </button>
      </div>
      <div className="cinema">
        <div className="cin-monitor">
          <Preview s={s} fast />
          <div className="cin-readout">
            <b>
              {s.rehearsal ? "PRATINJAU" : s.active ? "EPISODE" : "SIAGA"} ·{" "}
              {locationName(s.scene || "—")}
            </b>
            <p>
              {s.camera?.replaceAll("_", " ")} {s.beat && " / " + s.beat}
            </p>
            <div>
              <span>{s.fps || 0} FPS</span>
              <span>{s.frameMs?.toFixed(1)} ms</span>
              <span>{s.sceneMs?.toFixed(1) || "–"} ms pindah</span>
            </div>
            <p>
              {s.prepared || 0} visual siap · {s.ready} paket siap · {s.draws || 0} draw call
            </p>
          </div>
        </div>
        <div className="cin-controls">
          <Card
            title="Pratinjau adegan"
            icon={<Clapperboard />}
            tools={<span className="badge mint">{duration.toFixed(2)} dtk</span>}
          >
            <div className="formgrid">
              <label>
                Tindakan
                <select
                  value={action}
                  onChange={(e) => choose(related(e.target.value as Action)[0])}
                >
                  {ids.map((id) => (
                    <option key={id} value={id}>
                      {actions[id][1]}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Varian akhir
                <select value={variant} onChange={(e) => choose(e.target.value as Variant)}>
                  {related(action).map((id) => (
                    <option value={id} key={id}>
                      {catalogById[id].label}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Avatar pasien
                <select value={avatarSeed} onChange={(e) => dress(+e.target.value)}>
                  {avatarNames.map((name, i) => (
                    <option key={name} value={i}>
                      {String(i + 1).padStart(2, "0")} · {name}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Lokasi untuk inspeksi
                <select value={scene} onChange={(e) => locate(e.target.value)}>
                  {scenes.map((id, i) => (
                    <option key={id} value={id}>
                      {locations[i]}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Transisi dari ruang periksa
                <select value={shot} onChange={(e) => angle(e.target.value)}>
                  {shots.map((id) => (
                    <option value={id} key={id}>
                      {id.replaceAll("_", " ")}
                    </option>
                  ))}
                </select>
              </label>
              <label className="check">
                <input type="checkbox" checked={debug} onChange={(e) => guides(e.target.checked)} />
                Tampilkan anchor saat uji
              </label>
            </div>
            <div className="cin-cue">
              <b>
                {story.action === "XRAY" ? "Ruang periksa → " : ""}
                {locationName(story.scene)}
                {story.notes ? " → " + locationName(story.notes) : ""}
              </b>
              <p>
                <strong>Pasien</strong> · {story.complaint}
              </p>
              {story.call && (
                <p>
                  <strong>Bimo di telepon</strong> · {story.call}
                </p>
              )}
              <p>
                <strong>dr. Bimo</strong> · {story.cue}
              </p>
              <p>
                <strong>Diagnosis</strong> · {story.diagnosis}
              </p>
            </div>
            <div className="cin-buttons">
              <button className="primary" disabled={!enabled} onClick={() => play("story")}>
                <Play />
                {s.rehearsal ? "Putar ulang" : "Putar adegan"}
              </button>
              <button disabled={!enabled} onClick={() => play("seat")}>
                <Armchair />
                Uji duduk
              </button>
              <button disabled={!enabled} onClick={() => play("camera")}>
                <Camera />
                Uji kamera
              </button>
              <button disabled={!enabled} onClick={() => play("location")}>
                <MonitorPlay />
                Lihat lokasi
              </button>
              {s.rehearsal && (
                <button onClick={() => call("previewStop")}>
                  <Square />
                  Akhiri uji
                </button>
              )}
            </div>
            <p>
              {enabled
                ? "Uji menghentikan sementara gambar dan audio simulasi. Urutan pasien tetap sama."
                : "Buka Godot dalam mode simulasi dan hentikan perekaman untuk menguji."}
            </p>
          </Card>
          <Card title="Pengaturan sinematik" icon={<SlidersHorizontal />}>
            <div className="cin-buttons">
              {[
                "Kamera",
                "Cerita",
                "Karakter",
                "Varian",
                "Lokasi & aksi",
                "Ruang tunggu",
                "Suara",
                "Uji akting",
                "Tampilan",
                "Dialog",
              ].map((v, i) => (
                <button key={v} className={i === tab ? "active" : ""} onClick={() => select(i)}>
                  {v}
                </button>
              ))}
            </div>
            <div className="formgrid">
              {tab === 0 && (
                <>
                  {toggle(f, "enabled", "Kamera sinematik")}
                  {toggle(f, "dynamic", "Pilih sudut sesuai dialog")}
                  {toggle(f, "establish", "Buka dari belakang antrean")}
                  {toggle(f, "repeatShots", "Hindari sudut berulang")}
                  {num(f, "frontWeight", "Bobot frontal (%)", 0, 100)}
                  {num(f, "closeRate", "Frekuensi close-up (%)", 0, 100)}
                  {num(f, "reactionRate", "Peluang ekspresi pasien (%)", 0, 100)}
                  {toggle(f, "closeup", "Close-up dinamis")}
                  <label>
                    Preset kamera
                    <select value={f.preset} onChange={(e) => put(f, "preset", e.target.value)}>
                      {["STORY", "WIDE", "SHOULDER", "PORTRAIT"].map((id) => (
                        <option key={id}>{id}</option>
                      ))}
                    </select>
                  </label>
                  {num(f, "blend", "Transisi (detik)", 0.25, 0.5, 0.01)}
                  {num(f, "motion", "Intensitas gerak", 0, 1.3, 0.05)}
                  {num(f, "shake", "Getaran komedi", 0, 1, 0.01)}
                </>
              )}
              {tab === 1 && (
                <>
                  {num(f, "durationScale", "Pengali durasi", 0.8, 1.35, 0.05)}
                  {pacing}
                  {f.pacing === "CUSTOM" && (
                    <>
                      {num(f, "normal", "Normal (detik)", 2.5, 9, 0.05)}
                      {num(f, "special", "Spesial (detik)", 2.5, 15, 0.05)}
                    </>
                  )}
                  {num(f, "rare", "Peluang langka (%)", 0, 100)}
                  {toggle(f, "prevent", "Cegah pengulangan")}
                  <p className="full">
                    AI memilih adegan dari konteks keluhan. Bobot dan peluang langka membantu
                    saat beberapa adegan sama cocok. Nilai nol menonaktifkan pilihan itu.
                    Mode Mock memakai undian.
                  </p>
                </>
              )}
              {tab === 2 && (
                <>
                  {num(f, "variety", "Kombinasi avatar", 1, 18)}
                  {num(f, "speed", "Kecepatan animasi", 0.65, 1.5, 0.05)}
                  {num(f, "intensity", "Intensitas gestur", 0, 1.5, 0.05)}
                  {num(f, "idleRate", "Frekuensi saat siaga", 0, 2, 0.05)}
                  {num(f, "head", "Gerakan kepala", 0, 1.4, 0.05)}
                  {num(f, "reaction", "Reaksi pasien", 0, 1.5, 0.05)}
                  {num(f, "lips", "Penghalusan gerak bibir", 0, 1, 0.05)}
                  {toggle(f, "listen", "Reaksi saat mendengar")}
                  {num(f, "expression", "Intensitas ekspresi", 0, 1.6, 0.05)}
                  {num(config.perf, "visible", "Batas karakter", 2, 4)}
                  {toggle(f, "gestures", "Gestur percakapan")}
                  {toggle(f, "debug", "Debug anchor di game")}
                </>
              )}
              {tab === 3 && (
                <>
                  <div className="full">
                    <b>{variant.replaceAll("_", " ")}</b>
                    <p>
                      {last
                        ? "Terakhir diputar " + new Date(last).toLocaleString("id-ID")
                        : "Belum diputar dalam antrean"}
                    </p>
                  </div>
                  {toggle(v, "enabled", "Aktif di antrean")}
                  <label>
                    Kelangkaan
                    <select value={v.rarity} onChange={(e) => put(v, "rarity", e.target.value)}>
                      <option>NORMAL</option>
                      <option>RARE</option>
                    </select>
                  </label>
                  {num(v, "weight", "Bobot relatif", 0, 100)}
                  {num(v, "max", "Durasi maksimum (detik)", 2.5, story.max, 0.05)}
                  {num(v, "cooldown", "Jeda pemutaran (detik)", 0, 600)}
                  <div className="full">Hasil yang sesuai{many(v, "outcomes", story.outcomes)}</div>
                  <div className="full">
                    Tag keluhan · kosong untuk semua{many(v, "tags", tags)}
                  </div>
                </>
              )}
              {tab === 5 && (
                <>
                  {toggle(f, "waiting", "Tampilkan pasien berikutnya")}
                  {num(f, "crowd", "Kapasitas antrean", 0, 5)}
                  {menu("arrangement", "Susunan antrean", {
                    DIAGONAL: "Diagonal",
                    STRAIGHT: "Lurus",
                  })}
                  {menu("barrier", "Pembatas", {
                    VELVET: "Merah & emas",
                    TEAL: "Toska & kuningan",
                  })}
                  {toggle(f, "idleNPC", "Napas dan kedipan antrean")}
                  {num(f, "npcRate", "Pembaruan per detik", 2, 15)}
                  {num(f, "activity", "Tempo gerak halus", 0, 2, 0.1)}
                  <p className="full">Pergantian avatar mengikuti transisi pasien berikutnya.</p>
                </>
              )}
              {tab === 6 && (
                <>
                  {toggle(f, "bgm", "Musik latar")}
                  {toggle(f, "seamless", "Ulang tanpa jeda")}
                  {menu("track", "Trek musik", {
                    POLI: "Poli Pagi",
                    SORE: "Jaga Sore",
                    ...(available ? { IMPORT: "Musik impor" } : {}),
                  })}
                  <label>
                    Impor audio · 1–120 dtk
                    <input
                      type="file"
                      accept="audio/*"
                      disabled={busy}
                      onChange={(e) => {
                        const file = e.target.files?.[0]
                        e.target.value = ""
                        if (file) void upload(file)
                      }}
                    />
                  </label>
                  <p className="full" role="status">
                    {musicInfo ||
                      "Gunakan musik berlisensi untuk siaran. Impor mengganti trek lokal sebelumnya."}
                  </p>
                  {num(f, "doctorGain", "Suara dokter (%)", 0, 100)}
                  {num(f, "patientGain", "Suara pasien (%)", 0, 100)}
                  {num(config.tts, "sfx", "Efek suara (%)", 0, 100)}
                  {num(f, "ambience", "Suasana RS (%)", 0, 100)}
                  {num(f, "music", "Musik (%)", 0, 100)}
                  {num(f, "duck", "Redam saat bicara (%)", 0, 100)}
                  <label>
                    Efek untuk diuji
                    <select value={cue} onChange={(e) => selectCue(e.target.value)}>
                      {cues.map((key) => (
                        <option key={key} value={key}>
                          {key.replaceAll("_", " ")}
                        </option>
                      ))}
                    </select>
                  </label>
                  <div className="cin-buttons">
                    <button
                      disabled={!enabled}
                      onClick={async () => {
                        if (!dirty || (await save())) await call("sfx", { id: cue })
                      }}
                    >
                      <Play />
                      Uji efek
                    </button>
                  </div>
                  <p className="full">
                    Volume dialog utama {config.tts.volume}%. Sintesis {s.speech?.rendered || 0}{" "}
                    klip · RTF {s.speech?.rtf?.toFixed(3) || "—"} · Cache {s.cache}%.
                  </p>
                </>
              )}
              {tab === 8 && (
                <>
                  {menu("theme", "Cahaya", { DAY: "Pagi", SUNSET: "Senja", DUSK: "Petang" })}
                  {menu("palette", "Warna ruang periksa", {
                    TEAL: "Teal laut",
                    WINE: "Anggur",
                    INDIGO: "Nila",
                  })}
                  {menu("furniture", "Kayu meja", {
                    OAK: "Ek madu",
                    MAHOGANY: "Mahoni",
                    WALNUT: "Walnut",
                  })}
                  {num(f, "keyLight", "Intensitas cahaya", 0.65, 1.35, 0.05)}
                  {num(f, "shadowGain", "Kepekatan bayangan", 0, 2, 0.05)}
                </>
              )}
              {tab === 9 && (
                <>
                  {pacing}
                  {toggle(f, "truncation", "Potong komentar panjang")}
                  {num(config.game, "maxComment", "Batas karakter pasien", 15, 180)}
                  {num(f, "bubbleLines", "Baris balon pasien", 2, 5)}
                  {num(f, "patientSeconds", "Maks. suara pasien (detik)", 3, 35)}
                  {num(f, "cutJoke", "Lelucon potongan (%)", 0, 100)}
                  {num(f, "doctorLines", "Baris balon dokter", 3, 4)}
                  {num(config.game, "maxDialogue", "Batas karakter dokter", 85, 150)}
                  {num(config.ai, "words", "Batas kata dokter", 10, 25)}
                  {num(f, "reveal", "Kecepatan teks", 0.75, 1.7, 0.05)}
                  <p className="full">
                    Jika pemotongan mati, komentar yang terlalu panjang ditolak. Audio yang sedang
                    diputar tetap selesai.
                  </p>
                </>
              )}
              {tab === 7 && (
                <>
                  {Object.entries({ gesture: gestureIds, expression: faces, npc: behaviors }).map(
                    ([key, items], i) => (
                      <div key={key}>
                        <label>
                          {["Gestur dokter", "Ekspresi wajah", "Pasien menunggu"][i]}
                          <select
                            value={pickers[key]}
                            onChange={(event) =>
                              changeTest({ ...pickers, [key]: event.target.value })
                            }
                          >
                            {items.map((item) => (
                              <option key={item} value={item}>
                                {item.replaceAll("_", " ")}
                              </option>
                            ))}
                          </select>
                        </label>
                        <div className="cin-buttons">
                          <button disabled={!enabled} onClick={() => play(key)}>
                            <Play />
                            {["Uji gestur", "Uji ekspresi", "Uji NPC"][i]}
                          </button>
                        </div>
                      </div>
                    ),
                  )}
                  {toggle(f, "actingDebug", "Debug animasi saat dialog")}
                  <p className="full">
                    {s.fps} FPS · {s.frameMs?.toFixed(1)} ms/frame · {s.dropped || 0} frame
                    terlambat · {Math.round(s.gameMemory / 1048576)} MiB Godot ·{" "}
                    {Math.round(s.rss / 1048576)} MiB Node · CPU host {s.cpu}%
                  </p>
                </>
              )}
              {tab === 4 && (
                <>
                  <div className="full">Lokasi aktif{many(f, "scenes", scenes, locationName)}</div>
                  <div className="full">
                    Tindakan aktif
                    {many(config.game, "actions", ids, (id) => actions[id as Action][1])}
                  </div>
                </>
              )}
            </div>
          </Card>
        </div>
      </div>
    </>
  )
}
