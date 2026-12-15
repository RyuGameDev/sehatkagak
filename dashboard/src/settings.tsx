import { personalities } from "../../shared/acting.ts"
import { useEffect, useState, type ReactNode } from "react"
import {
  Save,
  Plus,
  Trash2,
  AudioLines,
  Gift,
  TestTube2,
  RotateCcw,
  Play,
  Settings2,
} from "lucide-react"
import { Card, api, media, clock, type Props } from "./ui.tsx"
import {
  actions,
  ids,
  events,
  voices,
  presets,
  profiles,
  samples,
  outcomes,
} from "../../shared/catalog.ts"
export function Settings({ page, s, cfg, call }: Props & { page: number }) {
  const [c, set] = useState<any>(() => structuredClone(cfg.config)),
    [keys, secret] = useState<any>({}),
    [dirty, change] = useState(false)
  const [comparisons, compare] = useState<any[]>([])
  useEffect(
    () => () => {
      for (const item of comparisons) URL.revokeObjectURL(item.src)
    },
    [comparisons],
  )
  const [sample, text] = useState(samples[1]),
    [test, out] = useState<any>(),
    [outcome, setOutcome] = useState("SEMBUH"),
    [voice, pick] = useState("doctor_male"),
    [audio, src] = useState("")
  const [coins, coin] = useState(30),
    [repeat, times] = useState(1),
    [target, who] = useState(0),
    [history, ledger] = useState<any[]>([]),
    [patients, list] = useState<any[]>([])
  const [busy, wait] = useState(false)
  useEffect(() => {
    if (page === 2) {
      api("gifts")
        .then(ledger)
        .catch(() => {})
      api("queue")
        .then((r) => list(r.items))
        .catch(() => {})
    }
  }, [page, s.version])
  useEffect(
    () => () => {
      if (audio) URL.revokeObjectURL(audio)
    },
    [audio],
  )
  const { game: g, ai, tts, perf, stream, gifts } = c
  function put(obj: any, k: string, v: any) {
    obj[k] = v
    set({ ...c })
    change(true)
  }
  function field(obj: any, k: string, label: string, options?: readonly any[], number = false) {
    const v = obj[k]
    const modify = (val: any) => put(obj, k, typeof v === "number" || number ? Number(val) : val)
    if (typeof v === "boolean")
      return (
        <label className="check" key={k}>
          <input type="checkbox" checked={v} onChange={(e) => modify(e.target.checked)} />
          {label}
        </label>
      )
    return (
      <label key={k}>
        {label}
        {options ? (
          <select value={v} onChange={(e) => modify(e.target.value)}>
            {options.map((o) => (
              <option value={o} key={o}>
                {o}
              </option>
            ))}
          </select>
        ) : (
          <input
            value={v}
            type={typeof v === "number" ? "number" : "text"}
            step="any"
            onChange={(e) => modify(e.target.value)}
          />
        )}
      </label>
    )
  }
  function keyInput(k: string, label: string) {
    return (
      <label>
        {label}
        <input
          type="password"
          value={keys[k] ?? ""}
          autoComplete="new-password"
          onChange={(e) => {
            secret({ ...keys, [k]: e.target.value })
            change(true)
          }}
          placeholder={cfg.keys[k] ? "Tersimpan · ketik untuk mengganti" : "Belum diisi"}
        />
        {cfg.keys[k] && (
          <button
            className="link"
            onClick={() => {
              secret({ ...keys, [k]: "" })
              change(true)
            }}
          >
            {keys[k] === "" ? "Dihapus saat simpan" : "Hapus kunci"}
          </button>
        )}
      </label>
    )
  }
  const box = (title: string, children: ReactNode, tools?: ReactNode) => (
    <Card title={title} tools={tools}>
      <div className="formgrid">{children}</div>
    </Card>
  )
  async function save() {
    wait(true)
    const r = await call("config", { config: c, keys }, "Pengaturan disimpan")
    if (r) {
      set(structuredClone(r.config))
      secret({})
      change(false)
    }
    wait(false)
    return !!r
  }
  async function run() {
    if (dirty && !(await save())) return
    wait(true)
    out(null)
    src("")
    const r =
      page === 4
        ? await call("testAI", { text: sample, outcome })
        : await call("testTTS", { text: sample, voice })
    if (r) {
      out(r)
      if (r.clip)
        try {
          src(await media("audio/" + r.clip.key))
        } catch {
          out(null)
        }
    }
    wait(false)
  }
  async function benchmarkTakes() {
    if (dirty && !(await save())) return
    wait(true)
    const results = []
    try {
      for (const n of [1, 2, 3]) {
        const r = await call("testTTS", { text: sample, voice, takes: n })
        if (!r) break
        results.push({ ...r, src: await media("audio/" + r.clip.key) })
      }
    } finally {
      compare(results)
      wait(false)
    }
  }
  const providerLabel =
    test?.mock || test?.clip?.mock ? "Mock" : test?.sceneSource === "ollama" ? "Ollama" : "OpenAI"
  const panel = (
    <Card
      title="Uji provider"
      icon={<TestTube2 />}
      tools={
        page === 5 && (
          <button onClick={() => call("healthTTS", {}, "Provider suara merespons")}>
            Cek koneksi
          </button>
        )
      }
    >
      <div className="stack">
        {page === 5 && (
          <label>
            Profil suara
            <select value={voice} onChange={(e) => pick(e.target.value)}>
              {voices.map((k) => (
                <option key={k}>{k}</option>
              ))}
            </select>
          </label>
        )}
        {page === 4 && (
          <label>
            Status untuk tes
            <select
              value={outcome}
              onChange={(e) => {
                setOutcome(e.target.value)
                out(null)
              }}
              disabled={busy}
            >
              {outcomes.map((value) => (
                <option key={value} value={value}>
                  {value.replaceAll("_", " ")}
                </option>
              ))}
            </select>
          </label>
        )}
        <label>
          Teks uji
          <textarea
            rows={2}
            value={sample}
            onChange={(e) => {
              text(e.target.value)
              out(null)
            }}
            disabled={busy}
          />
        </label>
        <button className="primary" disabled={busy} onClick={run}>
          <Play />
          {busy ? "Memproses…" : dirty ? "Simpan & uji" : "Jalankan tes"}
        </button>
        {page === 5 && (
          <button disabled={busy} onClick={benchmarkTakes}>
            {dirty ? "Simpan & bandingkan" : "Bandingkan"} takes 1–3
          </button>
        )}
        {comparisons.map((r) => (
          <div className="test" key={r.takes}>
            <b>
              Takes {r.takes} · {r.ms} ms · {r.clip.duration.toFixed(2)} detik{" "}
              {r.clip.mock ? "· Mock" : ""} {r.clip.cached ? "· Cache" : ""}
            </b>
            <p />
            <audio controls src={r.src} />
          </div>
        ))}
        {test && (
          <div className="test">
            <b>
              {(page === 4 || test.clip?.mock) && providerLabel + " · "}
              {test.ms} ms
            </b>
            {page === 4 ? (
              <>
                <p>
                  <b>{test.isGeneral ? "Adegan umum" : "Adegan"}</b> · {test.sceneLabel}{" "}
                  {test.variant && "(" + test.variant + ")"}
                </p>
                <p>
                  {test.outcome.replaceAll("_", " ")} · {test.emotion} · {test.action}
                </p>
                <p>
                  <b>Pasien</b> · {test.displayedComment}
                </p>
                <p>
                  <b>dr. Bimo</b> · {test.dialogue}
                </p>
                <p>
                  <b>Diagnosis di kartu</b> · {test.diagnosisLabel}
                </p>
                {test.acting && (
                  <div>
                    <p>Perkiraan gestur sebelum sintesis suara</p>
                    {test.acting.speak.map((g: any) => (
                      <p key={g.at}>
                        {g.at.toFixed(2)} dtk · {g.id.replaceAll("_", " ")} ·{" "}
                        {Math.round(g.intensity * 100)}%
                      </p>
                    ))}
                    <p>
                      Reaksi pasien {test.acting.reaction} ·{" "}
                      {test.acting.doctor.map((k: any) => k.shot).join(" → ")}
                    </p>
                  </div>
                )}
              </>
            ) : (
              <p>{test.clip.duration.toFixed(2)} detik</p>
            )}
            {audio && <audio controls src={audio} />}
          </div>
        )}
      </div>
    </Card>
  )
  return (
    <>
      <div className="save">
        <span>{dirty ? "Ada perubahan belum disimpan" : "Konfigurasi tersimpan"}</span>
        <div className="tools">
          <button
            disabled={!dirty || busy}
            onClick={() => {
              change(false)
              secret({})
              set(structuredClone(cfg.config))
            }}
          >
            <RotateCcw />
            Batal
          </button>
          <button disabled={!dirty || busy} className="primary" onClick={save}>
            <Save />
            Simpan
          </button>
        </div>
      </div>
      {page === 2 && (
        <>
          <Card title="Simulator gift" icon={<Gift />}>
            <div className="formgrid">
              <label>
                Pasien simulasi
                <select value={target} onChange={(e) => who(Number(e.target.value))}>
                  <option value={0}>Pilih dari antrean</option>
                  {[...(s.active ? [s.active] : []), ...patients].map((p: any) => (
                    <option key={p.id} value={p.id}>
                      #{p.id} @{p.username}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Koin per gift
                <input
                  type="number"
                  min="1"
                  value={coins}
                  onChange={(e) => coin(+e.target.value)}
                />
              </label>
              <label>
                Streak (1–100)
                <input
                  type="number"
                  min="1"
                  max="100"
                  value={repeat}
                  onChange={(e) => times(+e.target.value)}
                />
              </label>
              <button
                className="primary"
                disabled={!target || dirty}
                onClick={() =>
                  call("gift", { id: target, coins, repeat }, "Gift simulasi diproses")
                }
              >
                <Gift />
                Uji {coins * repeat} koin
              </button>
            </div>
            <p>Hanya untuk antrean dan hiburan virtual. Simpan aturan sebelum menguji.</p>
            <div className="tools">
              {gifts.rules.map((r: any, i: number) => (
                <button
                  key={i}
                  onClick={() => {
                    coin(r.min)
                    times(1)
                  }}
                >
                  {r.min} · {r.event}
                </button>
              ))}
            </div>
          </Card>
          {box(
            "Penjadwalan",
            <>
              {field(gifts, "maxPriority", "Batas prioritas beruntun")}
              {field(gifts, "streak", "Perhitungan streak", ["FINAL", "DELTA"])}
              {cfg.reviewed ? (
                field(gifts, "live", "Izinkan gift TikTok LIVE")
              ) : (
                <p>Gift live terkunci hingga peninjauan aturan platform.</p>
              )}
            </>,
          )}
          <Card
            title="Aturan gift"
            tools={
              <button
                onClick={() =>
                  put(gifts, "rules", [
                    ...gifts.rules,
                    {
                      min: 1,
                      max: null,
                      event: "BOOST",
                      enabled: false,
                      animation: null,
                      duration: 3,
                      boost: 1,
                      cooldown: 0,
                      stack: false,
                    },
                  ])
                }
              >
                <Plus />
                Aturan
              </button>
            }
          >
            <p>
              Tier aktif dengan minimum tertinggi dipilih. Durasi dalam detik juga mengatur masa
              jabatan dokter dan direktur. BOOST mengalikan posisi dengan koin.
            </p>
            {gifts.rules.map((r: any, i: number) => (
              <details key={i}>
                <summary>
                  {r.min} – {r.max ?? "∞"} koin <b>{r.event}</b> ·{" "}
                  {r.enabled ? "Aktif" : "Nonaktif"}
                </summary>
                <div className="formgrid">
                  {field(r, "min", "Minimum")}
                  <label>
                    Maksimum, kosong tanpa batas
                    <input
                      type="number"
                      value={r.max ?? ""}
                      onChange={(e) =>
                        put(r, "max", e.target.value === "" ? null : +e.target.value)
                      }
                    />
                  </label>
                  {field(r, "event", "Event", events)}
                  {field(r, "boost", "Maju posisi")}
                  {field(r, "duration", "Durasi (dtk)")}
                  {field(r, "cooldown", "Cooldown (dtk)")}
                  <label>
                    Animasi
                    <select
                      value={r.animation || ""}
                      onChange={(e) => put(r, "animation", e.target.value || null)}
                    >
                      <option value="">Ikuti episode</option>
                      {ids.map((id) => (
                        <option key={id} value={id}>
                          {actions[id][1]}
                        </option>
                      ))}
                    </select>
                  </label>
                  {field(r, "stack", "Gabung tier cocok")}
                  {field(r, "enabled", "Aktif")}
                  <button
                    className="danger"
                    onClick={() =>
                      put(
                        gifts,
                        "rules",
                        gifts.rules.filter((_: any, j: number) => i !== j),
                      )
                    }
                  >
                    <Trash2 />
                    Hapus aturan
                  </button>
                </div>
              </details>
            ))}
          </Card>
          <Card title="Riwayat gift">
            {!history.length && <p>Belum ada gift.</p>}
            {history.map((r, i) => (
              <div className="logline" key={i}>
                <time>{clock(r.time)}</time>
                <strong>{r.event || "Streak"}</strong>
                <span>
                  {r.giftId} · {r.seen} × {r.coins} · +{r.applied} koin
                </span>
              </div>
            ))}
          </Card>
        </>
      )}
      {page === 3 && (
        <>
          <Card title="Peluang hasil">
            <div className="tools">
              {[...Object.keys(presets), "CUSTOM"].map((d) => (
                <button
                  className={g.difficulty === d ? "primary" : ""}
                  key={d}
                  onClick={() => {
                    put(g, "difficulty", d)
                    if (d !== "CUSTOM") put(g, "weights", [...presets[d as keyof typeof presets]])
                  }}
                >
                  {d}
                </button>
              ))}
            </div>
            <div className="formgrid">
              {["Sembuh", "Rawat inap", "Dirujuk"].map((k, i) => (
                <label key={k}>
                  {k} (%)
                  <input
                    type="number"
                    min="0"
                    max="100"
                    disabled={g.difficulty !== "CUSTOM"}
                    value={g.weights[i]}
                    onChange={(e) => put(g.weights, String(i), Number(e.target.value))}
                  />
                </label>
              ))}
            </div>
            <p>
              Total {g.weights.reduce((a: number, b: number) => a + b, 0)}% · Wajib 100%. Perubahan
              berlaku mulai pasien berikutnya.
            </p>
          </Card>
          {box(
            "Karakter dan episode",
            <>
              {field(g, "doctor", "Nama dokter")}
              {field(g, "director", "Nama direktur")}
              {field(g, "personality", "Kepribadian", personalities)}
              {g.personality === "CUSTOM" && field(g, "custom", "Kepribadian khusus")}
              {field(g, "humor", "Intensitas humor (0–10)")}
              {field(g, "maxDialogue", "Batas dialog (85–150)")}
              {field(g, "maxComment", "Batas komentar (15–180)")}
              {field(g, "entry", "Masuk (0,5–1,5 dtk)")}
              {field(g, "result", "Tahan stempel (0,5–1,5 dtk)")}
              {field(g, "actionSpeed", "Kecepatan adegan (0,8–1,25)")}
              {field(g, "idle", "Jeda suara idle (0 untuk mati)")}
              {field(g, "cooldown", "Cooldown (detik)")}
              {field(g, "legend", "Tampilkan legenda gift")}
            </>,
          )}
          {box(
            "Tindakan aktif",
            ids.map((id) => (
              <label className="check" key={id}>
                <input
                  type="checkbox"
                  checked={g.actions.includes(id)}
                  onChange={(e) =>
                    put(
                      g,
                      "actions",
                      e.target.checked
                        ? [...g.actions, id]
                        : g.actions.filter((x: string) => x !== id),
                    )
                  }
                />
                {actions[id][1]}
              </label>
            )),
          )}
        </>
      )}
      {page === 4 && (
        <>
          {box(
            "Model dokter",
            <>
              {field(ai, "provider", "Provider", ["ollama", "mock", "openai"])}
              {field(ai, "baseURL", "Base URL")}
              {field(ai, "model", "Model")}
              {keyInput("aiKey", "API key")}
              {field(ai, "effort", "Reasoning", ["low", "medium", "high", "off"])}
              {field(ai, "words", "Batas jawaban (10–25 kata)")}
              {field(c.cinematic, "metadata", "Petunjuk akting dari AI")}
              {field(ai, "temperature", "Temperature (0–2)")}
              {field(ai, "timeout", "Timeout (ms)")}
              {field(ai, "concurrency", "Permintaan paralel (1–8)")}
              <p className="full">
                Ollama Cloud memakai mock saat kunci kosong. Origin tambahan memerlukan AI_ORIGINS
                dan restart. Ganti URL dan isi ulang kunci pada saat yang sama.
              </p>
              <label className="full">
                System prompt
                <textarea
                  rows={14}
                  value={ai.prompt}
                  onChange={(e) => put(ai, "prompt", e.target.value)}
                />
              </label>
            </>,
          )}
          {panel}
        </>
      )}
      {page === 5 && (
        <>
          {box(
            "Mesin suara",
            <>
              {field(tts, "provider", "Provider", ["mock", "laras"])}
              {field(tts, "baseURL", "URL Laras")}
              {keyInput("larasToken", "Token Laras")}
              {field(tts, "takes", "Takes", [1, 2, 3])}
              {field(tts, "style", "Gaya suara dr. Bimo", ["auto", "normal", "expressive"])}
              {field(tts, "expressive", "WAV ekspresif Laras (opsional)")}
              {field(tts, "doctor", "Suara dokter", voices.slice(0, 2))}
              {field(tts, "patient", "Suara pasien", ["auto", "patient_male", "patient_female"])}
              {field(tts, "volume", "Volume dialog (%)")}
              {field(tts, "sfx", "Volume efek (%)")}
              {field(tts, "timeout", "Timeout (ms)")}
              {field(tts, "concurrency", "Sintesis paralel (1–4)")}
              {field(tts, "failure", "Jika sintesis gagal", ["subtitle", "skip", "mock"])}
              <p className="full">
                Mock memakai eSpeak NG. Server terpisah harus terdaftar di TTS_ORIGINS dan memakai
                token. Restart untuk mengubah daftar origin.
              </p>
            </>,
          )}
          <Card title="Referensi suara" icon={<AudioLines />}>
            <p>
              Gunakan rekaman bersih 10–15 detik dengan izin pemilik. Isi path WAV absolut di server
              Laras. Naikkan versi jika isi berkas berubah.
            </p>
            {voices.map((id) => (
              <div key={id} className="voice">
                {field(tts.registry[id], "path", id)}
                {field(tts.registry[id], "version", "Versi")}
              </div>
            ))}
          </Card>
          {panel}
          {box(
            "Cache audio · " + s.cacheMB.toFixed(1) + " MB",
            <>
              {field(tts, "cacheMB", "Batas MB")}
              {field(tts, "ttlHours", "TTL (jam)")}
            </>,
            <button onClick={() => call("cache", {}, "Cache bebas dibersihkan")}>Bersihkan</button>,
          )}
        </>
      )}
      {page === 6 && (
        <>
          <Card title="Renderer CPU" icon={<Settings2 />}>
            <p>{s.renderer || "Godot offline"}</p>
            <p>
              {s.fps} FPS · {s.frameMs.toFixed(1)} ms/frame · {s.dropped} frame terlewat · {s.lost}{" "}
              frame encoder · {(s.gameMemory / 1048576).toFixed(0)} MB Godot ·{" "}
              {(s.rss / 1048576).toFixed(0)} MB Node
            </p>
            <div className="tools">
              {Object.entries(profiles).map(([key, [w, fps]]) => (
                <button
                  key={key}
                  className={perf.quality === key ? "primary" : ""}
                  onClick={() => {
                    put(perf, "quality", key)
                    put(perf, "fps", fps)
                    put(stream, "fps", fps)
                    put(perf, "width", String(w))
                    put(perf, "scale", 1)
                    put(perf, "shadows", false)
                  }}
                >
                  {key}
                </button>
              ))}
            </div>
            <div className="formgrid">
              {field(perf, "width", "Lebar 3D (9:16)", ["320", "360", "480", "540", "720"])}
              {field(perf, "scale", "Skala render (0,6–1,5)")}
              {field(perf, "output", "Lebar video FFmpeg", ["540", "720", "1080"])}
              {field(perf, "fps", "Target FPS (15–30)")}
              {field(perf, "visible", "Karakter terlihat (2–4)")}
              {field(perf, "prefetch", "Prefetch (1–12)")}
              {field(perf, "workers", "Worker episode (1–8)")}
              {field(perf, "shadows", "Bayangan real-time")}
            </div>
          </Card>
          {box(
            "FFmpeg · x264",
            <>
              {field(stream, "url", "RTMP / RTMPS URL")}
              {keyInput("streamKey", "Stream key")}
              {field(stream, "bitrate", "Video (kbps)")}
              {field(stream, "audio", "Audio (kbps)")}
              {field(stream, "fps", "FPS output")}
              {field(stream, "preset", "Preset", [
                "ultrafast",
                "superfast",
                "veryfast",
                "faster",
                "fast",
              ])}
              {field(stream, "keyframe", "Keyframe (detik)")}
              {field(stream, "reconnect", "Hubungkan ulang")}
              <p className="full">
                Perubahan output berlaku pada sesi FFmpeg berikutnya. Tambahkan host ke RTMP_HOSTS
                di .env lalu restart backend.
              </p>
            </>,
          )}
        </>
      )}
    </>
  )
}
