#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$PWD/tools/node-v24.14.0-linux-x64/bin:$PATH"
node scripts/benchmark.ts "${1:-60}"
