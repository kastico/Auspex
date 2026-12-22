# Visual language

The interface follows the reference app's visual conventions without sharing
any code, assets or copy:

- **Default theme**: neutral macOS-like dark surfaces (`#1c1c1e` window,
  `#2c2c2e` cards, `#3a3a3c` controls), white primary text, muted grey labels
  and a single blue accent (`#4c8dff`) for selection and focus. Tokens stay in
  `shell/tokens.json`; users can still override any key in
  `~/.config/auspex/tokens.json`.
- **Type**: Noto Sans for UI text; monospace remains available by changing
  `font.family` in tokens.
- **Island panel**: a floating rounded card under the compact pill with a
  centered mark, an icon tab bar (blue pill for the active tab), rounded
  content cards and a footer with Settings and Close.
- **Windows**: settings, command bar, quick launcher, switcher, scratchpad and
  the capture editor draw as centered overlay layer cards so Hyprland never
  tiles or squeezes them, and they float above normal windows.
- **Controls**: pill buttons (grey default, blue when selected), segmented
  tabs, rounded cards and neutral hairlines.

Reference app UI and screenshots are used only as behaviour/layout reference.
