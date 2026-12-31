#!/bin/bash
# Check, lint and test this checkout on the Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
. scripts/env.sh
blood check --all-errors
blood lint
blood test
