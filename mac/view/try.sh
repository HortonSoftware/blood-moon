#!/bin/bash
# Shares the AI PC's screen and views it on this Mac: mac/view/try.sh HOW [CONTENT [SECONDS [CODEC [MBIT]]]]
#   HOW      offscreen: draws into memory, shows nothing, sends test keys that the PC only counts
#            hidden: the window's whole path without ever showing it
#            count: the same without decoding, for CONTENT `pattern`
#            window: SHOWS A WINDOW AND TAKES THE FOCUS. Run it only when the person at this Mac agreed to that. It only
#            looks: nothing is sent to the PC. Command-Q or the red button closes it.
#   CONTENT  desktop, shuffle@60, scroll@60, card@60 or pattern
#   CODEC    hevc420, hevc444 or h264
# The program on the PC starts for this and ends 5 seconds after the viewer, and its task is removed.
# FIREWALL=1 adds a rule on the PC for the run. PC=user@name is the PC.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
how=${1:?window, hidden, offscreen or count}; content=${2:-desktop}; seconds=${3:-60}; codec=${4:-hevc420}; mbit=${5:-40}
pc=${PC:-stephen@desktop-ai-stephen}
address=$(tailscale ip -4 "${pc#*@}")
mkdir -p out
blood build remote.mac.view.main -o out/view > /dev/null
extra=""
[ "$content" = pattern ] && extra="$extra -Here"
[ "${FIREWALL:-0}" = 1 ] && extra="$extra -Firewall"
log=$(mktemp -t blood-remote)
trap 'rm -f "$log"' EXIT
scp -q win/share/run.ps1 "$pc:C:/Users/Stephen/projects/blood-remote/out/share-run.ps1"
ssh "$pc" "powershell -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\Stephen\\projects\\blood-remote\\out\\share-run.ps1 -Content $content -Seconds $((seconds + 20)) -Mbit $mbit$extra" > "$log" 2>&1 &
host=$!
for _ in $(seq 100); do grep -qE '^ready|report|FAILED' "$log" && break; kill -0 $host 2>/dev/null || break; sleep 0.2; done
echo "viewer:"
out/view "$how" "$address" "$seconds" "$codec" || echo "the viewer ended with $?"
wait $host || true
echo "host:"
cat "$log"
