#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
admin=()
if [ "$(id -u)" != 0 ]; then admin=(sudo); fi
"${admin[@]}" apt-get update
"${admin[@]}" apt-get install -y ca-certificates curl unzip xvfb xauth libgl1-mesa-dri libglx-mesa0 mesa-utils ffmpeg pulseaudio pulseaudio-utils libxinerama1 libxi6 libxrandr2 libxcursor1 libasound2-plugins
mkdir -p tools data
if ! node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(+(a<24||a==24&&b<12))' 2>/dev/null; then
  v=v24.14.0
  tarball="node-$v-linux-x64.tar.xz"
  curl -fsSL "https://nodejs.org/dist/$v/$tarball" -o "tools/$tarball"
  (cd tools && echo "41cd79bb7877c81605a9e68ec4c91547774f46a40c67a17e34d7179ef11729df  $tarball" | sha256sum -c - && tar -xf "$tarball")
fi
export PATH="$PWD/tools/node-v24.14.0-linux-x64/bin:$PATH"
base=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
zip=Godot_v4.8-stable_linux.x86_64.zip
(cd tools && curl -fLsS "$base/$zip" -o "$zip" && echo "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  $zip" | sha256sum -c - && unzip -o "$zip")
chmod +x tools/Godot_v4.8-stable_linux.x86_64 start-production.sh
npm ci --ignore-scripts
npm run build
npm test
