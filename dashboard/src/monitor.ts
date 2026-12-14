// Only request JPEGs while a preview is actually visible. Use the same
// authenticated connection as the status stream, including on reconnect.
let channel: WebSocket | undefined
const listeners = new Set<(jpeg: Blob) => void>()

function update() {
  if (channel?.readyState === WebSocket.OPEN)
    channel.send(
      JSON.stringify({ type: "monitor", enabled: !document.hidden && listeners.size > 0 }),
    )
}

export function attachMonitor(socket: WebSocket) {
  channel = socket
  update()
}

export function receiveFrame(data: Blob) {
  if (document.hidden || !listeners.size) return
  const jpeg = data.slice(0, data.size, "image/jpeg")
  for (const listen of listeners) listen(jpeg)
}

export function observeFrames(callback: (jpeg: Blob) => void) {
  listeners.add(callback)
  document.addEventListener("visibilitychange", update)
  update()
  return () => {
    listeners.delete(callback)
    if (!listeners.size) document.removeEventListener("visibilitychange", update)
    update()
  }
}
