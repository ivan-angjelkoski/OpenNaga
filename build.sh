#!/bin/zsh
set -eu
cd "$(dirname "$0")"
app=OpenNaga.app
identity="${OPENNAGA_SIGN_IDENTITY:-${NAGA_SIGN_IDENTITY:-}}"
if [[ -z "$identity" && -f .signing-identity ]]; then
  identity="$(cat .signing-identity)"
fi
identity="${identity:--}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp assets/OpenNaga.icns assets/trinity.png "$app/Contents/Resources/"
blood build -o "$app/Contents/MacOS/OpenNaga"
codesign --force --timestamp=none -s "$identity" "$app"
codesign --verify --deep --strict "$app"
