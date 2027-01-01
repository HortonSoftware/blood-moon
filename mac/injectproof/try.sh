#!/bin/bash
# The helper with real processes: a host that is killed, one that hangs, one that ends in order, and one that launchd kills.
# Nothing is pressed and nothing is shown: both sides write into files what they would press.
#   blood build bloodmoon.mac.injectproof.main -o out/injectproof && mac/injectproof/try.sh out/injectproof
# `launchd` as a second word adds the last one, which gives launchd a job for some seconds and takes it away again.
set -u
program="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
base="$(mktemp -d "${TMPDIR:-/tmp}/injectproof.XXXXXX")"
bad=0
ends='-Left1 -0 -56 '

# Waits up to $3 tenths of a second until file $1 has the line $2.
has() { local i=0; while [ "$i" -lt "$3" ]; do grep -qx -e "$2" "$1" 2>/dev/null && return 0; sleep 0.1; i=$((i + 1)); done; return 1; }
# What the helper let go of, on one line.
let_go() { grep -e '^-' "$1/helper.log" 2>/dev/null | tr '\n' ' '; }
say() { if [ "$2" = "$3" ]; then echo "ok   $1: $2"; else echo "BAD  $1: $2, and not $3"; bad=1; fi; }
host() { mkdir "$base/$1"; "$program" host "$base/$1" "$2" & pid=$!; has "$base/$1/host.log" pressed 100 || { echo "BAD  $1: no helper"; bad=1; }; }

host killed 60
kill -9 "$pid"; wait "$pid" 2>/dev/null
has "$base/killed/helper.log" ends 50; say 'killed, and the helper ended' "$?" 0
# Nobody can say here what is down, so each is sent once more.
say 'killed' "$(let_go "$base/killed")" "$ends$ends"

host hangs 60
kill -STOP "$pid"; sleep 2
say 'hangs for 2 seconds' "$(let_go "$base/hangs")" ''
sleep 2.5
say 'hangs for 4.5 seconds' "$(let_go "$base/hangs")" "$ends"
kill -9 "$pid"; wait "$pid" 2>/dev/null
has "$base/hangs/helper.log" ends 50; say 'killed after that, and the helper ended' "$?" 0

host ends 4
sleep 3
say 'lives for more than 3 seconds' "$(let_go "$base/ends")" ''
wait "$pid"
has "$base/ends/helper.log" ends 50; say 'ended in order, and the helper too' "$?" 0
say 'the host let go of all itself' "$(grep -e '^-' "$base/ends/host.log" | tr '\n' ' ')" "$ends"

if [ "${2:-}" = launchd ]; then
  mkdir "$base/launchd"
  label="bloodmoon-injectproof-$$"
  launchctl submit -l "$label" -- "$program" host "$base/launchd" 60
  has "$base/launchd/host.log" pressed 100; say 'a job of launchd has its helper' "$?" 0
  launchctl remove "$label"
  has "$base/launchd/helper.log" ends 100; say 'launchd ended the job, and the helper outlived it' "$?" 0
  say 'launchd' "$(let_go "$base/launchd")" "$ends$ends"
fi
echo "logs: $base"
exit "$bad"
