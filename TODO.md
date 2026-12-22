# TODO - what is left

Feature catalog is complete (73 Features, 8 groups: all 72 kept parity features
+ Night light). The list below is depth, infrastructure and verification.

## Blocked on environment / you

- [ ] Input helper: `sudo usermod -aG input $USER` + udev rule
      `KERNEL=="uinput", TAG+="uaccess"`, re-login; then live-test the 12
      interception Features (check `keyd` virtual devices for conflicts)
- [ ] Install `tesseract` (Screen OCR text, Watch text matching)
- [ ] Install `wf-recorder` (Screen recorder)
- [ ] Shortcuts: press **apply** in the Shortcuts tab and add
      `dofile(os.getenv("HOME") .. "/.config/auspex/hyprland-binds.lua")`
      to `hyprland.lua` so binds persist across config reloads
- [ ] Bluetooth radio (Bluetooth on sleep is a no-op without one)
- [ ] A StatusNotifierWatcher host (tray icon has never been seen live)
- [ ] Auspex owning `org.freedesktop.Notifications` for the notification ping

## Compositor tiers (ADR 0007)

- [ ] Sway adapter: windows list/focus/maximize/quit, workspace mode, input
      tweaks, capture tools, wallpaper (swaybg/swww)
- [ ] KDE Plasma (KWin) adapter: windows/switcher/layout, input settings
- [ ] Niri / River / Wayfire / labwc: core + windows where feasible
- [ ] X11 / GNOME Wayland (Tier 3) fallback surface + capabilities
- [ ] Capability-aware hiding in the Feature hub (hide Features whose
      compositor/tools are missing; only Island tiles are gated today)
- [ ] Access report: detect compositor tier beyond Wayland/Hyprland

## Feature depth

### Capture / Tools

- [x] Screenshot annotation editor: crop, redact, annotate, backgrounds,
      watermarks, pin captures, recent captures, copy image/path
- [ ] Scrolling capture (multi-frame stitch while a page scrolls)
- [x] Screen recorder depth: audio track toggle, region/full screen, trim/edit,
      GIF export
- [x] Media tools: file picker, trim/cut, watermark, batch image convert,
      extract text; GIF options (fps, width)
- [x] Color picker: non-Hyprland fallback (slurp + grim), HEX/RGB/HSL formats
- [x] Screen OCR: open-link confirmation for QR, result notifications
- [x] Camera preview: device selection
- [x] Wallpaper: configurable folder, per-monitor selection, refresh button,
      swaymsg/swww/swaybg fallback
- [ ] Cleaner: schedule, logs, confirmation done; user-picked folders remain
- [x] Uninstaller: Flatpak/AppImage entries (package leftovers + unowned
      entries were already shown)
- [x] Packages: AUR results (paru), apt/dnf support
- [ ] Updates: apt/dnf/flatpak support done; per-package actions remain
- [ ] Quick toggles: dark mode/appearance, desktop icons, eject disks, DND
- [x] Command Bar: files/windows search, snippets search, unit/currency
      conversion, emoji, saved scripts, fuzzy ranking
- [x] Quick launcher: user favourites (pin/reorder)
- [ ] Radial menu: customisable items + screen-edge clamping done; profiles
      and submenus remain
- [x] Scratchpad: tabs, Markdown preview, export
- [ ] Quit apps: ignore tray apps, app grouping, force quit
- [ ] Media tools file picker: xdg-desktop-portal chooser

### Island

- [x] Notifications: content card in the pill when closed; fallback watcher
      mirrors Notify calls when another server owns the bus
- [x] Agents: Claude Code, Codex, Copilot and Cursor session readers with
      prompt/action/model/token counters
- [ ] Agents: subscription rate-limit meters
- [ ] Calendar: RRULE recurrence, TZID handling, multiple calendar sources
- [x] Up next: fallback for players without TrackList, current track marker
- [x] Live equalizer: 5-band FFT
- [x] Watch: per-window region, poll interval/notification options, alert
      history, text-wait (OCR path ready, blocked on tesseract)
