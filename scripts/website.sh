#!/bin/bash
# The website, which is a workspace of its own: scripts/website.sh check | build [-- --dev] | branch.
# `branch` puts the committed website/docs, and nothing else, on the local branch gh-pages, which GitHub Pages can serve.
# `build` writes website/docs. It needs wasm-ld (`brew install lld`).
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
cd website
case "${1:-}" in
  check) blood check --all-errors; blood lint; blood test ;;
  build) shift; blood run start.main "$@" ;;
  branch)
    tree=$(git rev-parse HEAD:website/docs)
    old=$(git rev-parse -q --verify refs/heads/gh-pages || true)
    if [ -n "$old" ] && [ "$(git rev-parse "$old^{tree}")" = "$tree" ]; then echo "gh-pages is up to date"; exit; fi
    new=$(git commit-tree "$tree" ${old:+-p "$old"} -m "The website, from $(git rev-parse --short HEAD)" ${TRAILER:+-m "$TRAILER"})
    git update-ref refs/heads/gh-pages "$new" "${old:-}"
    echo "gh-pages is now $(git rev-parse --short "$new"), not pushed" ;;
  *) echo "usage: scripts/website.sh check | build [-- --dev] | branch" >&2; exit 2 ;;
esac
