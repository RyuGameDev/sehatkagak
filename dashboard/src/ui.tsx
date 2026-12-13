import { useState, useEffect, type ReactNode } from "react"
import { X, Plus, Shuffle, Pause, Play, Check, ChevronRight, Activity, LoaderCircle } from "lucide-react"
export type Call = (op: string, body?: any, notice?: string) => Promise<any>
export type Props = { s: any; cfg: any; call: Call; go: (page: number) => void; add: () => void }
export function auth() {
  return { Authorization: "Bearer " + (sessionStorage.rs || "") }
}
export async function api(path: string, body?: any) {
  const r = await fetch("/api/" + path, {
    headers: { ...auth(), "Content-Type": "application/json" },
    ...(body ? { method: "POST", body: JSON.stringify(body) } : {}),
  })
  const d = await r.json()
  if (!r.ok) throw Error(d.error || "Tidak dapat terhubung")
  return d
}
export async function media(path: string) {
  const r = await fetch("/api/" + path, { headers: auth() })
  if (!r.ok) throw Error("Media tidak tersedia")
  return URL.createObjectURL(await r.blob())
}
export function Brand() {
  return (
    <div className="brand">
      <b>
        <Activity size={27} strokeWidth={3} />
      </b>
      <div>
        Sehat Kagak<span>LIVE STUDIO</span>
      </div>
    </div>
  )
}
export function Avatar({ id }: { id: number }) {
  const bg = ["#a595fa", "#ffd16c", "#77c6f8", "#f7999e", "#7feabd", "#eab2ff"][id % 6],
    skin = ["#ffbf8d", "#cb8152", "#eb976c", "#ffcca5"][id % 4]
  return (
    <svg width="37" height="37" viewBox="0 0 40 40" className="avatar">
      <circle fill={bg} cx="20" cy="20" r="20" />
      <ellipse fill="#222842" cx="20" cy="41" rx="13" ry="10" />
      <circle fill="#35253a" cx="20" cy="17" r="14" />
      {id % 3 === 0 && (
        <>
          <circle cx="10" cy="9" r="6" fill="#35253a" />
          <circle cx="30" cy="9" r="6" fill="#35253a" />
        </>
      )}
      <ellipse fill={skin} cx="20" cy="21" rx="13.5" ry="12" />
      <path d="M7 19Q4 3 21 4Q35 5 33 19L25 13Q20 18 7 19" fill="#35253a" />
      {[14, 26].map((x) => (
        <g key={x}>
          <ellipse cx={x} cy="22" rx="1.6" ry="2.1" fill="#331f33" />
          <ellipse cx={x} cy="26" rx="2.5" ry="1.1" fill="#f98276" />
          {id % 2 === 0 && <circle cx={x} cy="22" r="5" fill="none" stroke="#21233d" strokeWidth="1.5" />}
        </g>
      ))}
      <path d="M18 27Q20 29 22 27" fill="none" stroke="#953939" strokeWidth="1.3" />
    </svg>
  )
}
export function Badge({ value }: { value: string }) {
  const data: any = {
    READY: ["Siap", "mint"],
    WAITING: ["Menunggu", "gray"],
    PREPARING: ["Diproses", "gold"],
    PLAYING: ["Tayang", "purple"],
  }
  const [name, theme] = data[value] || [value, "gray"]
  return (
    <span className={"badge " + theme}>
      {theme === "mint" ? (
        <Check size={13} />
      ) : theme === "gold" ? (
        <LoaderCircle size={13} className="spin" />
      ) : (
        <i />
      )}
      {name}
    </span>
  )
}
export function Card({
  title,
  icon,
  tools,
  children,
  cls = "",
}: {
  title: string
  icon?: ReactNode
  children: ReactNode
  tools?: ReactNode
  cls?: string
}) {
  return (
    <section className={"card " + cls}>
      <div className="cap">
        <h3>
          {icon}
          {title}
        </h3>
        {tools}
      </div>
      {children}
    </section>
  )
}
export function Modal({
  title,
  close,
  children,
}: {
  title: string
  close: () => void
  children: ReactNode
}) {
  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      if (e.key === "Escape") close()
    }
    window.addEventListener("keydown", handler)
    return () => window.removeEventListener("keydown", handler)
  }, [close])
  return (
    <div
      className="veil"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) close()
      }}
    >
      <div role="dialog" aria-modal="true" className="modal">
        <div className="cap">
          <h2>{title}</h2>
          <button className="icon" onClick={close} aria-label="Tutup">
            <X />
          </button>
        </div>
        {children}
      </div>
    </div>
  )
}
export function Toolbar({ s, call, add }: Props) {
  return (
    <div className="tools">
      <button onClick={() => call(s.paused ? "resume" : "pause")}>
        {s.paused ? <Play /> : <Pause />}
        {s.paused ? "Lanjutkan" : "Jeda antrean"}
      </button>
      <button className="primary" onClick={add}>
        <Plus />
        Tambah pasien
      </button>
    </div>
  )
}
export function Add({ call, close, max }: { call: Call; close: () => void; max: number }) {
  const [username, user] = useState(""),
    [text, set] = useState(""),
    [error, show] = useState("")
  return (
    <Modal title="Tambah pasien" close={close}>
      <form
        onSubmit={async (e) => {
          e.preventDefault()
          const r = await call("add", { username, text }, "Pasien masuk antrean")
          if (r) close()
          else show("Periksa komentar, username, atau cooldown.")
        }}
      >
        <label>
          Username
          <input
            autoFocus
            value={username}
            required
            maxLength={32}
            onChange={(e) => user(e.target.value)}
            placeholder="@nama_penonton"
          />
        </label>
        <label>
          Komentar asli
          <textarea
            required
            rows={4}
            value={text}
            onChange={(e) => set(e.target.value)}
            placeholder="Dok, saya alergi sama hari Senin."
          />
        </label>
        <p className="muted">
          {[...text].length} / {max} karakter · Tanpa tautan, nomor pribadi, spam, atau ujaran kasar.
        </p>
        {error && <p className="danger">{error}</p>}
        <div className="row">
          <button
            type="button"
            onClick={async () => {
              if (await call("bulk", { count: 1 }, "Pasien acak ditambahkan")) close()
            }}
          >
            <Shuffle />
            Pasien acak
          </button>
          <button className="primary" type="submit" disabled={[...text].length > max}>
            Masuk antrean
            <ChevronRight />
          </button>
        </div>
      </form>
    </Modal>
  )
}
export const clock = (t: number) => new Date(t).toLocaleTimeString("id-ID", { hour12: false })
export const duration = (n: number) =>
  [Math.floor(n / 3600), Math.floor(n / 60) % 60, Math.floor(n) % 60]
    .map((v) => String(v).padStart(2, "0"))
    .join(":")
