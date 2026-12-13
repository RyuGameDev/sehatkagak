#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$PWD/tools/node-v24.14.0-linux-x64/bin:$PATH"
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe LP_NUM_THREADS=3
export DEMO="${DEMO:-0}"
if ! pactl info >/dev/null 2>&1; then pulseaudio --start --exit-idle-time=-1; fi
pactl list short sinks | grep -qw rsvirtual || pactl load-module module-null-sink sink_name=rsvirtual rate=44100
export PULSE_SINK=rsvirtual
exec xvfb-run -a -s "-screen 0 900x1440x24 +extension GLX -nolisten tcp" node backend/src/main.ts --game
