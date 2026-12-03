#!/usr/bin/env bash
# Menampilkan aturan udev untuk kamera UVC yang terdeteksi.
# Skrip ini tidak menjalankan sudo; operator menjalankan perintah yang dicetak.
set -euo pipefail

declare -A seen=()
rules=()

for node in /sys/class/video4linux/video*; do
  [ -e "$node" ] || continue
  device="$(readlink -f "$node/device" 2>/dev/null || true)"
  [ -n "$device" ] || continue

  vendor="$(cat "$device/../idVendor" 2>/dev/null || true)"
  product="$(cat "$device/../idProduct" 2>/dev/null || true)"
  [ -n "$vendor" ] && [ -n "$product" ] || continue

  key="$vendor:$product"
  if [ -n "${seen[$key]:-}" ]; then
    continue
  fi
  seen[$key]=1
  rules+=("SUBSYSTEM==\"usb\", ATTR{idVendor}==\"$vendor\", ATTR{idProduct}==\"$product\", MODE=\"0666\"")
done

if [ ${#rules[@]} -eq 0 ]; then
  echo "Tidak ada kamera UVC yang terdeteksi di /sys/class/video4linux." >&2
  exit 1
fi

cat <<EOF
Kamera UVC terdeteksi: ${#rules[@]} perangkat USB.

Aturan udev yang diperlukan:

$(printf '%s\n' "${rules[@]}")

Pasang aturan (butuh sudo, jalankan sendiri):

  sudo tee /etc/udev/rules.d/99-kiosk-uvc.rules >/dev/null <<'RULE'
$(printf '%s\n' "${rules[@]}")
RULE

  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=usb

Cabut dan colok ulang kamera, lalu jalankan kiosk tanpa KIOSK_DEMO=true.
MODE="0666" memberi akses baca-tulis ke semua user; gunakan hanya di PC kiosk
yang terkontrol.
EOF
