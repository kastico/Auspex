# TODO - what is left

All 73 Features exist and have working implementations in the repo; adapter
contract tests live in `tests/` (`./tests/run.sh`, 18 files). This list is what
still needs a live environment, another adapter, or extra polish. See
`docs/LIMITATIONS.md` for the detail behind each line.

## Blocked on environment / you

- [ ] Input helper live run: `auspex setup-input` (adds user to `input`, installs
      `platform/99-auspex-uinput.rules`), log out and back in, then test the 12
      interception Features on real devices and check `keyd` virtual devices
      (setup helper, udev rule file, settings UI and selftests are ready)
- [ ] Install `tesseract` (Screen OCR text, Watch text matching)
- [ ] Install `wf-recorder` (Screen recorder)
- [ ] Shortcuts persistence: press **apply** in the Shortcuts tab and add
      `dofile(os.getenv("HOME") .. "/.config/auspex/hyprland-binds.lua")` to
      `hyprland.lua` (or `./install.sh --apply-binds` + the include line;
      key-capture recording and conflict warnings are now in the Shortcuts tab)
- [ ] Bluetooth radio (Bluetooth on sleep is a no-op without one)
- [ ] A StatusNotifierWatcher host (tray icon never registered live here)
- [ ] Another notification server owning `org.freedesktop.Notifications`
      (mirror watcher exists; live dismiss only works when Auspex owns the bus)

## Compositor tiers

- [x] Sway adapter: windows list/focus/maximize/snap/quit, workspace mode,
      focus/mouse/scroll input sync
- [ ] Niri: layout snap / workspace actions (list/focus/maximize/quit done)
- [ ] KDE Plasma (KWin) adapter: windows/switcher/layout, input settings
- [ ] River / Wayfire / labwc window adapters
- [ ] X11 / GNOME Wayland Tier 3 fallback surface
- [x] Capability-aware hiding in the Feature hub (`hide unavailable` toggle)
- [x] Access report: compositor tier + Sway/Niri/Flatpak/apt/dnf capabilities

## Feature depth left

- [ ] Scrolling capture (multi-frame stitch while a page scrolls)
- [ ] Radial menu profiles and submenus (custom items + clamping done)
- [ ] Quit apps: ignore tray apps (grouping + force quit done)
- [ ] Agents: subscription rate-limit meters
- [ ] Gestures: global touchpad swipe bindings (island scroll/swipe exists)
- [ ] Shelf: drag-and-drop onto the island (picker/open/share done)
- [ ] Monitor: fan curve presets (PWM controls now in Monitor page)
- [ ] Maximize: automatic titlebar double-click / rule guidance
- [ ] Window layout: modifier-drag gestures, restore tiled layouts
- [ ] AutoQuit: exclude tray apps (socket watcher test added)
- [ ] Paste as plain text: restore is single-MIME richest type (multi-type
      clipboard bundle not restored)

## Input remaining

- [ ] Quit protection: hold-to-confirm prompt UI, double-press/extra-modifier
      modes
- [x] Text snippets: multiline editor, `{date}`, `{time}`, `{clipboard}`
      variables, app exclusions, add/remove UI
- [ ] Super key: tap action and arbitrary source combos
- [ ] Middle click: movement threshold and touchpad options
- [ ] Smooth/linear scroll tuning; keyd conflict detection
- [ ] Cleaning mode: compositor shortcuts still fire, pointer free, optional
      indicator

## Infrastructure / polish

- [ ] Localization (`qsTr`) and translations (English-only today)
- [ ] Keyboard navigation / accessibility audit in the Feature hub
      (HubButton focus ring/Enter/Space/Accessible names added; full audit left)
- [ ] Tray icon: live test with a watcher host; DBusMenu context menu (icon
      asset, tooltip and click actions done)
- [x] Hub: first-run welcome card with preset/recommended actions
- [ ] Per-feature settings surfaced in the settings window (most live in
      Island pages today)
- [ ] Packaging: AUR/distro packages, uninstall script (`install.sh` now
      installs launcher entry/icon, `--autostart`, help/version, setup-input)
- [x] Cleanup: removed dead adapters (`settings`, `dev-tools`) and
      `update-check` (widget now uses `platform/updates`)
- [ ] Docs: ADR for later decisions, parity checklist
- [ ] Tests: live helper daemon tests, optional graphical
      `tests/check-shell.sh` in CI (autoquit socket watcher test exists; CI
      workflow added)
