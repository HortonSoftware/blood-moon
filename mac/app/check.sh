#!/bin/bash
# Runs the whole app against the PC of local.env without ever showing its window: mac/app/check.sh [CONTENT [SECONDS [hevc420 | CHOICES]]]
# It finds the PC in Tailscale's list, asks whether it shares its screen, opens it and says what happens. Nothing is sent to
# the PC but the session itself: no key and no pointer. CONTENT is as in mac/view/try.sh. CHOICES, such as high+low+20/30/1440/h264, are picked in the settings one after the other in equal parts of the time. hevc420 allows only that, and else it is what the app takes by itself. The program on the PC starts for
# this and ends by itself. Run scripts/build-share.sh in this checkout first. HOST_SECONDS ends the program there earlier.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
content=${1:-card@60}; seconds=${2:-25}
scripts/build-app.sh > /dev/null
app="out/Blood Moon.app/Contents/MacOS/Blood Moon"
log=$(mktemp -t blood-moon)
trap 'rm -f "$log"' EXIT
scp -q win/share/run.ps1 "$PC:$PC_SCP/src/$PC_NAME/out/share-run.ps1"
ssh "$PC" "powershell -NoProfile -ExecutionPolicy Bypass -File $PC_DIR\\src\\$PC_NAME\\out\\share-run.ps1 -Content $content -Seconds ${HOST_SECONDS:-$((seconds + 5))} -Mbit 40" > "$log" 2>&1 &
host=$!
for _ in $(seq 100); do grep -qE '^ready|report|FAILED|throw' "$log" && break; kill -0 $host 2>/dev/null || break; sleep 0.2; done
# The host that answers must be ours. Another checkout's would lose its session to us.
if ! grep -q '^ready' "$log"; then wait $host || true; cat "$log" >&2; exit 1; fi
uptime
# TAKEOVER=1 opens the same screen a second time after 12 seconds, so the first has to give way.
if [ "${TAKEOVER:-0}" = 1 ]; then
  (sleep 12; "$app" check $((seconds - 14)) "${PC#*@}" 2>&1 | sed 's/^/second: /') &
  second=$!
fi
"$app" check "$seconds" "${PC#*@}" ${3:-} &
first=$!
# PAUSE=1 stops the app for 5 seconds, so both ends think that the connection broke.
if [ "${PAUSE:-0}" = 1 ]; then
  sleep 6; kill -STOP "$first"; sleep 5; kill -CONT "$first"
fi
wait "$first" || echo "the app ended with $?"
[ -z "${second:-}" ] || wait "$second" || true
wait $host || true
echo "host:"
cat "$log"
