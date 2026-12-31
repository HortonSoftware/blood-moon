#!/bin/bash
# Copies this working tree, committed or not, to its own folder on the AI PC and prints the folder. Anything after the
# name runs there: scripts/to-windows.sh [COMMAND...], for example `scripts/to-windows.sh scripts\\check.cmd`.
# It never deletes on the PC, so a file you removed here stays there until you remove it.
set -euo pipefail
cd "$(dirname "$0")/.."
pc=stephen@desktop-ai-stephen
name=$(git branch --show-current | tr '/' '-')
[ -n "$name" ] || { echo "check out a branch first" >&2; exit 1; }
root='C:\Users\Stephen\projects\blood-remote'
work=$(mktemp -d)
trap 'rm -f "$work/$name.tgz"; rmdir "$work"' EXIT
git ls-files -z -co --exclude-standard | COPYFILE_DISABLE=1 tar --null -czf "$work/$name.tgz" -T -
ssh "$pc" "if not exist $root\\src\\$name mkdir $root\\src\\$name"
scp -q "$work/$name.tgz" "$pc:C:/Users/Stephen/projects/blood-remote/src/$name.tgz"
ssh "$pc" "cd /d $root\\src\\$name && tar -xzf ..\\$name.tgz && del ..\\$name.tgz"
echo "$root\\src\\$name"
if [ $# -gt 0 ]; then ssh "$pc" "cd /d $root\\src\\$name && $*"; fi
