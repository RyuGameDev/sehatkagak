import { useEffect, useState } from "react"
import {
  Users,
  Layers,
  Clock3,
  Activity,
  ArrowUp,
  ArrowDown,
  ArrowUpToLine,
  SkipForward,
  Trash2,
  Search,
  Download,
  ChevronRight,
  ChevronLeft,
  HeartPulse,
  Video,
  AudioLines,
  Maximize,
  MonitorPlay,
  CircleStop,
  Radio,
  Camera,
  Shuffle,
  Bot,
  Gift,
  Stethoscope,
  ChartPie,
  Clock,
  Database,
  Shield,
  Play,
  Timer,
  FlaskConical,
  Cpu,
  Mic,
} from "lucide-react"
import { api, Card, Avatar, Badge, Modal, clock, media, type Props } from "./ui.tsx"
import { actions, ids } from "../../shared/catalog.ts"
export function Preview({ s, fast = false }: any) {
  const [frame, set] = useState(""),
    [large, zoom] = useState(false)
  useEffect(() => {
    let prev = "",
      busy = false,
      done = false
    const refresh = async () => {
      if (busy || document.hidden || !s.game) return
      busy = true
      try {
        const url = await media("frame")
        if (prev) URL.revokeObjectURL(prev)
        if (done) URL.revokeObjectURL(url)
        else {
          prev = url
          set(url)
        }
      } catch {
      } finally {
        busy = false
      }
    }
    refresh()
    const timer = setInterval(refresh, fast && s.rehearsal ? 105 : 750)
    return () => {
      done = true
      clearInterval(timer)
      if (prev) URL.revokeObjectURL(prev)
    }
  }, [s.game, fast, !!s.rehearsal])
  return (
    <Card
      title="Pratinjau game"
      icon={<MonitorPlay />}
      cls="preview"
      tools={
        <button className="icon" title="Perbesar" onClick={() => zoom(true)}>
          <Maximize />
        </button>
      }
    >
      <div className="stage">
        {s.game && frame ? (
          <img src={frame} alt="Tampilan langsung dari Godot" />
        ) : (
          <div className="empty">
            <Video /> {s.game ? "Menunggu gambar" : "Godot belum terhubung"}
          </div>
        )}
      </div>
      <div className="row monitor">
        <span>
          <i className={s.game ? "dot" : "dot off"} />
          {s.game ? "Godot aktif" : "Offline"}
        </span>
        <span>{s.fps} FPS</span>
        <span>9:16</span>
      </div>
      {large && (
        <Modal title="Monitor vertikal" close={() => zoom(false)}>
          <img className="zoom" alt="Godot" src={frame} />
        </Modal>
      )}
    </Card>
  )
}
export const phases: any = {
  IDLE: "Menunggu pasien",
  PATIENT_ENTER: "Pasien masuk",
  PATIENT_TALKING: "Pasien berbicara",
  PHONE_RING: "Telepon direktur",
  PHONE_DOWN: "Menutup telepon",
  DOCTOR_TALKING: "Dokter berbicara",
  TREATMENT: "Tindakan",
  RESULT: "Hasil",
  PATIENT_EXIT: "Selesai",
  NEXT_PATIENT: "Pasien berikutnya",
  WAITING_FOR_READY_EPISODE: "Menyiapkan episode",
}
function ListItem({ row, index, children }: any) {
  return (
    <div className="item">
      <span className="num">{String(index).padStart(2, "0")}</span>
      <Avatar id={row.avatarSeed} />
      <div className="who">
        <strong>
          @{row.username}
          {row.priority > 0 && <span className="goldtext"> ✦</span>}
        </strong>
        <p title={row.originalComment}>{row.originalComment}</p>
      </div>
      <div title={row.reason}>
        <Badge value={row.status} />
      </div>
      {children}
    </div>
  )
}
export function Home(props: Props) {
  const { s, go, cfg, call } = props,
    a = s.active
  const [user, set] = useState("")
  const metrics = [
    ["Dalam antrean", s.queue, "pasien", Users, "purple"],
    ["Episode siap", s.ready, "/ " + cfg.config.perf.prefetch + " target", Layers, "mint"],
    ["Ditangani", s.total, "pasien", HeartPulse, "sky"],
    ["Rata-rata", s.avg.toFixed(1), "detik", Timer, "gold"],
  ] as const
  return (
    <>
      <div className="metrics">
        {metrics.map(([title, n, unit, Icon, color]) => (
          <div className="metric" key={title}>
            <span className={"tile " + color}>
              <Icon />
            </span>
            <div>
              {title}
              <strong>
                {n}
                <small>{unit}</small>
              </strong>
            </div>
          </div>
        ))}
      </div>
      <div className="upper">
        <Preview s={s} />
        <div className="right">
          <Card
            title="Pasien aktif"
            icon={<Stethoscope />}
            cls="active"
            tools={
              <span className={"badge " + (a ? "mint" : "gray")}>
                <i />
                {phases[s.phase] || s.phase}
              </span>
            }
          >
            {a ? (
              <>
                <div className="onair">
                  <Avatar id={a.avatarSeed} />
                  <div>
                    <b>@{a.username}</b>
                    <small>#{a.id}</small>
                    <p>“{a.comment}”</p>
                  </div>
                </div>
                <div className="reply">
                  <Bot />
                  <div>
                    <strong>dr. {s.role.doctor || cfg.config.game.doctor}</strong>
                    <p>{a.dialogue}</p>
                  </div>
                </div>
              </>
            ) : (
              <div className="empty">{s.delay || "Tambahkan pasien untuk memulai episode."}</div>
            )}
          </Card>
          <Card
            title="Antrean berikutnya"
            icon={<Users />}
            cls="upnext"
            tools={
              <button className="link" onClick={() => go(1)}>
                Lihat semua
                <ChevronRight />
              </button>
            }
          >
            {s.next.slice(0, 4).map((r: any, i: number) => (
              <ListItem key={r.id} row={r} index={i + 1} />
            ))}
            {!s.queue && (
              <div className="empty">
                Antrean kosong
                <button onClick={() => call("bulk", { count: 10 })}>
                  <Shuffle />
                  Buat 10 pasien
                </button>
              </div>
            )}
            {s.delay && <div className="hint">{s.delay}</div>}
          </Card>
        </div>
      </div>
      <div className="split">
        <Card
          title="Hasil episode"
          icon={<ChartPie />}
          tools={
            <button className="link" onClick={() => go(3)}>
              {cfg.config.game.difficulty}
              <ChevronRight />
            </button>
          }
        >
          <div className="bar">
            {["SEMBUH", "RAWAT_INAP", "DIRUJUK"].map((k) => (
              <i
                key={k}
                style={{
                  width: (s[k] / Math.max(1, s.SEMBUH + s.RAWAT_INAP + s.DIRUJUK)) * 100 + "%",
                }}
              />
            ))}
          </div>
          {["SEMBUH", "RAWAT_INAP", "DIRUJUK"].map((k, i) => (
            <div key={k} className="row line">
              <span>
                <i className={"dot d" + i} />
                {["Sembuh", "Rawat inap", "Dirujuk"][i]}
              </span>
              <b>
                {s[k]}{" "}
                <small>
                  {((s[k] * 100) / Math.max(s.SEMBUH + s.RAWAT_INAP + s.DIRUJUK, 1)).toFixed(1)}%
                </small>
              </b>
            </div>
          ))}
        </Card>
        <Card
          title="Kesehatan sistem"
          icon={<Activity />}
          tools={
            <button className="link" onClick={() => go(6)}>
              Performa
              <ChevronRight />
            </button>
          }
        >
          <div className="row line">
            CPU <b>{s.cpu}%</b>
          </div>
          <progress value={s.cpu} max={100} />
          <div className="row line">
            RAM{" "}
            <b>
              {(s.ram / 2 ** 30).toFixed(1)} / {(s.totalRam / 2 ** 30).toFixed(1)} GB
            </b>
          </div>
          <progress max={s.totalRam} value={s.ram} />
          <div className="row line">
            AI · {s.ai} <b>{s.aiMs} ms</b>
          </div>
          <div className="row line">
            TTS · {s.tts} <b>{s.ttsMs} ms</b>
          </div>
          <p>
            Cache {s.cache}% · Error {s.error}%
          </p>
        </Card>
      </div>
      <div className="split">
        <Card title="Koneksi TikTok" icon={<Radio />} tools={<Badge value={s.tt} />}>
          <div className="row">
            <input
              placeholder="@akun"
              aria-label="Username TikTok"
              value={user}
              onChange={(e) => set(e.target.value)}
            />
            {s.tt === "Offline" ? (
              <button
                disabled={!user}
                onClick={() =>
                  confirm("Hubungkan pembaca komentar TikTok sekarang?") &&
                  call("connect", { username: user, confirm: true })
                }
              >
                Hubungkan
              </button>
            ) : (
              <button onClick={() => call("offline")}>Putus</button>
            )}
          </div>
          <p>Pembaca komentar dan gift berjalan terpisah dari siaran.</p>
        </Card>
        <Card title="Output video" icon={<Video />} tools={<Badge value={s.stream} />}>
          {s.stream === "Off" ? (
            <div className="tools">
              <button onClick={() => call("record")}>
                <Camera />
                Rekam lokal
              </button>
              <button
                onClick={() =>
                  confirm("Mulai menyiarkan video dan suara ke server RTMP yang dipilih?") &&
                  call("stream", { confirm: true })
                }
              >
                <Radio />
                Mulai siaran
              </button>
            </div>
          ) : (
            <button className="danger" onClick={() => call("stop")}>
              <CircleStop />
              Hentikan output
            </button>
          )}
          <p>{s.video || "Uji rekaman lokal sebelum siaran."}</p>
        </Card>
      </div>
      <Simulation {...props} />
    </>
  )
}
function Simulation({ s, call }: Props) {
  return (
    <Card title="Laboratorium simulasi" icon={<FlaskConical />}>
      <div className="tools">
        {[1, 10, 100, 1000].map((n) => (
          <button key={n} onClick={() => call("bulk", { count: n }, "Pasien simulasi ditambahkan")}>
            +{n === 1 ? " Acak" : n}
          </button>
        ))}
        {["ai", "tts"].map((k) => (
          <button
            key={k}
            className={s.fault[k] ? "danger enabled" : ""}
            onClick={() => call("fault", { key: k })}
          >
            {k === "ai" ? "Timeout AI" : "Gagal TTS"} · {s.fault[k] ? "ON" : "OFF"}
          </button>
        ))}
        <button onClick={() => call("disconnect")}>Putus renderer</button>
        <button
          onClick={() =>
            confirm("Mulai ulang worker persiapan?") &&
            call("recover", { confirm: true }, "Worker dimulai ulang")
          }
        >
          Restart worker
        </button>
      </div>
      <p>
        Gangguan berlaku pada persiapan baru. Uji adegan menambahkan pasien demo di urutan pertama.
      </p>
      <div className="tools">
        {ids.map((key) => (
          <button key={key} onClick={() => call("action", { action: key }, "Adegan masuk antrean")}>
            <Play />
            {actions[key][1]}
          </button>
        ))}
      </div>
    </Card>
  )
}
export function Queue(props: Props) {
  const { s, call, go } = props
  const [q, set] = useState(""),
    [page, num] = useState(0),
    [result, rows] = useState<any>({ items: [], total: 0 })
  useEffect(() => {
    let ok = true
    const timer = setTimeout(() => {
      api("queue?page=" + page + "&q=" + encodeURIComponent(q))
        .then((r) => {
          if (ok) {
            rows(r)
            if (!r.items.length && page) num(0)
          }
        })
        .catch(() => {})
    }, 120)
    return () => {
      ok = false
      clearTimeout(timer)
    }
  }, [q, page, s.version])
  return (
    <>
      <Card
        title={"Daftar pasien · " + result.total}
        icon={<Users />}
        tools={
          <button
            className="danger"
            disabled={!s.queue}
            onClick={() =>
              confirm("Kosongkan semua antrean yang belum tayang?") &&
              call("clear", { confirm: true }, "Antrean dikosongkan")
            }
          >
            <Trash2 />
            Kosongkan
          </button>
        }
      >
        <div className="toolbar">
          <div className="search">
            <Search />
            <input
              placeholder="Cari username"
              value={q}
              onChange={(e) => {
                num(0)
                set(e.target.value)
              }}
            />
          </div>
          <button onClick={() => go(2)}>
            <Gift />
            Simulasi gift
          </button>
        </div>
        {result.items.map((r: any) => (
          <ListItem key={r.id} row={r} index={r.queuePosition}>
            <div className="mini">
              {(
                [
                  ["first", "Teratas", ArrowUpToLine],
                  ["up", "Naik", ArrowUp],
                  ["down", "Turun", ArrowDown],
                  ["skip", "Lewati", SkipForward],
                  ["remove", "Hapus", Trash2],
                ] as const
              ).map(([op, name, Icon]) => (
                <button
                  className="icon"
                  title={name}
                  aria-label={name}
                  key={op}
                  onClick={() => call(op, { id: r.id })}
                >
                  <Icon />
                </button>
              ))}
            </div>
          </ListItem>
        ))}
        {!result.total && <div className="empty">Belum ada pasien yang cocok.</div>}
        <div className="row pager">
          <button disabled={!page} onClick={() => num(page - 1)}>
            <ChevronLeft />
            Sebelumnya
          </button>
          <span>
            {page + 1} / {Math.max(1, Math.ceil(result.total / 50))}
          </span>
          <button disabled={(page + 1) * 50 >= result.total} onClick={() => num(page + 1)}>
            Berikutnya
            <ChevronRight />
          </button>
        </div>
      </Card>
      <Simulation {...props} />
    </>
  )
}
export function Logs({ s, call }: Props) {
  const [logs, set] = useState<any[]>([]),
    [filter, select] = useState("")
  useEffect(() => {
    api("logs")
      .then(set)
      .catch(() => {})
  }, [s.version, s.phase, s.total])
  const rows = logs.filter((l) => !filter || l.category === filter)
  function download() {
    const a = document.createElement("a")
    a.href = URL.createObjectURL(
      new Blob([JSON.stringify(rows, null, 2)], { type: "application/json" }),
    )
    a.download = "studio-log.json"
    a.click()
    setTimeout(() => URL.revokeObjectURL(a.href), 1000)
  }
  return (
    <Card
      title="Aktivitas terbaru"
      icon={<Clock />}
      tools={
        <button onClick={download}>
          <Download />
          Ekspor JSON
        </button>
      }
    >
      <div className="tools">
        <select aria-label="Kategori" value={filter} onChange={(e) => select(e.target.value)}>
          <option value="">Semua kategori</option>
          {[...new Set(logs.map((l) => l.category))].map((k) => (
            <option key={k}>{k}</option>
          ))}
        </select>
        <button onClick={() => call("backup", {}, "Backup SQLite tersimpan di folder data")}>
          <Database />
          Backup
        </button>
        <button
          className="danger"
          onClick={() =>
            confirm(
              "Hapus riwayat pasien selesai, ledger, statistik, peran, cache bebas, dan log? File backup tetap ada.",
            ) && call("purge", { confirm: true }).then(() => set([]))
          }
        >
          <Shield />
          Hapus riwayat
        </button>
      </div>
      <div className="log">
        {rows.map((l) => (
          <div className="logline" key={l.id}>
            <time>{clock(l.time)}</time>
            <strong className={l.category === "Error" ? "danger" : ""}>{l.category}</strong>
            <span>{l.msg}</span>
          </div>
        ))}
      </div>
    </Card>
  )
}
