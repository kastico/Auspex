# Auspex

A dynamic island for Linux desktops: a compact pill at the top edge that
morphs into a panel for agents, music and tools. Built with Quickshell and
Qt Quick/QML. It runs on its own - no bar required - and happily sits next to
[Numen](https://github.com/kastico/Numen) when you use both.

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
- IPC: `auspex ipc call auspex toggle|open|close|extension <id>`.

## Configure

Everything lives under `~/.config/auspex/`:

- `tokens.json` - any subset of `shell/tokens.json` (palette,
  fonts, island size, timing, enabled widgets).
- `~/.config/auspex/widgets/*.qml` - bar widgets to host in the island.
- `~/.config/auspex/extensions/<id>/` - extensions (`manifest.json` +
  `BarWidget.qml`, optional `Panel.qml`).

## Living with Numen

Auspex never depends on Numen, and Numen never depends on Auspex. When Numen's
tokens exist, Auspex may borrow its palette, fonts, bar height and widget
directories read-only. Control it with `integration.numen` in tokens:
`"auto"` (default), `"on"` or `"off"`.
