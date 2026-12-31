#!/bin/bash
# Proof E on the AI PC, from the Mac. Builds there, asks about real devices, and prints labels and verdicts only: no
# address, name or ID. It changes nothing in Tailscale. The expected verdicts come from the Mac's own view.
set -euo pipefail
cd "$(dirname "$0")/../.."
pc=stephen@desktop-ai-stephen
host=$(printf %s "${pc#*@}" | tr '[:upper:]' '[:lower:]')
exe='C:\Users\Stephen\projects\blood-remote\out\prove-who.exe'
list=$(tailscale status --json | jq -r --arg host "$host" '
    .Self.UserID as $me
    | (.Peer | to_entries | map(.value)) as $peers
    | ($peers[] | select((.DNSName | ascii_downcase | split(".")[0]) == $host)) as $h
    | [ (.Self.TailscaleIPs | to_entries[] | "own-MacBook-\(.key)=\(.value)"),
        ($h.TailscaleIPs | to_entries[] | "the-host-itself-\(.key)=\(.value)"),
        "loopback=127.0.0.1",
        ($peers | map(select(.UserID == $me and .ID != $h.ID)) | to_entries[] | "own-other-\(.key)=\(.value.TailscaleIPs[0])"),
        ($peers | map(select(.UserID != $me)) | to_entries[] | "other-persons-\(.key)=\(.value.TailscaleIPs[0])"),
        "unused-Tailscale-address=100.127.255.254", "home-network=192.168.1.1", "internet=192.0.2.1" ]
    | join(" ")')
scripts/to-windows.sh 'call scripts\env.cmd && blood build remote.who.prove.main -o ..\..\out\prove-who.exe'
for mode in door missing supervised; do
    echo "== $mode"
    ssh "$pc" "$exe $mode $list" 2>&1
done

echo "== the same without administrator rights, as the supervisor of milestone 1a runs"
scp -q apps/prove-who/limited.ps1 "$pc:C:/Users/Stephen/projects/blood-remote/out/limited.ps1"
ssh "$pc" "powershell -NoProfile -ExecutionPolicy Bypass -File C:\\Users\\Stephen\\projects\\blood-remote\\out\\limited.ps1 supervised $list" 2>&1
ssh "$pc" 'del C:\Users\Stephen\projects\blood-remote\out\limited.ps1'

echo "== a killed worker comes back, and a killed supervisor takes its worker along"
log=$(mktemp)
trap 'rm -f "$log"' EXIT
ssh "$pc" "$exe hold" >"$log" 2>&1 &
pids() { sed -n "s/^supervisor: $1 \([0-9]*\).*/\1/p" "$log"; }
alive() { ssh "$pc" "tasklist /nh /fo csv /fi \"pid eq $1\" /fi \"imagename eq prove-who.exe\"" | grep -qc prove-who && echo running || echo gone; }
stop() { ssh "$pc" "taskkill /f /fi \"imagename eq prove-who.exe\" /pid $1" >/dev/null; }
sleep 2
supervisor=$(pids pid)
first=$(pids 'worker started, pid')
[ -n "$supervisor" ] && [ -n "$first" ] || { cat "$log"; exit 1; }
echo "supervisor $(alive "$supervisor"), first worker $(alive "$first")"
stop "$first"
sleep 1
second=$(pids 'worker started, pid' | sed -n 2p)
[ -n "$second" ] || { cat "$log"; exit 1; }
echo "after killing the first worker: it is $(alive "$first"), the second is $(alive "$second")"
stop "$supervisor"
sleep 1
echo "after killing the supervisor: it is $(alive "$supervisor"), the second worker is $(alive "$second")"
wait || true
cat "$log"
