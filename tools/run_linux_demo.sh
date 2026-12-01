#!/usr/bin/env bash
# Jalankan mock CRM + aplikasi Linux demo (dengan media asli).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PC="$("$ROOT/tools/setup_mpv_linux.sh")"
cd "$ROOT"

python3 tools/mock_crm.py --port 8002 &
MOCK_PID=$!
trap 'kill "$MOCK_PID" 2>/dev/null || true' EXIT

PKG_CONFIG_PATH="$PC${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" \
  fvm flutter run -d linux \
  --dart-define=KIOSK_CONFIG=config/kiosk_config.linux.json
