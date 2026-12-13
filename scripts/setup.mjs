import { createHash } from "node:crypto"
import { existsSync, createReadStream, mkdirSync } from "node:fs"
import { execFileSync } from "node:child_process"
import { dirname, join } from "node:path"
function run(bin, args) {
  execFileSync(bin, args, { stdio: "inherit", windowsHide: true })
}
async function archive(name, url, sha, files = []) {
  const file = join("tools", name)
  async function valid() {
    if (!existsSync(file)) return false
    const hash = createHash("sha256")
    for await (const chunk of createReadStream(file)) hash.update(chunk)
    return hash.digest("hex") === sha
  }
  if (!(await valid())) run("curl.exe", ["-fsSL", "--retry", "3", url, "-o", file])
  if (!(await valid())) throw Error("Checksum gagal " + name)
  run("tar.exe", ["-xf", file, "-C", "tools", ...files])
}
mkdirSync("tools", { recursive: true })
mkdirSync("data", { recursive: true })
await archive(
  "Godot_v4.8-stable_win64.exe.zip",
  "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip",
  "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001",
)
await archive(
  "ffmpeg.zip",
  "https://www.gyan.dev/ffmpeg/builds/packages/ffmpeg-9.1-essentials_build.zip",
  "b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd",
  ["--strip-components=2", "*/bin/ffmpeg.exe", "*/bin/ffprobe.exe"],
)
const npm = join(dirname(process.execPath), "node_modules", "npm", "bin", "npm-cli.js")
run(process.execPath, [npm, "ci", "--ignore-scripts", "--no-fund"])
run(process.execPath, [npm, "run", "build"])
console.log("Siap. Jalankan Mulai.cmd")
