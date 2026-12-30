#!/bin/zsh
# Build locally by default. Only --release sends a signed DMG to Apple.
set -euo pipefail
cd "${0:A:h}"

fail() { print -u2 -- "$1"; exit 1; }
mode=${1:---preview}
[[ $# -le 1 && ($mode == --preview || $mode == --release) ]] ||
  fail "Usage: ./package-dmg.sh [--preview | --release]"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
[[ "$version" == <->.<->.<-> ]] || fail "Expected a numeric X.Y.Z app version."
grep -Fqx "    version: \"$version\"" package.blood || fail "Blood and app versions differ."
name="OpenNaga-$version-arm64"
if [[ $mode == --release ]]; then
  identity=${OPENNAGA_DEVELOPER_ID:-}
  profile=${OPENNAGA_NOTARY_PROFILE:-}
  [[ $identity == "Developer ID Application: "* && -n $profile ]] ||
    fail "Set OPENNAGA_DEVELOPER_ID to the full Developer ID Application name and OPENNAGA_NOTARY_PROFILE to a Keychain profile."
  security find-identity -v -p codesigning | grep -F "\"$identity\"" >/dev/null ||
    fail "No matching Developer ID Application identity in Keychain."
  [[ ! -e dist/$name.dmg && ! -e dist/$name.dmg.sha256 ]] ||
    fail "Release artifact exists. Archive the old files or bump the version."
  blood test --engine native
  blood check
  blood lint
else
  name="$name-preview"
  print "Local preview only. The app will be signed ad hoc."
fi

mkdir -p dist
work=$(mktemp -d "$PWD/dist/.package.XXXXXXXX")
mountpoint="$work/mounted"
mounted=0
cleanup() {
  if (( mounted )); then
    hdiutil detach "$mountpoint" || { print -u2 "Eject $mountpoint before cleaning $work"; return 1; }
  fi
  rm -rf -- "$work"
}
trap cleanup EXIT
stage="$work/contents"
app="$stage/OpenNaga.app"
image="$work/$name.dmg"
OPENNAGA_SIGN_IDENTITY=- ./build.sh "$app"
[[ $(lipo -archs "$app/Contents/MacOS/OpenNaga") == arm64 ]] ||
  fail "This package targets Apple silicon only."
target=$(otool -l "$app/Contents/MacOS/OpenNaga" | awk '$1 == "minos" {print $2}')
[[ $target == "$(plutil -extract LSMinimumSystemVersion raw "$app/Contents/Info.plist")" ]] ||
  fail "The executable's deployment target ($target) differs from Info.plist."
print "Verified arm64 deployment target macOS $target"
if [[ $mode == --release ]]; then
  plutil -replace CFBundleIdentifier -string io.github.ivan-angjelkoski.OpenNaga "$app/Contents/Info.plist"
  codesign --force --options runtime --timestamp --sign "$identity" "$app"
  codesign --verify --deep --strict "$app"
fi
ln -s /Applications "$stage/Applications"

# Older macOS releases use hdiutil for creating disk images.
disk_help=$(diskutil image create from --help 2>&1 || true)
if [[ "$disk_help" == *--volumeName* ]]; then
  diskutil image create from --format ULFO --volumeName OpenNaga "$stage" "$image"
else
  hdiutil create -fs APFS -format ULFO -volname OpenNaga -srcfolder "$stage" "$image"
fi

if [[ $mode == --release ]]; then
  codesign --sign "$identity" --timestamp --identifier io.github.ivan-angjelkoski.OpenNaga.dmg "$image"
  notary_args=(--keychain-profile "$profile")
  if [[ -n ${OPENNAGA_NOTARY_KEYCHAIN:-} ]]; then
    notary_args+=(--keychain "$OPENNAGA_NOTARY_KEYCHAIN")
  fi
  xcrun notarytool submit "$image" "${notary_args[@]}" --wait \
    --output-format json --no-progress > "$work/result.json" || { cat "$work/result.json" >&2; exit 1; }
  cat "$work/result.json"
  [[ $(plutil -extract status raw "$work/result.json") == Accepted ]] ||
    fail "Notarization failed. Check the notarytool submission log."
  xcrun stapler staple "$image"
  xcrun stapler validate "$image"
  codesign --verify --strict "$image"
  spctl --assess --type open --context context:primary-signature --verbose=2 "$image"
fi

# Check what the recipient will actually copy without launching another remapper.
hdiutil verify "$image" -quiet
hdiutil attach -readonly -nobrowse -mountpoint "$mountpoint" "$image"
mounted=1
[[ -L "$mountpoint/Applications" && $(readlink "$mountpoint/Applications") == /Applications ]] ||
  fail "Invalid Applications shortcut."
ditto "$mountpoint/OpenNaga.app" "$work/OpenNaga.app"
codesign --verify --deep --strict "$work/OpenNaga.app"
cmp "$app/Contents/MacOS/OpenNaga" "$work/OpenNaga.app/Contents/MacOS/OpenNaga"
if [[ $mode == --release ]]; then
  spctl --assess --type execute --verbose=2 "$work/OpenNaga.app"
fi
# Exercise the copied binary, including hardened runtime in release builds.
(cd "$work" && ./OpenNaga.app/Contents/MacOS/OpenNaga --smoke)
hdiutil detach "$mountpoint"
mounted=0
(cd "$work" && shasum -a 256 "$name.dmg" > "$name.dmg.sha256")
mv "$image" "$image.sha256" dist/
print "Created dist/$name.dmg and dist/$name.dmg.sha256"
