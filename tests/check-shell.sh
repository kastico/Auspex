#!/usr/bin/env bash
# Optional live check: boot the shell with every Feature installed and fail on
# QML errors. Needs a running graphical session (qs). Run: tests/check-shell.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/auspex"
python3 - "$tmp" <<'PY'
import json, sys
cat = json.load(open("shell/features.json"))
ids = [f["id"] for f in cat["features"]]
json.dump({"installed": {i: True for i in ids}}, open(sys.argv[1] + "/auspex/features.json", "w"))
PY
out=$(XDG_CONFIG_HOME="$tmp" timeout 8 qs -p "$PWD/shell" --no-color 2>&1 || true)
echo "$out" | grep -E 'ERROR|WARN scene|ReferenceError|TypeError|Unable' && exit 1
echo "shell loads cleanly with all Features"
