#!/bin/bash
# The website, which is a workspace of its own: scripts/website.sh check, or scripts/website.sh build [-- --dev].
# `build` writes website/docs. It needs wasm-ld (`brew install lld`).
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
cd website
case "${1:-}" in
  check) blood check --all-errors; blood lint; blood test ;;
  build) shift; blood run start.main "$@" ;;
  *) echo "usage: scripts/website.sh check | build [-- --dev]" >&2; exit 2 ;;
esac
