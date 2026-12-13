import { createCipheriv, createDecipheriv, randomBytes, scryptSync } from "node:crypto"
import { z } from "zod"
import type { Secrets } from "../episodes/jobs.ts"
const keys = z.strictObject({ aiKey: z.string(), larasToken: z.string(), streamKey: z.string() })
export function encrypt(k: Secrets, admin: string) {
  const salt = randomBytes(16),
    iv = randomBytes(12)
  const cipher = createCipheriv("aes-256-gcm", scryptSync(admin, salt, 32), iv)
  const body = Buffer.concat([cipher.update(JSON.stringify(k), "utf8"), cipher.final()])
  return ["RS1", salt, iv, cipher.getAuthTag(), body]
    .map((b) => (typeof b === "string" ? b : b.toString("base64")))
    .join(".")
}
export function decrypt(file: string, admin: string) {
  try {
    const [ver, ...items] = file.trim().split(".")
    if (ver !== "RS1" || items.length !== 4) throw Error()
    const [salt, iv, tag, body] = items.map((b) => Buffer.from(b, "base64"))
    const cipher = createDecipheriv("aes-256-gcm", scryptSync(admin, salt, 32), iv)
    cipher.setAuthTag(tag)
    return keys.parse(JSON.parse(Buffer.concat([cipher.update(body), cipher.final()]).toString("utf8")))
  } catch {
    throw Error(
      "Kunci tidak dapat dibuka. Pulihkan token admin sebelumnya atau arsipkan local.secrets untuk mendaftarkan ulang kunci.",
    )
  }
}
