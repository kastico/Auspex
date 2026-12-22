.pragma library

// Island pages and tools, shared by the Command Bar and the Quick Launcher.
// A page is available when any of its features is installed.
// This is the short list kept after the declutter; parked pages live in
// parked/ (see parked/README.md) and come back one at a time.
var list = [
  { id: "home", title: "Island gallery", glyph: "✦", features: ["island"] },
  { id: "timer", title: "Timer", glyph: "◷", features: ["notchTimer"] },
  { id: "notifications", title: "Notifications", glyph: "󰂚", features: ["notchNotifications"] },
  { id: "calendar", title: "Calendar", glyph: "󰃭", features: ["notchCalendar"] },
  { id: "mixer", title: "Sound", glyph: "󰕾", features: ["mixer", "soundOutputSwitcher", "audioPriority", "micMute"] },
  { id: "toggles", title: "Toggles", glyph: "◈", features: ["quickToggles"] },
  { id: "settings", title: "Island Layout", glyph: "⚙", features: ["island"] }
]
