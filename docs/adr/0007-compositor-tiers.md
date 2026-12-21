# Compositor tiers

Full parity on every compositor is impossible, so support is tiered and
capability detection hides what the environment cannot run instead of breaking.

- **Tier 1 - Hyprland**: reference implementation, the full feature set.
- **Tier 2 - other Wayland compositors with layer-shell** (Sway, Niri, River,
  Wayfire, labwc, KDE Plasma): island, panels, hub and every system feature;
  compositor-specific features appear only where an adapter exists.
- **Tier 3 - X11 and GNOME Wayland**: core island/panels in a fallback window
  (no edge reservation, no window management); system features as available.

Quickshell draws both Wayland and X11 surfaces. The UI never calls a
compositor directly: it asks a platform adapter, which reports what it can do.
