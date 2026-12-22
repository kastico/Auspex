#!/usr/bin/env bash
# Install Auspex for the current user. Re-runnable.
#   ./install.sh               ~/.local/bin/auspex wrapper + launcher entry
#   ./install.sh --autostart   also enable autostart
#   ./install.sh --apply-binds also write/apply Hyprland shortcuts
set -euo pipefail

repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}
data=${XDG_DATA_HOME:-$HOME/.local/share}
auspex=$config/auspex

if ! command -v qs >/dev/null 2>&1; then
  echo "Auspex needs Quickshell (the qs command) on PATH." >&2
  exit 1
fi

mkdir -p "$auspex" "$HOME/.local/bin" "$data/applications" "$data/icons/hicolor/scalable/apps"

cat >"$HOME/.local/bin/auspex" <<EOF
#!/bin/sh
case "\$1" in
  --help|-h)
    echo "Usage: auspex [--help|--version|setup-input|run <action>|ext <id> | qs args...]"
    echo "  auspex              start the shell"
    echo "  auspex setup-input  print the commands that grant input helper access"
    echo "  auspex run capture.region  run a registered action"
    echo "  auspex ipc call auspex toggle  toggle the Island"
    exit 0
    ;;
  --version|-v)
    echo "Auspex 0.1.0"
    exit 0
    ;;
  setup-input)
    exec "$repo/platform/input" setup
    ;;
  run)
    shift
    exec "$repo/platform/action" run "\$@"
    ;;
  ext|extension)
    shift
    exec "$repo/platform/extension" "\$@"
    ;;
esac
exec qs -p "$repo/shell" "\$@"
EOF
chmod +x "$HOME/.local/bin/auspex"
echo "wrote $HOME/.local/bin/auspex"

cp "$repo/shell/assets/auspex.svg" "$data/icons/hicolor/scalable/apps/auspex.svg"
cat >"$data/applications/auspex.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Auspex
Comment=Dynamic island and desktop utility suite
Exec=auspex
Icon=auspex
Terminal=false
Categories=Utility;
StartupNotify=false
EOF
echo "wrote $data/applications/auspex.desktop"

for arg in "$@"; do
  case "$arg" in
    --autostart) "$repo/platform/shortcuts" autostart on >/dev/null ;;
    --apply-binds) "$repo/platform/shortcuts" apply >/dev/null ;;
  esac
done

echo "distro: $(sh "$repo/platform/detect")"
echo "compositor: $("$repo/platform/compositor" info)"

cat <<EOF

Run now:  auspex
Toggle:   auspex ipc call auspex toggle
Input:    auspex setup-input
Override: $auspex/tokens.json (any subset of shell/tokens.json)
EOF
