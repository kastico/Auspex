# Auspex

A dynamic island and desktop utility suite for Linux: a pill at the top edge
that morphs into a panel for music, agents, timers, monitor cards, capture and
quick tools, plus a Feature hub with 73 installable Features. Built with
Quickshell and Qt Quick/QML. Runs on its own - no desktop shell required.

Named for the Roman diviner who read signs from the sky: the thing at the top
that shows you what is happening.

## Install and run

```sh
./install.sh          # writes ~/.local/bin/auspex
auspex                # or: qs -p ./shell
```

Needs Quickshell. Hyprland gives full parity (windows, layout, switcher,
compositor input settings); other layer-shell Wayland compositors get the
island, panels and all system features. X11/GNOME fallback is not built yet.

## Using it

- Hover the pill to expand, click to pin, `Esc` or moving away to close.
- The gallery opens pages: agents, now playing, timer, notifications,
  downloads, companion, calendar, queue, accessories, watch, monitor, sound,
  clipboard, shelf, toggles, apps, media, capture, plus tool windows
  (switcher, command bar, quick launcher, radial menu, scratchpad).
- `auspex ipc call auspex <method>`: `toggle`, `open`, `close`, `settings`,
  `command`, `quick`, `radial`, `scratchpad`, `cleaning`, `switcher`,
  `maximize`, `page <id>`, `extension <id>`.
- The settings window has three tabs: **Features** (install/uninstall, presets;
  Install all only installs the recommended Features), **Access** (system
  capabilities and fixes), **Shortcuts** (bindings and autostart).

## Configure

Everything lives under `~/.config/auspex/`:

- `tokens.json` - overrides for `shell/tokens.json` (palette, fonts, island
  size, timing, island widgets).
- `features.json` - which Features are installed (managed by the hub).
- `hyprland-binds.lua` - generated shortcuts; add
  `dofile(os.getenv("HOME") .. "/.config/auspex/hyprland-binds.lua")` to
  `hyprland.lua` to persist them across config reloads.
- `snippets.json` (text snippet triggers), `input.json` (mouse button combos,
  thresholds), `autoquit.json`, `layout.json`, `scratchpad.md`, `audio.json`,
  `shelf.json`, `clipboard.json`, `watch.json`, `wallpaper.json`.

Extensions: `~/.config/auspex/widgets/*.qml` and
`~/.config/auspex/extensions/<id>/` (`manifest.json` + `BarWidget.qml`,
optional `Panel.qml`).

## Input features

The Input group is off by default so nothing changes until you install it.
Four Features apply through the compositor (focus follows mouse, disable mouse
acceleration, scroll speed, Super key). The other twelve (scroll tricks, mouse
buttons, three-finger middle click, debouncing, snippets, quit protection)
need the `auspex-input` helper, which requires read access to
`/dev/input/event*` and write access to `/dev/uinput`:

```sh
sudo usermod -aG input "$USER"
# udev rule, e.g. /etc/udev/rules.d/60-auspex-input.rules:
# KERNEL=="uinput", TAG+="uaccess"
```

Then log out and back in. The Access tab in the hub shows exactly what is
missing and how to fix it.

## License

Auspex is free software, licensed under GPL-3.0-or-later. See `LICENSE`.
