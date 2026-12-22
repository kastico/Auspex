pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history and the clipboard Features. platform/clipboard watch keeps
// watching the clipboard (wl-paste --watch) and writes the state file; this
// singleton reads that file live and sends copy/pin/clear actions.
QtObject {
  id: root

  property var entries: []
  property bool backup: false
  property var queue: []
  property var settings: ({
    "retentionDays": 0,
    "autoClearMinutes": 0,
    "clearOnLock": true,
    "clearOnSleep": true,
    "ignoredApps": [],
    "imageHistory": true,
    "maxEntries": 50,
    "urlCleanerAuto": true,
    "trackingParams": []
  })

  readonly property bool needed: Features.isInstalled("clipboardHistory") || Features.isInstalled("urlCleaner")
  readonly property bool history: Features.isInstalled("clipboardHistory")

  function refresh() {
    if (!configProc.running) configProc.running = true
    root.run(["prune"])
  }

  function run(args) {
    root.queue.push(args)
    if (!actionProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) return
    actionProc.command = [Config.platformDir + "/clipboard"].concat(root.queue.shift())
    actionProc.running = true
  }

  function applySettings(data) {
    if (!data || typeof data !== "object") return
    var out = {}
    for (var key in root.settings) out[key] = root.settings[key]
    for (var k in data) out[k] = data[k]
    root.settings = out
  }

  function applyState(data) {
    try {
      var parsed = JSON.parse(data || "{}")
      if (parsed && Array.isArray(parsed.entries)) root.entries = parsed.entries
      if (parsed && parsed.backup !== undefined) root.backup = !!parsed.backup
      if (parsed && parsed.config && typeof parsed.config === "object") root.applySettings(parsed.config)
    } catch (e) {}
  }

  function syncWatch() {
    if (root.needed && !watchProc.running) watchProc.running = true
    else if (!root.needed && watchProc.running) watchProc.running = false
    if (root.needed && !eventsProc.running) eventsProc.running = true
    else if (!root.needed && eventsProc.running) eventsProc.running = false
  }

  onNeededChanged: root.syncWatch()

  function copy(text) { Quickshell.clipboardText = String(text) }
  function copyEntry(id) { root.run(["copy", String(id)]) }
  function pin(id) { root.run(["pin", String(id)]) }
  function remove(id) { root.run(["delete", String(id)]) }
  function clear() { root.run(["clear"]) }
  function makePlain() { root.run(["plain"]) }
  function restoreRich() { root.run(["restore"]) }
  function cleanNow() { root.run(["clean"]) }

  function setSetting(key, value) {
    var next = {}
    for (var k in root.settings) next[k] = root.settings[k]
    next[key] = value
    root.settings = next
    if (!configSetProc.running) {
      configSetProc.command = [Config.platformDir + "/clipboard", "config", "set", String(key), String(value)]
      configSetProc.running = true
    }
  }

  property FileView stateFile: FileView {
    path: Config.userDir + "/clipboard.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.applyState(text())
    onFileChanged: reload()
    onLoadFailed: root.applyState("{}")
  }

  property Process configProc: Process {
    command: [Config.platformDir + "/clipboard", "config", "get"]
    stdout: StdioCollector { onStreamFinished: root.applyState(text) }
  }

  property Process configSetProc: Process {
    command: []
    stdout: StdioCollector { onStreamFinished: root.applyState(text) }
  }

  property Process watchProc: Process {
    id: watchProc
    command: ["wl-paste", "--watch", Config.platformDir + "/clipboard", "ingest-stdin"]
    onRunningChanged: if (!running) keepAlive.restart()
  }

  property Process eventsProc: Process {
    id: eventsProc
    command: [Config.platformDir + "/clipboard", "watch-events"]
    onRunningChanged: if (!running) eventsAlive.restart()
  }

  property Timer keepAlive: Timer {
    interval: 4000
    repeat: false
    onTriggered: if (root.needed && !watchProc.running) watchProc.running = true
  }

  property Timer eventsAlive: Timer {
    interval: 4000
    repeat: false
    onTriggered: if (root.needed && !eventsProc.running) eventsProc.running = true
  }

  property Timer pruneTimer: Timer {
    interval: 60000
    repeat: true
    running: root.needed && root.history
    onTriggered: root.run(["prune"])
  }

  property Process actionProc: Process {
    id: actionProc
    command: []
    stdout: StdioCollector { onStreamFinished: root.applyState(text) }
    onRunningChanged: {
      if (!running) {
        if (root.queue.length) root.next()
      }
    }
  }

  Component.onCompleted: {
    root.syncWatch()
    if (!configProc.running) configProc.running = true
  }
}
