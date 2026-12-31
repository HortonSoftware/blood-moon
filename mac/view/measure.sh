#!/bin/bash
# Runs try.sh with the same arguments and counts, around it, where packets can get lost:
#   this Mac's UDP datagrams dropped because a program's buffer was full (all programs, Tailscale's included),
#   what Tailscale dropped or relayed on both computers, and how busy both computers were.
# It also pings the PC through Tailscale and the router, once every 0.5 seconds. Everything goes to out/runs/NAME.txt.
#   mac/view/measure.sh NAME HOW CONTENT SECONDS [CODEC [MBIT]]
#   HOW is as in try.sh, or `app`: then the whole app does it, through mac/app/check.sh.
#   mac/view/measure.sh keep NAME       keeps the two programs built last as NAME, for KEPT=NAME
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
if [ "$1" = keep ]; then
  mkdir -p "out/kept/$2"; cp out/view "out/kept/$2/view"
  here="$PC_DIR\\src\\$PC_NAME\\out"
  ssh "$PC" "(if not exist \"$here\\kept\\$2\" mkdir \"$here\\kept\\$2\") & copy /y \"$here\\share.exe\" \"$here\\kept\\$2\\share.exe\""
  exit
fi
name=$1; shift
mkdir -p out/runs
to=out/runs/$name.txt
work=$(mktemp -d -t blood-moon)
pids=()
finish() { for p in ${pids[@]+"${pids[@]}"}; do kill "$p" 2>/dev/null || true; done; rm -rf "$work"; }
trap finish EXIT
wanted='derp|queue_full|reason="error"|inbound_dropped|direct_ipv[46]"'
count() {
  netstat -s -p udp | awk '/full socket buffers/ {print "mac_udp_buffer_full", $1} /datagrams received/ {print "mac_udp_received", $1}'
  tailscale metrics print | grep -E "$wanted" | grep '^[^#].*packets' | sed 's/^/mac_/' || true
  ssh "$PC" 'tailscale metrics print' | tr -d '\r' | grep -E "$wanted" | grep '^[^#].*packets' | sed 's/^/pc_/' || true
}
count > "$work/a"
address=$(tailscale ip -4 "${PC#*@}")
router=$(route -n get default | awk '/gateway/ {print $2}')
ping -i 0.5 "$address" > "$work/ping-pc" & pids+=($!)
ping -i 0.5 "$router" > "$work/ping-router" & pids+=($!)
(while :; do uptime | sed 's/.*averages*: //' | cut -d' ' -f1; sleep 5; done) > "$work/load" & pids+=($!)
ssh "$PC" "typeperf \"\\Processor(_Total)\\% Processor Time\" -si 5 -sc $((${3:-60} / 5))" > "$work/pc-load" & pids+=($!)
if [ "$1" = app ]; then mac/app/check.sh "$2" "$3" ${4:-} > "$work/run" 2>&1 || true
else mac/view/try.sh "$@" > "$work/run" 2>&1 || true; fi
count > "$work/b"
{
  echo "$name: $* ${KEPT:+kept $KEPT} $(date '+%-I:%M %p')"
  cat "$work/run"
  echo "around it:"
  awk 'NR==FNR {a[$1]=$2; next} $2 != a[$1] {print "  " $1, "+" $2 - a[$1]}' "$work/a" "$work/b"
  echo "  Mac load (1 minute), every 5 s: $(tr '\n' ' ' < "$work/load")"
  echo "  PC processor %, every 5 s: $(grep -E '^"[0-9]' "$work/pc-load" | tr -d '"\r' | cut -d, -f2 | cut -d. -f1 | tr '\n' ' ')"
  for p in pc router; do
    echo "  ping $p: $(awk -F'time=' '/time=/ {print $2+0}' "$work/ping-$p" | sort -n | awk '{v[NR]=$1} END {if (NR) printf "n=%d median=%.1f p95=%.1f worst=%.1f ms", NR, v[int((NR+1)/2)], v[int((NR*95+99)/100)], v[NR]}'), no answer $(grep -c timeout "$work/ping-$p" || true)"
  done
} > "$to"
cat "$to"
