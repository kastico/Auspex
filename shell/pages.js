.pragma library

// Island pages and tools, shared by the Command Bar and the Quick Launcher.
// A page is available when any of its features is installed.
var list = [
  { id: "home", title: "Island gallery", glyph: "✦", features: ["island"] },
  { id: "timer", title: "Timer", glyph: "◷", features: ["notchTimer"] },
  { id: "notifications", title: "Notifications", glyph: "󰂚", features: ["notchNotifications"] },
  { id: "downloads", title: "Downloads", glyph: "↓", features: ["notchDownloads"] },
  { id: "companion", title: "Companion", glyph: "○", features: ["notchMascot"] },
  { id: "calendar", title: "Calendar", glyph: "󰃭", features: ["notchCalendar"] },
  { id: "queue", title: "Up next", glyph: "󰐑", features: ["notchQueue"] },
  { id: "accessories", title: "Accessories", glyph: "󰁹", features: ["notchAccessories"] },
  { id: "watch", title: "Watch", glyph: "◉", features: ["notchWatch"] },
  { id: "monitor", title: "Monitor", glyph: "󰍛", features: ["monitorCPU", "monitorGPU", "monitorMemory", "monitorNetwork", "monitorDisk", "monitorPower", "connectedDevices", "fanControl"] },
  { id: "mixer", title: "Sound", glyph: "󰕾", features: ["mixer", "soundOutputSwitcher", "audioPriority", "micMute"] },
  { id: "clipboard", title: "Clipboard", glyph: "▣", features: ["clipboardHistory"] },
  { id: "shelf", title: "Shelf", glyph: "▧", features: ["shelf"] },
  { id: "toggles", title: "Toggles", glyph: "◈", features: ["quickToggles"] },
  { id: "apps", title: "Open apps", glyph: "■", features: ["quitApps"] },
  { id: "processes", title: "Processes", glyph: "▩", features: ["killProcess"] },
  { id: "ports", title: "Ports", glyph: "↔", features: ["portManager"] },
  { id: "cleaner", title: "Cleaner", glyph: "▨", features: ["cleaner"] },
  { id: "updates", title: "Updates", glyph: "▲", features: ["appUpdates"] },
  { id: "wallpaper", title: "Wallpaper", glyph: "▯", features: ["wallpaper"] },
  { id: "packages", title: "Packages", glyph: "◆", features: ["packages"] },
  { id: "media", title: "Media tools", glyph: "▶", features: ["mediaTools"] },
  { id: "uninstaller", title: "Uninstaller", glyph: "□", features: ["uninstaller"] },
  { id: "layout", title: "Windows", glyph: "▤", features: ["windowMaximizer", "windowLayout"] },
  { id: "autoquit", title: "Auto quit", glyph: "◁", features: ["autoQuit"] },
  { id: "input", title: "Input", glyph: "◈", features: ["scrollInverter", "scrollHorizontal", "scrollZoom", "focusFollowsMouse", "smoothScroll", "linearScroll", "scrollSpeed", "mouseAcceleration", "mouseNavigation", "mouseButtonShortcuts", "middleClick", "mouseClickDebounce", "keyboardDebounce", "textSnippets", "superKey", "quitWindowProtection"] },
  { id: "capture", title: "Capture", glyph: "󰹑", features: ["screenshot", "colorPicker", "screenOCR", "cameraPreview", "screenRecorder"] },
  { id: "settings", title: "Island settings", glyph: "⚙", features: ["island"] }
]
