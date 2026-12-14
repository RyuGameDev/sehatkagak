import React, { useEffect, useState, useRef } from "react"
import { createRoot } from "react-dom/client"
import {
  LayoutDashboard,
  Users,
  Gift,
  SlidersHorizontal,
  BrainCircuit,
  AudioLines,
  Gauge,
  ScrollText,
  Menu,
  ChevronRight,
  FlaskConical,
  MonitorPlay,
  LogOut,
  Radio,
  ArrowRight,
  X,
  LockKeyhole,
  CircleCheck,
  CircleAlert,
} from "lucide-react"
import { api, Brand, Toolbar, Add, type Call, duration } from "./ui.tsx"
import { Home, Queue, Logs } from "./operations.tsx"
import { attachMonitor, receiveFrame } from "./monitor.ts"
import { Cinema } from "./cinema.tsx"
import { Clapperboard } from "lucide-react"
import { Settings } from "./settings.tsx"
import "@fontsource-variable/plus-jakarta-sans"
import "./theme.css"
const pages = [
  "Ringkasan",
  "Antrean pasien",
  "Gift & event",
  "Pengaturan game",
  "Provider AI",
  "Suara & TTS",
  "Performa",
  "Log aktivitas",
  "Studio sinematik",
]
const icons = [
  LayoutDashboard,
  Users,
  Gift,
  SlidersHorizontal,
  BrainCircuit,
  AudioLines,
  Gauge,
  ScrollText,
  Clapperboard,
]
const descriptions = [
  "Pantau simulasi dan kelola jalannya episode.",
  "Atur urutan pemeriksaan dan status persiapan.",
  "Kelola aturan koin dan uji event virtual.",
  "Atur gaya dokter, durasi episode, dan peluang hasil.",
  "Kelola model dan uji dialog dokter.",
  "Kelola referensi suara dan audio simulasi.",
  "Sesuaikan renderer, worker, dan encoder.",
  "Riwayat aktivitas server dan transisi adegan.",
  "Uji gerakan, sudut kamera, dan akhir cerita di Godot.",
]
function App() {
  const [page, go] = useState(0),
    [drawer, open] = useState(false),
    [modal, show] = useState(false)
  const [s, status] = useState<any>(),
    [cfg, config] = useState<any>(),
    [login, setLogin] = useState(!!sessionStorage.rs),
    [passwd, pass] = useState("")
  const [toast, note] = useState<any>(),
    [online, connect] = useState(false)
  const timer = useRef(0)
  function notify(text: string, bad = false) {
    note({ text, bad })
    clearTimeout(timer.current)
    timer.current = window.setTimeout(() => note(null), 4100)
  }
  useEffect(() => {
    if (location.hash.length > 1) {
      sessionStorage.rs = location.hash.slice(1)
      history.replaceState(null, "", "/")
      api("ticket", {})
        .then((d) => {
          sessionStorage.rs = d.token
          setLogin(true)
          refresh()
        })
        .catch(() => {
          sessionStorage.removeItem("rs")
          setLogin(false)
          notify("Tautan sudah digunakan atau kedaluwarsa.", true)
        })
    }
  }, [])
  async function refresh() {
    const [a, b] = await Promise.all([api("status"), api("config")])
    status(a)
    config(b)
  }
  async function enter() {
    try {
      sessionStorage.rs = passwd.trim()
      await refresh()
      setLogin(true)
      pass("")
    } catch {
      sessionStorage.removeItem("rs")
      notify("Token salah atau server belum siap.", true)
    }
  }
  useEffect(() => {
    if (!login) return
    let ws: WebSocket,
      done = false,
      again = 0
    function start() {
      if (done) return
      ws = new WebSocket("ws://" + location.host + "/ws")
      ws.onopen = () => ws.send(JSON.stringify({ role: "admin", token: sessionStorage.rs }))
      ws.onmessage = (e) => {
        if (done) return
        if (e.data instanceof Blob) return receiveFrame(e.data)
        const data = JSON.parse(e.data)
        if (data.type === "connected") {
          attachMonitor(ws)
          connect(true)
          void refresh().catch(() => {})
        } else if (data.type === "status") status(data)
      }
      ws.onclose = (e) => {
        connect(false)
        if (done) return
        if (e.code === 1008) {
          setLogin(false)
          return
        }
        again = window.setTimeout(start, 1800)
      }
    }
    start()
    return () => {
      done = true
      clearTimeout(again)
      ws?.close()
    }
  }, [login])
  const call: Call = async (op, body = {}, notice = "") => {
    try {
      const value = await api("control", { op, ...body })
      if (op === "config") config(value)
      status(await api("status"))
      if (notice) notify(notice)
      return value
    } catch (e: any) {
      notify(e.message, true)
      return null
    }
  }
  const notice = toast && (
    <div className={"toast " + (toast.bad ? "bad" : "")}>
      {toast.bad ? <CircleAlert /> : <CircleCheck />}
      {toast.text}
    </div>
  )
  if (!login || !s || !cfg)
    return (
      <main className="login">
        <form
          onSubmit={(e) => {
            e.preventDefault()
            enter()
          }}
        >
          <Brand />
          <h1>Masuk ke studio</h1>
          <p>
            Gunakan token admin lokal dari <code>data/admin.token</code> atau buka pintasan{" "}
            <code>data/buka-dashboard.html</code>.
          </p>
          <label>
            Token admin
            <input
              type="password"
              autoComplete="current-password"
              placeholder="Masukkan token"
              required
              value={passwd}
              onChange={(e) => pass(e.target.value)}
            />
          </label>
          <button className="primary">
            <LockKeyhole />
            Buka dashboard
            <ArrowRight />
          </button>
        </form>
        {notice}
      </main>
    )
  const set = (i: number) => {
    open(false)
    go(i)
    window.scrollTo(0, 0)
  }
  const props = { s, cfg, call, add: () => show(true), go: set }
  return (
    <div className={"app " + (drawer ? "drawer" : "")}>
      {drawer && <div className="shade" onClick={() => open(false)} />}
      <aside>
        <Brand />
        <nav>
          {pages.map((name, i) => {
            const Icon = icons[i]
            return (
              <React.Fragment key={i}>
                {[0, 3, 7].includes(i) && (
                  <small>{i === 0 ? "STUDIO" : i === 3 ? "KONFIGURASI" : "SISTEM"}</small>
                )}
                <button className={page === i ? "selected" : ""} onClick={() => set(i)}>
                  <Icon />
                  {name}
                  {i === 1 && <strong>{s.queue}</strong>}
                </button>
              </React.Fragment>
            )
          })}
        </nav>
        <div className="sidebottom">
          <div className="system">
            <i className={online ? "dot" : "dot off"} />
            <div>
              {online ? "Server terhubung" : "Menyambungkan…"}
              <span>Uptime {duration(s.uptime)}</span>
            </div>
          </div>
          <button
            className="exit"
            onClick={() => {
              sessionStorage.removeItem("rs")
              setLogin(false)
              status(null)
              config(null)
            }}
          >
            <LogOut />
            Keluar
          </button>
        </div>
      </aside>
      <div className="body">
        <header>
          <button className="hamb icon" onClick={() => open(!drawer)}>
            {drawer ? <X /> : <Menu />}
          </button>
          <MonitorPlay className="screen" />
          <span>Studio</span>
          <ChevronRight size={15} />
          <b>{pages[page]}</b>
          <div className="push" />
          <div className="stream">
            <Radio />
            {s.stream === "Off" ? "Siaran nonaktif" : s.stream}
          </div>
          <span className={"badge large " + (s.sim ? "gold" : "mint")}>
            {s.sim ? <FlaskConical /> : <Radio />}
            {s.sim ? "Simulasi" : "TikTok LIVE"}
          </span>
        </header>
        <main>
          <div className="heading">
            <div>
              <h1>{page === 0 ? "Ruang kendali" : pages[page]}</h1>
              <p>{descriptions[page]}</p>
            </div>
            {page < 2 && <Toolbar {...props} />}
          </div>
          {page === 0 ? (
            <Home {...props} />
          ) : page === 1 ? (
            <Queue {...props} />
          ) : page === 8 ? (
            <Cinema {...props} />
          ) : page === 7 ? (
            <Logs {...props} />
          ) : (
            <Settings key={page} {...props} page={page} />
          )}
        </main>
      </div>
      {modal && (
        <Add
          call={call}
          close={() => show(false)}
          max={cfg.config.cinematic.truncation ? 1500 : cfg.config.game.maxComment}
        />
      )}
      {notice}
    </div>
  )
}
createRoot(document.getElementById("root")!).render(<App />)
