#!/bin/bash
# Plain numbered UDP packets from the PC to this Mac, to compare with the stream:
#   mac/plain/try.sh tailscale|home MBIT SECONDS [LENGTH [BURST_US [class|real]]]
# `home` goes from one address of the home network to the other, past Tailscale. This Mac only listens, on UDP 24872.
# Build first: scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.plain.main -o out\plain.exe'
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
way=${1:?tailscale or home}; mbit=${2:?Mbit/s}; seconds=${3:?seconds}; length=${4:-1200}; burst=${5:-1000}; hurry=${6:-class}
mkdir -p out
blood build bloodmoon.mac.plain.main -o out/plain > /dev/null
if [ "$way" = tailscale ]; then
  to=$(tailscale ip -4); from=$(tailscale ip -4 "${PC#*@}")
else
  to=$(ipconfig getifaddr "$(route -n get default | awk '/interface/ {print $2}')")
  from=$(ssh "$PC" "powershell -NoProfile -Command \"(Get-NetIPConfiguration | ? IPv4DefaultGateway | select -First 1).IPv4Address.IPAddress\"" | tr -d '\r')
fi
full() { netstat -s -p udp | awk '/full socket buffers/ {print $1}'; }
before=$(full)
out/plain "$to" 24872 "$seconds" "$hurry" & here=$!
sleep 0.5
echo "$way, $mbit Mbit/s, $seconds s, $length bytes, bursts of $burst us, $hurry; Mac load $(uptime | sed 's/.*averages*: //')"
ssh "$PC" "$PC_DIR\\src\\$PC_NAME\\out\\plain.exe $from $to 24872 $mbit $seconds $length $burst"
wait $here
echo "dropped by this Mac for full buffers, all programs: $(($(full) - before))"
