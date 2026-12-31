#!/bin/bash
# Prints the version, such as 0.1.0. It is written in pkg/product/product.blood and nowhere else.
set -euo pipefail
version=$(sed -n 's/^pub const VERSION: str = "\([0-9][0-9.]*\)"$/\1/p' "$(dirname "$0")/../pkg/product/product.blood")
[ -n "$version" ] || { echo "no version in pkg/product/product.blood" >&2; exit 1; }
echo "$version"
