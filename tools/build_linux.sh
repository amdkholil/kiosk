#!/usr/bin/env bash
# Build Linux dengan media_kit (mpv.pc lokal).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PC="$("$ROOT/tools/setup_mpv_linux.sh")"
cd "$ROOT"
PKG_CONFIG_PATH="$PC${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" \
  fvm flutter build linux "$@"
