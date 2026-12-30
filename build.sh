#!/bin/zsh
set -eu
cd "$(dirname "$0")"
# Packaging supplies an isolated destination so a running copy stays untouched.
app="${1:-OpenNaga.app}"
identity="${OPENNAGA_SIGN_IDENTITY:-${NAGA_SIGN_IDENTITY:-}}"
if [[ -z "$identity" && -f .signing-identity ]]; then
  identity="$(cat .signing-identity)"
fi
identity="${identity:--}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
cp assets/OpenNaga.icns assets/trinity.png "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/LICENSE"
blood build -o "$app/Contents/MacOS/OpenNaga"
codesign --force --timestamp=none -s "$identity" "$app"
codesign --verify --deep --strict "$app"
