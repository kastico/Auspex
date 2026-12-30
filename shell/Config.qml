pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One place for every tunable. shell/tokens.json ships the defaults;
// ~/.config/auspex/tokens.json overrides any subset of its keys (deep-merged).
Item {
  id: root

  property var tokens: ({})

  readonly property string userDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/auspex"
  readonly property string platformDir: Quickshell.env("AUSPEX_PLATFORM_DIR") || Quickshell.shellPath("../platform")
  readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""

  readonly property var bar: root.tokens.bar || ({})
  readonly property var colors: root.tokens.colors || ({})
  readonly property var font: root.tokens.font || ({})
  readonly property var window: root.tokens.window || ({})
  readonly property var terminal: root.tokens.terminal || ["ghostty", "-e"]

  function value(section, key, fallback) {
    var v = section ? section[key] : undefined
    return v === undefined || v === null ? fallback : v
  }

  function color(name, fallback) {
    return root.colors[name] || fallback
  }

  // Cross-component actions go through Quickshell's IPC so popups and widgets
  // stay independent of each other's object tree.
  function ipc(target, method, args) {
    var cmd = ["qs", "-p", Quickshell.shellPath("."), "ipc", "call", target, method]
    if (args !== undefined) {
      if (Array.isArray(args)) {
        for (var i = 0; i < args.length; i++) cmd.push(String(args[i]))
      } else {
        cmd.push(String(args))
      }
    }
    Quickshell.execDetached(cmd)
  }

  function merge(base, override) {
    if (override === undefined || override === null) return base
    if (base === null || typeof base !== "object" || Array.isArray(override)) return override
    var out = {}
    for (var k in base) out[k] = base[k]
    for (var k in override) out[k] = merge(base[k], override[k])
    return out
  }

  property string defaultsText: ""
  property string overridesText: ""

  function refresh() {
    try {
      var defaults = JSON.parse(root.defaultsText || "{}")
      var overrides = root.overridesText ? JSON.parse(root.overridesText) : null
      root.tokens = root.merge(defaults, overrides)
    } catch (e) {
      console.warn("Auspex: invalid tokens JSON: " + e)
    }
  }

  function cleanCommand(command) {
    var out = []
    if (!command) return out
    for (var i = 0; i < command.length; i++) {
      var arg = String(command[i])
      if (/^%[fFuUdDnNickvm]$/.test(arg)) continue
      out.push(arg)
    }
    return out
  }

  FileView {
    path: Quickshell.shellPath("tokens.json")
    watchChanges: true
    onLoaded: {
      root.defaultsText = text()
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: console.warn("Auspex: cannot read shell/tokens.json")
  }

  FileView {
    path: root.userDir + "/tokens.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.overridesText = text()
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: {
      root.overridesText = ""
      root.refresh()
    }
  }
}
