#!/bin/zsh
# Gera Resources/AppIcon.icns a partir de Resources/AppIcon-1024.png.
set -euo pipefail
cd "$(dirname "$0")/.."
IS="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$IS"
for sz in 16 32 128 256 512; do
  sips -z $sz $sz Resources/AppIcon-1024.png --out "$IS/icon_${sz}x${sz}.png" >/dev/null
  sips -z $((sz*2)) $((sz*2)) Resources/AppIcon-1024.png --out "$IS/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$IS" -o Resources/AppIcon.icns
echo "Pronto: Resources/AppIcon.icns"
