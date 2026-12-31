#!/bin/bash
# Gives the product its name: scripts/rename.sh NEWSLUG "New Name", from the neutral "remote".
# Changes the namespaces, the manifests, the documents and pkg/product/product.blood. The AI PC's folder names stay.
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -eq 2 ] || { echo "usage: scripts/rename.sh NEWSLUG \"New Name\"" >&2; exit 2; }
[[ $1 =~ ^[a-z][a-z0-9]*$ ]] || { echo "the slug must be lower-case letters and digits" >&2; exit 2; }
[[ $2 =~ ^[A-Za-z0-9\ ]+$ ]] || { echo "the name must be letters, digits and spaces" >&2; exit 2; }
export NEW=$1 NAME=$2
parts='picture|product|wire|seams|sim|session|keys|who|stream|win|mac|host|view|app|meter|android|update'
git ls-files -z -- '*.blood' '*.md' | PARTS=$parts xargs -0 perl -pi -e 's/\bremote\.(?=(?:$ENV{PARTS})\b)/$ENV{NEW}./g'
perl -pi -e 's/^(pub const NAME: str = )".*"/$1"$ENV{NAME}"/; s/^(pub const SLUG: str = )".*"/$1"$ENV{NEW}"/; s/^(pub const BUNDLE_ID: str = "com\.hortonsoftware\.).*"/$1$ENV{NEW}"/' pkg/product/product.blood
echo "Renamed. Now run scripts/check.sh and read the diff."
