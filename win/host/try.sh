#!/bin/bash
# Runs the real host on the PC, supervisor and worker, for a viewer on this Mac that shows nothing:
#   win/host/try.sh SECONDS [desktop|pattern] [block|kill]
# After half of the time this Mac is blocked, or the worker is killed. It uses a list of blocked devices and a log of its own.
# Build bloodmoon-host.exe and bloodmoon-setup.exe into the checkout's out\ on the PC first.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
seconds=${1:?SECONDS}; content=${2:-pattern}; what=${3:-}
there="$PC_DIR\\src\\$PC_NAME\\out"
address=$(tailscale ip -4 "${PC#*@}"); own=$(tailscale ip -4)
mkdir -p out
blood build bloodmoon.mac.view.main -o out/view > /dev/null
scp -q win/host/trial.ps1 "$PC:$PC_SCP/src/$PC_NAME/out/trial.ps1"
extra=""
[ "$content" = desktop ] && extra="$extra -Desktop"
[ "$what" = block ] && extra="$extra -Block $own"
[ "$what" = kill ] && extra="$extra -Kill"
log=$(mktemp -t blood-moon)
trap 'rm -f "$log"' EXIT
ssh "$PC" "powershell -NoProfile -ExecutionPolicy Bypass -File $there\\trial.ps1 -Viewer $seconds$extra" > "$log" 2>&1 &
host=$!
for _ in $(seq 150); do grep -qE '^ready|WRONG' "$log" && break; kill -0 $host 2>/dev/null || break; sleep 0.2; done
echo "viewer:"
out/view "$([ "$content" = desktop ] && echo offscreen || echo count)" "$address" "$((seconds - 3))" hevc420 || echo "the viewer ended with $?"
wait $host || echo "the trial ended with $?"
echo "host:"
cat "$log"
