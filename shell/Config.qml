pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One place for every tunable. shell/tokens.json ships the defaults;
// ~/.config/auspex/tokens.json overrides any subset of its keys (deep-merged).
// When Numen is installed, its palette and fonts can be borrowed read-only
// (integration.numen), so Auspex can sit next to the bar and match it.
Item {
  id: root

  property var tokens: ({})

  readonly property string userDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/auspex"
  readonly property string numenDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/numen"
  readonly property string platformDir: Quickshell.env("AUSPEX_PLATFORM_DIR") || Quickshell.shellPath("../platform")
  // Set by the Numen tokens file when present; merged as a base, Auspex wins.
  property string numenText: ""
  readonly property bool integrateNumen: {
    var value = root.tokens.integration ? root.tokens.integration.numen : undefined
    return value === true || value === "on" || (value !== false && value !== "off" && root.numenText !== "")
  }

  readonly property var bar: root.tokens.bar || ({})
  readonly property var colors: root.tokens.colors || ({})
  readonly property var font: root.tokens.font || ({})
  readonly property var launcher: root.tokens.launcher || ({})
  readonly property var window: root.tokens.window || ({})
  readonly property var motion: root.tokens.motion || ({})
  readonly property var terminal: root.tokens.terminal || ["ghostty", "-e"]

  readonly property var defaultApps: ({
    "browser": "zen",
    "terminal": "com.mitchellh.ghostty",
    "files": "org.gnome.Nautilus",
    "editor": "org.neovim.nvim"
  })
  property var appsOverrides: ({})
  property var apps: root.defaultApps
  property int desktopRevision: 0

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

  function refreshApps() {
    root.apps = root.merge(root.defaultApps, root.appsOverrides || ({}))
  }

  function refresh() {
    try {
      var defaults = JSON.parse(root.defaultsText || "{}")
      var overrides = root.overridesText ? JSON.parse(root.overridesText) : null
      var merged = root.merge(defaults, overrides)
      // Numen's tokens are a base layer: only theme keys are borrowed, and
      // Auspex's own values always win.
      if (root.numenText) {
        var numen = JSON.parse(root.numenText)
        var theme = {}
        if (numen.colors) theme.colors = numen.colors
        if (numen.font) theme.font = numen.font
        if (numen.motion) theme.motion = numen.motion
        if (numen.bar && numen.bar.height) theme.bar = { height: numen.bar.height }
        var use = merged.integration ? merged.integration.numen : undefined
        if (use !== false && use !== "off") merged = root.merge(theme, merged)
      }
      root.tokens = merged
    } catch (e) {
      console.warn("Auspex: invalid tokens JSON: " + e)
    }
  }

  function appEntry(slot) {
    var revision = root.desktopRevision
    var id = root.apps ? String(root.apps[slot] || "") : ""
    if (!id) return null
    var entry = DesktopEntries.byId(id)
    if (!entry && id.slice(-8) === ".desktop") entry = DesktopEntries.byId(id.slice(0, -8))
    return entry
  }

  function appName(slot) {
    var entry = root.appEntry(slot)
    if (entry && entry.name) return entry.name
    var id = root.apps ? root.apps[slot] : ""
    return id ? String(id).replace(/\.desktop$/, "") : "Not set"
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

  function setApp(slot, id) {
    var next = {}
    for (var k in root.appsOverrides) next[k] = root.appsOverrides[k]
    next[slot] = String(id)
    root.appsOverrides = next
    root.refreshApps()
    Quickshell.execDetached([root.platformDir + "/defaults", "set", String(slot), String(id)])
  }

  function openDefault(slot) {
    var entry = root.appEntry(slot)
    if (entry) {
      var command = root.cleanCommand(entry.command)
      if (entry.runInTerminal) {
        var termEntry = root.appEntry("terminal")
        var termCommand = termEntry ? root.cleanCommand(termEntry.command) : []
        if (termCommand.length === 0) termCommand = ["ghostty"]
        Quickshell.execDetached(termCommand.concat(["-e"]).concat(command.length ? command : ["sh"]))
        return
      }
      if (command.length > 0) {
        Quickshell.execDetached(command)
        return
      }
      Quickshell.execDetached(["gtk-launch", String(entry.id)])
      return
    }
    var id = root.apps ? root.apps[slot] : ""
    if (id) Quickshell.execDetached(["gtk-launch", String(id)])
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

  // Optional Numen integration: read its tokens, never write them.
  FileView {
    path: root.numenDir + "/tokens.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.numenText = text()
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: {
      root.numenText = ""
      root.refresh()
    }
  }

  Connections {
    target: DesktopEntries.applications
    function onValuesChanged() { root.desktopRevision++ }
  }

  FileView {
    path: root.userDir + "/apps.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        root.appsOverrides = parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : ({})
      } catch (e) {
        root.appsOverrides = ({})
      }
      root.refreshApps()
    }
    onFileChanged: reload()
    onLoadFailed: {
      root.appsOverrides = ({})
      root.refreshApps()
    }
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
