pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Feature catalog (shell/features.json) and which Features are installed
// (~/.config/auspex/features.json). An uninstalled Feature disappears from
// the interface and never loads. Writes go through platform/features so the
// state file is always valid JSON.
Item {
  id: root

  property var catalog: ({ "groups": [], "features": [], "presets": [] })
  property var state: ({ "installed": {} })
  property string defaultsText: ""
  property string stateText: ""
  property int revision: 0
  property var queue: []

  readonly property var features: root.catalog.features || []
  readonly property var groups: root.catalog.groups || []
  readonly property var presets: root.catalog.presets || []

  function refresh() {
    try {
      root.catalog = JSON.parse(root.defaultsText || "{}")
    } catch (e) {
      console.warn("Auspex: invalid features catalog: " + e)
      root.catalog = { "groups": [], "features": [], "presets": [] }
    }
    try {
      root.state = root.stateText ? JSON.parse(root.stateText) : ({ "installed": {} })
    } catch (e) {
      console.warn("Auspex: invalid features state: " + e)
      root.state = { "installed": {} }
    }
    root.revision++
  }

  function feature(id) {
    for (var i = 0; i < root.features.length; i++) {
      if (root.features[i].id === id) return root.features[i]
    }
    return null
  }

  function isInstalled(id) {
    var item = root.feature(id)
    // A Feature that is not in the catalog (parked or unknown) is never
    // installed, even if stale user state still says it is.
    if (!item) return false
    var installed = root.state && root.state.installed ? root.state.installed : ({})
    var value = installed[id]
    if (value !== undefined && value !== null) return !!value
    return item.default !== false
  }

  function featuresInGroup(groupId) {
    var out = []
    for (var i = 0; i < root.features.length; i++) {
      if (root.features[i].group === groupId) out.push(root.features[i])
    }
    return out
  }

  function groupTitle(groupId) {
    for (var i = 0; i < root.groups.length; i++) {
      if (root.groups[i].id === groupId) return root.groups[i].title
    }
    return String(groupId || "")
  }

  function setInstalled(id, value) {
    root.run(["set", String(id), value ? "on" : "off"])
  }

  function applyPreset(id) {
    root.run(["preset", String(id)])
  }

  function installRecommended() {
    root.run(["all", "on"])
  }

  function run(args) {
    root.queue.push(args)
    if (!writeProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) return
    writeProc.command = [Config.platformDir + "/features"].concat(root.queue.shift())
    writeProc.running = true
  }

  Process {
    id: writeProc
    command: []
    onRunningChanged: if (!running) root.next()
  }

  FileView {
    path: Quickshell.shellPath("features.json")
    watchChanges: true
    onLoaded: {
      root.defaultsText = text()
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: console.warn("Auspex: cannot read shell/features.json")
  }

  FileView {
    path: Config.userDir + "/features.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.stateText = text()
      root.refresh()
    }
    onFileChanged: reload()
    onLoadFailed: {
      root.stateText = ""
      root.refresh()
    }
  }
}
