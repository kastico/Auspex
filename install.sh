#!/usr/bin/env bash
# Install Auspex for the current user. Re-runnable.
#   ./install.sh    ~/.local/bin/auspex wrapper
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
auspex=$config/auspex

mkdir -p "$auspex" "$HOME/.local/bin"

cat >"$HOME/.local/bin/auspex" <<EOF
#!/bin/sh
if [ "\$1" = "run" ]; then
  shift
  exec "$repo/platform/action" run "\$@"
fi
if [ "\$1" = "ext" ] || [ "\$1" = "extension" ]; then
  shift
  exec "$repo/platform/extension" "\$@"
fi
exec qs -p "$repo/shell" "\$@"
EOF
chmod +x "$HOME/.local/bin/auspex"
echo "wrote $HOME/.local/bin/auspex"

echo "distro: $(sh "$repo/platform/detect")"

cat <<EOF

Run now:  auspex
Toggle:   auspex ipc call auspex toggle
Override: $auspex/tokens.json (any subset of shell/tokens.json)
Integrate: set integration.numen to "on" or "off" (default "auto")
EOF
