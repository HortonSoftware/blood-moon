#!/bin/bash
# OPENS THE APP: a visible window that takes the focus. Run it only when the person at this Mac is there for it.
#   mac/app/open.sh look      this Mac only looks. No key and no pointer goes to the PC
#   mac/app/open.sh control   THIS KEYBOARD AND POINTER WORK ON THE PC while its screen is open and has the focus. Run it only
#                             when the people at both computers agreed
# Click the PC in the list. Command-Q leaves its screen, and once more the app. The program on the PC starts for this and ends
# with the app, 5 seconds after a screen was left, or after two hours. After it ended, run this again. Run
# scripts/build-share.sh in this checkout first.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
extra=""; args=""
case "${1:-}" in
  look) args="--args look" ;;
  control) extra="-Inject" ;;
  *) echo "usage: mac/app/open.sh look | control" >&2; exit 2 ;;
esac
scripts/build-app.sh > /dev/null
run="powershell -NoProfile -ExecutionPolicy Bypass -File $PC_DIR\\src\\$PC_NAME\\out\\share-run.ps1"
log=$(mktemp -t blood-moon)
scp -q win/share/run.ps1 "$PC:$PC_SCP/src/$PC_NAME/out/share-run.ps1"
ssh "$PC" "$run -Content desktop -Seconds 7200 -Mbit 40 $extra" > "$log" 2>&1 &
host=$!
finish() { ssh "$PC" "$run -Stop" || true; wait "$host" || true; tail -1 "$log"; rm -f "$log"; }
trap finish EXIT
for _ in $(seq 100); do grep -qE '^ready|report|FAILED' "$log" && break; kill -0 "$host" 2>/dev/null || break; sleep 0.2; done
# Without our own host the app would find another checkout's.
if ! grep -q '^ready' "$log"; then cat "$log" >&2; exit 1; fi
open -n -W "out/Blood Moon.app" $args
