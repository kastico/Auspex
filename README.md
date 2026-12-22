# Auspex

A dynamic island and desktop utility suite for Linux: a pill at the top edge
that morphs into a panel for music, agents, timers, monitor cards, capture and
quick tools, plus a Feature hub with 73 installable Features. Built with
Quickshell and Qt Quick/QML. Runs on its own - no desktop shell required.

Named for the Roman diviner who read signs from the sky: the thing at the top
that shows you what is happening.

## Install and run

```sh
./install.sh               # wrapper, launcher entry, icon
./install.sh --autostart   # also start at login
auspex                     # or: qs -p ./shell
```

Needs Quickshell. Hyprland gives full parity (windows, layout, switcher,
compositor input settings); Sway and Niri add window adapters; other
layer-shell Wayland compositors get the island, panels and system features.
See `docs/LIMITATIONS.md` for what is not built or needs extra access.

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
- Per-Feature settings: `input.json`, `snippets.json`, `recorder.json`,
  `screenshot.json`, `clipboard-settings.json`, `monitor.json`, `watch.json`,
  `autoquit.json`, `layout.json`, `audio.json`, `shelf.json`, `watch.json`,
  `wallpaper.json`, `camera.json`, `color.json`, `downloads.json`,
  `companion.json`, `cleaner.json`, `quick.json`, `radial.json`.
- Notes and scripts: `scratchpad/` (tabs), `scripts/` (Command Bar scripts),
  `extensions/`, `widgets/`.

Extensions: `~/.config/auspex/widgets/*.qml` and
`~/.config/auspex/extensions/<id>/` (`manifest.json` + `BarWidget.qml`).

## Input features

The Input group is off by default so nothing changes until you install it.
Four Features apply through the compositor (focus follows mouse, disable mouse
acceleration, scroll speed, Super key). The other twelve (scroll tricks, mouse
buttons, three-finger middle click, debouncing, snippets, quit protection)
need the `auspex-input` helper, which requires read access to
`/dev/input/event*` and write access to `/dev/uinput`:

```sh
auspex setup-input   # prints the usermod, udev rule and reload commands
```

Then log out and back in. The Access tab in the hub shows exactly what is
missing and how to fix it.

## License

Auspex is free software, licensed under GPL-3.0-or-later. See `LICENSE`.
