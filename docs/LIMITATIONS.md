# Known limitations

Auspex aims for honest parity: something either works or it says why it does
not. Current limits by area:

## Environment-blocked

- **Input helper** (`auspex-input`): needs read access to `/dev/input/event*`
  and write access to `/dev/uinput`. Run `auspex setup-input` once, log out
  and back in. Until then the twelve helper-backed Input Features stay idle.
- **Screen OCR text / Watch text matching**: requires `tesseract`.
- **Screen recorder**: requires `wf-recorder` (audio, fps and codec settings
  are ready in `platform/recorder`).
- **Notification server**: if another process owns
  `org.freedesktop.Notifications`, Auspex falls back to mirroring Notify calls
  through `platform/notify-watch`; dismiss/clear only affects mirrored items.
- **Tray icon**: needs a StatusNotifierWatcher host (a panel with tray).
- **Bluetooth sleep**: no-op without a Bluetooth radio.
- **MPRIS TrackList**: players such as Firefox do not expose it; Up next falls
  back to the current track.
- **Hyprland bind persistence**: add
  `dofile(os.getenv("HOME") .. "/.config/auspex/hyprland-binds.lua")` to
  `hyprland.lua`, or use Shortcuts → apply.

## Compositor coverage

- **Tier 1 Hyprland**: full feature set.
- **Tier 2 Sway**: windows list/focus/maximize/snap/quit, capture via
  grim/slurp, wallpaper via swaymsg/swaybg, system features.
- **Tier 2 Niri**: window list/focus/maximize/quit; layout snap actions are not
  implemented yet.
- **Tier 2 KDE Plasma**: island/panels/system features; KWin window adapter is
  not built (capability report hides window controls).
- **Tier 2 River/Wayfire/labwc**: island/panels/system features; no window
  adapter.
- **Tier 3 X11 / GNOME Wayland**: capability report marks unsupported
  compositor controls; the edge-reserved island surface fallback is not built.

## Feature limits

- **Scrolling capture** is not implemented; single-frame capture, editor and
  recent captures are.
- **Shelf** accepts files/folders through the picker or paste; dragging files
  onto the layer-shell surface is not implemented.
- **Radial menu**: items are customisable and clamped to the screen; profiles
  and submenus are not implemented.
- **Clipboard**: text, image and `text/uri-list` file entries are kept; rich
  clipboard restore writes the primary rich type (`text/html`) back, not a
  multi-type bundle.
- **Paste as plain text** keeps the original rich clipboard in a backup and
  restores the richest type on demand.
- **Monitor fan curves**: PWM read/set is available (`platform/monitor fan`),
  curve presets/UI are not built.
- **Cleaner**: scheduled runs use a systemd user timer; automatic cleanup only
  clears cache directories and explicitly added folders, never home.
- **Updates**: per-package update opens the terminal command; the full updater
  chain runs `platform/update-apply`.
- **Maximize**: explicit toggle only; titlebar double-click rules are not
  installed automatically.
- **AutoQuit**: Hyprland socket watcher exists; there is no live integration
  test in this environment.
- **Agent rate limits**: session readers show prompt/action/model/tokens; paid
  plan limit meters are not polled.
- **Agent reply**: types into the agent's terminal window after focusing it with
  `wtype` (Wayland) or `xdotool` (X11); needs one of those installed, and
  terminal windows that share a process and project title are matched by
  title (the first match is focused).
- **Lyrics**: synced and plain fallback, offset and cache controls; plain
  lyrics are stepped every 4 seconds rather than timed.
- **Touchpad gestures**: island scroll/swipe works; global three-finger
  compositor gestures need compositor config.
- **Extensions**: widgets load; another suite's extension `Panel.qml` is not
  embedded in Auspex.
- **Localization**: interface strings are English; `qsTr` wrapping and
  translation catalogs are not done.
