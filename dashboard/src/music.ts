// Browser decoders only. Send a bounded PCM buffer, never a file name or arbitrary container.
export async function importMusic(file: File) {
  if (file.size > 32 * 1024 * 1024) throw Error("Ukuran maksimal 32 MB")
  const rate = 24000
  const source = await new OfflineAudioContext(1, 1, rate).decodeAudioData(await file.arrayBuffer())
  if (source.duration < 1 || source.duration > 120)
    throw Error("Pilih potongan musik sepanjang 1–120 detik.")
  const ctx = new OfflineAudioContext(1, Math.round(source.duration * rate), rate)
  const node = ctx.createBufferSource()
  node.buffer = source
  node.connect(ctx.destination)
  node.start()
  const data = (await ctx.startRendering()).getChannelData(0)
  const pcm = new ArrayBuffer(data.length * 2)
  const v = new DataView(pcm)
  let max = 0
  for (const sample of data) max = Math.max(max, Math.abs(sample))
  if (!max) throw Error("Trek tidak berisi suara")
  const scale = 24576 / Math.max(max, 0.3)
  for (let i = 0; i < data.length; i++) v.setInt16(i * 2, Math.round(data[i] * scale), true)
  const r = await fetch("/api/music", {
    method: "POST",
    headers: {
      Authorization: "Bearer " + sessionStorage.rs,
      "Content-Type": "application/octet-stream",
    },
    body: pcm,
  })
  if (!r.ok) throw Error("Musik gagal disimpan. Periksa sesi dan durasi.")
  return (await r.json()).seconds as number
}
