#!/bin/bash
# A whole host as a process of its own, with everything that launchd and the switch do to it. Nothing real is shared: its picture is made up, its permissions and its Tailscale are files,
# and it listens at 127.0.0.1 only.
#   blood build bloodmoon.mac.shareproof.main -o out/share && mac/shareproof/try.sh out/share
set -u
program="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
base="$(mktemp -d "${TMPDIR:-/tmp}/share-trial.XXXXXX")"
port="${2:-24931}"
bad=0
say() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "BAD  $1: $2, and not $3"; bad=1; fi; }
# The host's own word for how it is, for example "ready ".
word() { sed -n 4p "$base/status" 2>/dev/null; }
# Waits up to $2 tenths of a second until it says $1.
says() { local i=0; while [ "$i" -lt "$2" ]; do [ "$(word)" = "$1" ] && return 0; sleep 0.1; i=$((i + 1)); done; echo "     it says: $(word)"; return 1; }
begin() { "$program" trial "$base" "$port" & pid=$!; }
ended() { wait "$pid" 2>/dev/null; code=$?; }
look() { "$program" look "$1" "$port" > "$base/look.txt" 2>&1; }
wish() { printf '%s\n' "$1" > "$base/wish"; }

begin; ended; say 'without a wish it ends at once' "$code" 0
say 'and leaves nothing behind' "$(ls "$base")" ''
wish on
begin; says 'ready ' 50; say 'with a wish the port opens' "$?" 0
"$program" trial "$base" "$port" 2>/dev/null; say 'a second host gives way' "$?" 75
look 3; say 'a viewer gets pictures' "$?" 0
says 'ready ' 50; say 'ready again after it' "$?" 0
"$program" look 8 "$port" > "$base/look2.txt" 2>&1 & viewer=$!
says 'connected This Mac' 50; say 'the status names the device' "$?" 0
kill -TERM "$pid"; ended; say 'SIGTERM with the wish on' "$code" 75
say 'the last status is not a connected one' "$(word)" 'starting '
wait "$viewer"; grep -q 'ByeWhy.Stopping' "$base/look2.txt"; say 'the viewer heard a goodbye' "$?" 0

begin; says 'ready ' 50; wish off; kill -TERM "$pid"; ended; say 'SIGTERM with the wish off' "$code" 0
wish on; begin; says 'ready ' 50; wish off; ended; say 'switched off' "$code" 0
wish on; begin; says 'ready ' 50; wish renew; ended; say 'a new one is wished for' "$code" 0
wish on

"$program" share-nothing 2>/dev/null; say 'unknown words do nothing' "$?" 2
echo none > "$base/rights"; begin; says 'missing screen' 50; say 'without a permission it says which' "$?" 0
look 2; say 'and the port is shut' "$?" 1
echo screen > "$base/rights"; says 'missing keys' 80; say 'then the other one' "$?" 0
echo both > "$base/rights"; ended; say 'once both are there a new process is needed' "$code" 75

begin; says 'ready ' 50
echo other > "$base/home"; says 'other-account ' 250; say 'another Tailscale account shuts the port' "$?" 0
look 2; say 'and nobody gets in' "$?" 1
rm "$base/home"; says 'ready ' 80; say 'the owner is back' "$?" 0

"$program" look 12 "$port" > "$base/look3.txt" 2>&1 & viewer=$!
says 'connected This Mac' 50; kill -STOP "$pid"; sleep 4; kill -CONT "$pid"; wait "$viewer"
say 'stopped for four seconds, the same session goes on' "$(grep -c 'resumed: false' "$base/look3.txt")" 1
say 'and it came back to it' "$(grep -c 'resumed: true' "$base/look3.txt")" 1

for _ in 1 2 3; do kill -KILL "$pid"; ended; rm -f "$base/status"; begin; says 'ready ' 30 >/dev/null; done
say 'after three crashes it stays shut and says so' "$(word)" 'failed '
look 2; say 'and the port is shut' "$?" 1
wish off; ended; say 'switched off after that' "$code" 0
wish on; begin; says 'ready ' 50; say 'and switched on it works again' "$?" 0
for _ in 1 2 3; do kill -KILL "$pid"; ended; rm -f "$base/status"; begin; says 'ready ' 30 >/dev/null; done
kill -KILL "$pid"; ended; wish off; wish on; begin; says 'ready ' 50; say 'also when no host lived to hear of it' "$?" 0
kill -TERM "$pid"; ended

"$program" share-port 2>/dev/null; "$program" sim 60 "$port" here 2>/dev/null & other=$!; sleep 1
begin; says 'port-taken ' 50; say 'another program has the port' "$?" 0
kill -TERM "$other"; wait "$other"; says 'ready ' 80; say 'and it opens once that one is gone' "$?" 0
kill -TERM "$pid"; ended

mkdir "$base/shut"; cp "$base/wish" "$base/shut/wish"; chmod 500 "$base/shut"
"$program" trial "$base/shut" "$port"; say 'where no status can be written nothing is shared' "$?" 0
chmod 700 "$base/shut"
say 'only the person may read the files' "$(stat -f '%Lp' "$base/status" "$base/running" "$base/host.log" | sort -u)" 600
say 'no name and no address in the log' "$(grep -c 'This Mac\|127\.0\|CNTRL' "$base/host.log")" 0
echo "logs: $base"
exit "$bad"
