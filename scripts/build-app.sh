#!/bin/bash
# Builds out/Blood Moon.app for this Mac: program, icon, fonts and notices, signed without an identity, so it runs on this
# Mac only. Nothing is installed or opened.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
mkdir -p out
blood build bloodmoon.mac.app.main -o out/app > /dev/null
blood build bloodmoon.mac.bundle.main -o out/bundle > /dev/null
out/bundle out/app out "$(dirname "$(readlink -f "$(command -v blood)")")"
app="out/Blood Moon.app"
chmod -R go+rX "$app"
plutil -lint -s "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app" 2>/dev/null
codesign --verify --strict "$app"
echo "$app"
