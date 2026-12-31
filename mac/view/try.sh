#!/bin/bash
# Shares the AI PC's screen and views it on this Mac: mac/view/try.sh HOW [CONTENT [SECONDS [CODEC [MBIT]]]]
#   HOW      offscreen: draws into memory, shows nothing, sends test keys that the PC only counts
#            hidden: the window's whole path without ever showing it
#            count: the same without decoding, for CONTENT `pattern`
#            window: SHOWS A WINDOW AND TAKES THE FOCUS. Run it only when the person at this Mac agreed to that. It only
#            looks: nothing is sent to the PC. Command-Q or the red button closes it.
#            control: the same window, and THIS KEYBOARD AND MOUSE WORK ON THE PC while it has the focus. Run it only when the
#            people at both computers agreed. CONTENT must be `desktop`. Command-Q leaves.
#   CONTENT  desktop, shuffle@60, scroll@60, card@60 or pattern
#   CODEC    hevc420, hevc444 or h264
# The program on the PC starts for this and ends 5 seconds after the viewer, and its task is removed.
# KEPT=NAME runs the programs kept by mac/view/measure.sh keep NAME, to compare two versions, and builds nothing.
# LOSE=30 throws away all packets that come in 30 ms of each second, to try out repairs.
# WISHES=high+medium+low changes the picture's settings during the run, each for an equal part of it. See mac/view/view.blood.
# FIREWALL=1 adds a rule on the PC for the run. The PC is the one in local.env. Run scripts/build-share.sh in this checkout first.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
how=${1:?window, control, hidden, offscreen or count}; content=${2:-desktop}; seconds=${3:-60}; codec=${4:-hevc420}; mbit=${5:-40}
address=$(tailscale ip -4 "${PC#*@}")
mkdir -p out
view=out/view; there="$PC_SCP/src/$PC_NAME/out"
if [ -n "${KEPT:-}" ]; then view=out/kept/$KEPT/view; there="$there/kept/$KEPT"
else blood build bloodmoon.mac.view.main -o out/view > /dev/null; fi
extra=""
[ "$content" = pattern ] && extra="$extra -Here"
case "$how" in
  control) [ "$content" = desktop ] || { echo "control needs desktop" >&2; exit 2; }; extra="$extra -Inject" ;;
  offscreen|count) extra="$extra -NameKeys" ;;
esac
[ "${FIREWALL:-0}" = 1 ] && extra="$extra -Firewall"
log=$(mktemp -t blood-moon)
trap 'rm -f "$log"' EXIT
scp -q win/share/run.ps1 "$PC:$there/share-run.ps1"
ssh "$PC" "powershell -NoProfile -ExecutionPolicy Bypass -File $(printf %s "$there" | tr / '\\')\\share-run.ps1 -Content $content -Seconds $((seconds + 20)) -Mbit $mbit$extra" > "$log" 2>&1 &
host=$!
for _ in $(seq 100); do grep -qE '^ready|report|FAILED' "$log" && break; kill -0 $host 2>/dev/null || break; sleep 0.2; done
# Without our own host the viewer would reach another checkout's, and take its viewer's place.
if ! grep -q '^ready' "$log"; then wait $host || true; echo "no host of ours, so no viewer was started:"; cat "$log"; exit 1; fi
echo "viewer:"
"$view" "$how" "$address" "$seconds" "$codec" "${LOSE:-0}" ${WISHES:-} || echo "the viewer ended with $?"
wait $host || true
echo "host:"
cat "$log"
