#!/bin/bash
# Copies this working tree to the AI PC and builds share.exe there, for mac/view/try.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/to-windows.sh 'call scripts\env.cmd && blood build remote.win.share.main -o ..\..\out\share.exe'
