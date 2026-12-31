#!/bin/bash
# Makes the files of a release on our own computers, and publishes nothing: scripts/release.sh [mac|windows] [--try]
#
#   out/release/Blood-Moon-Mac.dmg              Apple silicon, signed, notarized, stapled
#   out/release/Blood-Moon-Windows-Setup.exe    the host and its setup in one file, not signed
#   out/release/SHA256SUMS.txt
#
# The names never change, because the website links to releases/latest/download/NAME. Without a word it makes both. --try also
# takes work that isn't committed. The Mac part needs a "Developer ID Application" certificate in the keychain and
# NOTARY_PROFILE; the Windows part needs the PC of local.env. Nothing is installed or opened, on either computer.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
what=both; try=""
for word in "$@"; do
  case "$word" in
    mac|windows) what=$word ;;
    --try) try=1 ;;
    *) echo "usage: scripts/release.sh [mac|windows] [--try]" >&2; exit 2 ;;
  esac
done
if [ -z "$try" ] && [ -n "$(git status --porcelain)" ]; then echo "commit first, or use --try" >&2; exit 1; fi
version=$(scripts/version.sh)
to=out/release
mkdir -p "$to"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
compiler="$(dirname "$(readlink -f "$(command -v blood)")")"

# Sends one file to Apple and waits. Apple's own words are shown when it says no.
notarize() {
  xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait --timeout 60m --output-format plist > "$work/answer.plist" || true
  local state id
  state=$(plutil -extract status raw "$work/answer.plist" 2>/dev/null || echo "no answer")
  echo "Apple: $state ($(basename "$1"))"
  if [ "$state" != Accepted ]; then
    if id=$(plutil -extract id raw "$work/answer.plist" 2>/dev/null); then xcrun notarytool log "$id" --keychain-profile "$NOTARY_PROFILE" >&2 || true; fi
    return 1
  fi
}

mac() {
  local dmg="$to/Blood-Moon-Mac.dmg" app="$work/disk/Blood Moon.app" who
  [ -n "${NOTARY_PROFILE:-}" ] || { echo "NOTARY_PROFILE is missing: see local.env.example" >&2; return 1; }
  who=$(security find-identity -v -p codesigning | sed -n 's/^ *[0-9]*) \([0-9A-F]\{40\}\) "Developer ID Application: .*/\1/p' | head -1)
  [ -n "$who" ] || { echo "no Developer ID Application certificate in the keychain" >&2; return 1; }
  rm -f "$dmg"
  scripts/build-app.sh > /dev/null
  mkdir "$work/disk"
  ditto "out/Blood Moon.app" "$app"
  xattr -cr "$app"
  codesign --force --options runtime --timestamp --sign "$who" "$app"
  codesign --verify --strict "$app"
  # The app gets its own ticket, so that it also opens for the first time without a network.
  ditto -c -k --keepParent "$app" "$work/app.zip"
  notarize "$work/app.zip"
  xcrun stapler staple -q "$app"
  ln -s /Applications "$work/disk/Applications"
  hdiutil create -quiet -fs HFS+ -format UDZO -volname "Blood Moon" -srcfolder "$work/disk" "$work/new.dmg"
  codesign --force --timestamp --sign "$who" "$work/new.dmg"
  notarize "$work/new.dmg"
  xcrun stapler staple -q "$work/new.dmg"
  mac_check "$work/new.dmg"
  mv "$work/new.dmg" "$dmg"
}

# What a person gets: the disk as Gatekeeper sees it, and the app on it.
mac_check() {
  local at="$work/seen" app fine=0
  spctl --assess --type open --context context:primary-signature "$1"
  xcrun stapler validate -q "$1"
  mkdir "$at"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$at" "$1"
  app="$at/Blood Moon.app"
  { spctl --assess --type execute "$app" && xcrun stapler validate -q "$app" && codesign --verify --strict --deep "$app" &&
    [ "$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")" = "$version" ] &&
    [ "$(lipo -archs "$app/Contents/MacOS/Blood Moon")" = arm64 ] && [ -f "$app/Contents/Resources/notices/LICENSE" ] &&
    # It starts from the disk with all its limits on. `check` never shows the window.
    "$app/Contents/MacOS/Blood Moon" check 3 2> "$work/said" && grep -q "fonts: the app's own" "$work/said"; } || fine=1
  hdiutil detach -quiet "$at"
  [ $fine = 0 ] || { echo "the app on the disk is not right" >&2; cat "$work/said" >&2 2>/dev/null || true; return 1; }
}

windows() {
  local exe="$to/Blood-Moon-Windows-Setup.exe" there="$PC_SCP/src/$PC_NAME/out" f
  rm -f "$exe"
  scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.host.main -o out\bloodmoon-host.exe && blood build bloodmoon.win.setup.main -o out\bloodmoon-setup.exe && blood build bloodmoon.win.single.main -o out\bloodmoon-single.exe' > /dev/null
  for f in host setup single; do scp -q "$PC:$there/bloodmoon-$f.exe" "$work/"; done
  # All licences in the one file that setup copies.
  for f in LICENSE THIRD-PARTY-NOTICES.md "$compiler/LICENSE" "$compiler/THIRD-PARTY-NOTICES.md" "$compiler/UNICODE-LICENSE.txt"; do
    case "$f" in "$compiler"/*) printf '\n\n---- Blood: %s ----\n\n' "$(basename "$f")" ;; *) printf '\n\n---- Blood Moon: %s ----\n\n' "$f" ;; esac
    cat "$f"
  done > "$work/THIRD-PARTY-NOTICES.md"
  # A new Windows has none of these.
  for f in host setup single; do
    if strings -a "$work/bloodmoon-$f.exe" | grep -qiE '^(vcruntime|msvcp)[0-9_]*\.dll$'; then echo "bloodmoon-$f.exe needs Microsoft's runtime beside it" >&2; return 1; fi
  done
  blood build bloodmoon.packer.main -o out/packer > /dev/null
  out/packer "$work/bloodmoon-single.exe" "$work/new.exe" "$work/bloodmoon-host.exe" "$work/bloodmoon-setup.exe" "$work/THIRD-PARTY-NOTICES.md"
  scp -q "$work/new.exe" "$PC:$there/Blood-Moon-Windows-Setup.exe"
  scp -q win/single/trial.ps1 "$PC:$there/single-trial.ps1"
  ssh "$PC" "powershell -NoProfile -ExecutionPolicy Bypass -File $PC_DIR\\src\\$PC_NAME\\out\\single-trial.ps1 -Version $version"
  mv "$work/new.exe" "$exe"
  chmod 644 "$exe"
}

rm -f "$to/SHA256SUMS.txt"
case "$what" in both) mac; windows ;; *) "$what" ;; esac
(cd "$to" && shasum -a 256 Blood-Moon-* > SHA256SUMS.txt && cat SHA256SUMS.txt)