- [ ] Gestures: touchpad swipes (3-finger tracks, swipe to change track)
- [ ] Companion: richer moods/reactions, settings
- [ ] Lyrics: karaoke offset, plain fallback, offline state, cache controls
- [x] Timer: multiple extra timers, OS notification on finish, focus settings
- [x] Downloads: partial-file progress, folder config, open actions,
      finish notifications
- [x] Accessories: BlueZ battery devices, OS notification at 20%

### Sound

- [ ] Mixer: manual reorder of pinned apps, per-app output picker (choose
      sink, not just cycle), preferred input selection
- [ ] Audio priority: reorderable priority list UI, robust hotplug handling
- [ ] Output switcher: shortcut action, lower-volume threshold config
- [ ] Mic mute: preferred input, indicator toggle

### Files

- [x] Clipboard: image/file history, auto-clear on delay/lock/sleep, ignored
      apps, retention setting, preview, settings panel
- [ ] Paste as plain text: preserve/restore original clipboard content
- [ ] Shelf: drag-and-drop onto the island (file/folder picker, open/share done)
- [x] Clean URL: user-editable tracking params, auto/manual toggle

### System monitor

- [x] Alerts: configurable thresholds UI, OS notifications, cooldown,
      per-metric toggles
- [x] Monitor: per-core CPU, history sparklines, network speed test, top CPU
      apps, disk activity, fan PWM read/set (CLI), broader GPU sensors
- [ ] Monitor: fan curve presets/UI
- [x] Pill readouts for monitor values (menu-bar style)

### Windows

- [x] Switcher: live previews (screencopy), display filters, app grouping,
      MRU order
- [ ] Maximize: automatic titlebar double-click / rule guidance
- [ ] Window layout: modifier-drag gestures, restore tiled layouts
      (edge/corner snapping, saved presets, specific monitor moves done)
- [ ] AutoQuit: live-verify socket watcher, exclude tray apps

### Input

- [ ] Live-test helper daemon on real devices
- [ ] Permission setup helper (`auspex setup-input` / install script)
- [ ] Settings UI: mouse-button shortcut editor, debounce/threshold fields,
      super-key source picker, per-app exclusions
- [ ] Quit protection: hold-to-confirm prompt UI, double-press/extra-modifier
      modes
- [ ] Text snippets: multiline editor, date/clipboard variables, app
      exclusions, non-US layouts
- [ ] Super key: tap action, app exclusions, arbitrary source
- [ ] Middle click: movement threshold, touchpad options
- [ ] Smooth/linear scroll tuning; keyd conflict detection
- [ ] Cleaning mode: compositor shortcuts still fire, pointer free, optional
      small indicator

## Infrastructure / polish

- [ ] Localization (`qsTr`) and translations
- [ ] Keyboard navigation / accessibility in the Feature hub
- [ ] Tray icon: live test, SNI menu/tooltip, real icon asset
- [ ] Shortcuts: key-capture recording, conflict detection, install.sh include
- [ ] Autostart for other desktops / systemd user unit
- [ ] Per-feature settings pages in the settings window
- [ ] Hub: search across Access/Shortcuts, refresh presets (Windows/Input/
      Tools presets), first-run onboarding
- [ ] Packaging: launcher entry, autostart install, AUR/distro packages,
      uninstall script, `auspex --help`/`--version`
- [ ] Cleanup legacy: unused Numen adapters (`platform/settings`, `defaults`,
      `dev-tools`, `sandbox`, `sessions`, `extension`), duplicate
      `update-check`/`update-apply` vs `updates`, `shell/Commons` middleware
- [ ] Docs: GLOSSARY/ADR updates for later decisions, feature limitation list,
      parity checklist
- [ ] Tests: QML/UI tests, live watcher tests (autoquit, bluetooth sleep), CI
      workflow
