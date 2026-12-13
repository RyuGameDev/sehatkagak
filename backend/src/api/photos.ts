import { get } from "node:https"
import { lookup } from "node:dns/promises"
import sharp from "sharp"
import { digest } from "../moderation/index.ts"
const cache = new Map<string, string>()
let fetching = 0
export function clearPhotos() {
  cache.clear()
}
export async function photo(raw = "") {
  if (!raw || raw.length > 2048) return ""
  const key = digest(raw)
  if (cache.has(key)) return cache.get(key)!
  if (fetching >= 3) return ""
  fetching++
  let result = ""
  try {
    const u = new URL(raw)
    if (
      u.protocol !== "https:" ||
      u.port ||
      u.username ||
      u.password ||
      !/(^|\.)(tiktokcdn(-us|-eu)?\.com|tiktokcdn\.us|tiktokv\.com|byteoversea\.com)$/.test(u.hostname)
    )
      return ""
    const { address } = await lookup(u.hostname, { family: 4 })
    if (
      /^(0|10|127|169\.254|192\.(168|0|88)|172\.(1[6-9]|2\d|3[01])|100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])|198\.(18|19|51)|203\.0|22[4-9]|23\d|24\d|25\d)\./.test(
        address,
      )
    )
      return ""
    const bytes = await new Promise<Buffer>((resolve, reject) => {
      const req = get(
        u,
        {
          family: 4,
          agent: false,
          signal: AbortSignal.timeout(2500),
          lookup: (_h, _o, cb) => cb(null, address, 4),
        },
        (res) => {
          if (
            res.statusCode !== 200 ||
            !/^image\/(png|jpeg|webp)/.test(res.headers["content-type"] || "")
          ) {
            res.destroy()
            reject()
            return
          }
          let n = 0
          const data: Buffer[] = []
          res.on("data", (b: Buffer) => {
            if ((n += b.length) > 512 * 1024) {
              reject()
              res.destroy()
            } else data.push(b)
          })
          res.on("error", reject)
          res.on("end", () => resolve(Buffer.concat(data)))
        },
      )
      req.on("error", reject)
    })
    result = (
      await sharp(bytes, { limitInputPixels: 4000000 }).resize(128, 128).jpeg({ quality: 84 }).toBuffer()
    ).toString("base64")
  } catch {
  } finally {
    fetching--
  }
  if (cache.size >= 80) cache.delete(cache.keys().next().value!)
  cache.set(key, result)
  return result
}
export function cachedPhoto(url: string) {
  return (url && cache.get(digest(url))) || ""
}
