#!/usr/bin/env bash
# Run every adapter contract test. Run: tests/run.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
for t in test_*.py; do
  echo "== $t"
  python3 "$t"
done
