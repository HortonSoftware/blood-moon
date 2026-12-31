#!/bin/bash
# Copies this working tree, committed or not, to its own folder on the PC and prints the folder. Anything after the
# name runs there: scripts/to-windows.sh [COMMAND...], for example `scripts/to-windows.sh scripts\\check.cmd`.
# It never deletes on the PC, so a file you removed here stays there until you remove it. Of the website only the
# two folders that the app draws with, and its fonts, go along.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/settings.sh
[ -n "$PC_NAME" ] || { echo "check out a branch first" >&2; exit 1; }
there="$PC_DIR\\src\\$PC_NAME"
work=$(mktemp -d)
trap 'rm -f "$work/$PC_NAME.tgz"; rmdir "$work"' EXIT
{ git ls-files -z -co --exclude-standard -- . ':!website/docs' ':!website/site' ':!website/start' ':!website/workspace.blood' ':!website/package.lock'; git ls-files -z -- website/site/files/fonts; } | while IFS= read -r -d '' f; do if [ -e "$f" ]; then printf '%s\0' "$f"; fi; done |
  COPYFILE_DISABLE=1 tar --null -czf "$work/$PC_NAME.tgz" -T -
ssh "$PC" "if not exist \"$there\\out\" mkdir \"$there\\out\""
scp -q "$work/$PC_NAME.tgz" "$PC:$PC_SCP/src/$PC_NAME.tgz"
ssh "$PC" "cd /d \"$there\" && tar -xzf ..\\$PC_NAME.tgz && del ..\\$PC_NAME.tgz"
echo "$there"
if [ $# -gt 0 ]; then ssh "$PC" "cd /d \"$there\" && $*"; fi
