#!/usr/bin/env bash
# Menyiapkan mpv.pc lokal untuk membangun media_kit_video di Linux
# tanpa menginstal paket sistem (tidak butuh sudo).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${MPV_DEV_DIR:-$ROOT/.mpv-dev}"
PREFIX="$WORK/root/usr"
PC="$PREFIX/lib/x86_64-linux-gnu/pkgconfig/mpv.pc"

mkdir -p "$WORK"
cd "$WORK"

if [ ! -f "$PC" ]; then
  echo "[mpv] downloading libmpv-dev..."
  apt-get download libmpv-dev >/dev/null
  DEB="$(ls -1 libmpv-dev_*.deb | head -1)"
  rm -rf root
  mkdir -p root
  dpkg-deb -x "$DEB" root

  SYS_LIB="$(ldconfig -p | awk '/libmpv\.so\.2/{print $NF; exit}')"
  if [ -z "$SYS_LIB" ]; then
    echo "[mpv] libmpv.so.2 tidak ditemukan. Pasang runtime: sudo apt install libmpv2" >&2
    exit 1
  fi
  cp "$SYS_LIB" "$PREFIX/lib/x86_64-linux-gnu/"

  sed -i "s|^prefix=.*|prefix=$PREFIX|" "$PC"
  sed -i '/^Requires.private:/d' "$PC"
  echo "[mpv] prepared: $PC"
fi

echo "$PREFIX/lib/x86_64-linux-gnu/pkgconfig"
