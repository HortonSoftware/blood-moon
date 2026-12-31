#!/bin/bash
# Opens the viewer's window with a clip in it: mac/proof/open-window.sh [CLIP [hevc420|hevc444|h264] [bt709|bt601] [limited|full]]
# IT SHOWS A WINDOW AND TAKES THE FOCUS. Run it only when the person at this Mac agreed to that.
# Every key and button is written to this terminal. Command-Q or the red button closes it, and then the numbers come.
set -euo pipefail
cd "$(dirname "$0")/../.."
. scripts/env.sh
mkdir -p out
blood build bloodmoon.mac.proof.main -o out/proof
if [ $# -eq 0 ]; then
  if [ -f out/clips/nv_2160.clip ]; then set -- out/clips/nv_2160.clip; else set -- mac/decode/clips/plain.clip; fi
fi
exec out/proof window "$@"
