# Auspex

A dynamic island for Linux desktops: a compact pill at the top edge that
morphs into a panel for agents, music and tools. Built with Quickshell and
Qt Quick/QML. It runs on its own - no bar required.

Named for the Roman diviner who read signs from the sky: the thing at the top
that shows you what is happening.

## Install and run

```sh
./install.sh          # writes ~/.local/bin/auspex
auspex                # or: qs -p ./shell
```

Requires Quickshell and a Wayland compositor with layer-shell (Hyprland, sway,
KDE, ...). Music needs an MPRIS player; agent badges read local pi/opencode
session files.

## Using it

- Hover the pill to expand it, click to pin, `Esc` or moving away to close.
- The gallery opens pages: AI agents, now playing, tools, settings, screenshot,
  caffeine, night light, monitors and any installed extension.
- IPC: `auspex ipc call auspex toggle|open|close|extension <id>|settings`.
- `auspex ipc call auspex settings` opens the Feature hub window, where
  Features are installed and uninstalled.

## Configure

Everything lives under `~/.config/auspex/`:

- `tokens.json` - any subset of `shell/tokens.json` (palette,
  fonts, island size, timing, enabled widgets).
- `features.json` - which Features are installed (managed by the hub via
  `platform/features`).
- `~/.config/auspex/widgets/*.qml` - bar widgets to host in the island.
- `~/.config/auspex/extensions/<id>/` - extensions (`manifest.json` +
  `BarWidget.qml`, optional `Panel.qml`).

## License

Auspex is free software, licensed under GPL-3.0-or-later. See `LICENSE`.
