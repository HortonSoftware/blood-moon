#!/bin/bash
# Counts the pictures that this Mac's screen gives: mac/capproof/try.sh screens | pointer SECONDS | capture SECONDS [full] [pointer] [lines=N] [rate=N] [screen=N] [hold=N]
# `screens` needs nothing. `capture` NEEDS THE PERMISSION to record the screen, for the program that this is started from, and it turns a dark display on. Without the permission it ends at once.
# `pointer` asks for the system's pointer. Run the last two only when the person at this Mac agreed to that. No picture is kept or written anywhere.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
mkdir -p out
blood build bloodmoon.mac.capproof.main -o out/capproof
exec out/capproof "$@"
