#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
build="${1:-$PWD/dist}"
mkdir -p "$build"
build="$(cd "$build" && pwd)"
work="$(mktemp -d)"
trap '/bin/rm -rf "$work"' EXIT
export CLANG_MODULE_CACHE_PATH="$work/ModuleCache"

app="$build/ClipFolio.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/ClipFolio.iconset"
cp ClipboardSource/Info.plist "$app/Contents/Info.plist"

swift scripts/draw-icon.swift "$work/icon.png"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$work/icon.png" --out "$work/ClipFolio.iconset/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z "$double" "$double" "$work/icon.png" --out "$work/ClipFolio.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/ClipFolio.iconset" -o "$app/Contents/Resources/ClipFolio.icns"
cp "$work/icon.png" "$build/ClipFolio.png"

swiftc -target "$(uname -m)-apple-macos26.0" ClipboardSource/main.swift -o "$app/Contents/MacOS/LocalClipboard"
codesign --force --sign - --entitlements ClipboardSource/entitlements.plist "$app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$work/ClipFolio.zip"
digest="$(shasum -a 256 "$work/ClipFolio.zip")"
installer="$build/Install ClipFolio.command"
sed "s/__ARCHIVE_DIGEST__/${digest%% *}/" scripts/installer.sh > "$installer"
base64 -b 76 -i "$work/ClipFolio.zip" >> "$installer"
chmod +x "$installer"
