#!/bin/bash
# Builds the soak program and prints its memory while it runs: apps/soak/run.sh [HOURS [VISIT_SECONDS [LOSS_PERMILLE]]].
# The hours are made up. Two hours take about a minute.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
mkdir -p out
blood build bloodmoon.soak.main -o out/soak >/dev/null
out/soak "$@" &
soak=$!
trap 'kill "$soak" 2>/dev/null || true' EXIT
while kill -0 "$soak" 2>/dev/null; do
  echo "$(ps -o etime=,rss= -p "$soak" | awk '{ printf "after %s: %.1f MB", $1, $2 / 1024 }')"
  sleep 5
done
trap - EXIT
wait "$soak"
