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
  property var queue: []

  readonly property bool needed: Features.isInstalled("clipboardHistory") || Features.isInstalled("urlCleaner")

  function refresh() {
    root.stateFile.reload()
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

  function applyState(data) {
    try {
      var parsed = JSON.parse(data || "{}")
      root.entries = parsed && Array.isArray(parsed.entries) ? parsed.entries : []
    } catch (e) {
      root.entries = []
    }
  }

  function syncWatch() {
    if (root.needed && !watchProc.running) watchProc.running = true
    else if (!root.needed && watchProc.running) watchProc.running = false
  }

  onNeededChanged: root.syncWatch()

  function copy(text) { Quickshell.clipboardText = String(text) }
  function pin(id) { root.run(["pin", String(id)]) }
  function remove(id) { root.run(["delete", String(id)]) }
  function clear() { root.run(["clear"]) }
  function makePlain() { root.run(["plain"]) }
  function cleanNow() { root.run(["clean"]) }

  property FileView stateFile: FileView {
    path: Config.userDir + "/clipboard.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.applyState(text())
    onFileChanged: reload()
    onLoadFailed: root.applyState("{}")
  }

  property Process watchProc: Process {
    id: watchProc
    command: ["wl-paste", "--watch", Config.platformDir + "/clipboard", "ingest-stdin"]
    onRunningChanged: if (!running) keepAlive.restart()
  }

  property Timer keepAlive: Timer {
    interval: 4000
    repeat: false
    onTriggered: if (root.needed && !watchProc.running) watchProc.running = true
  }

  property Process actionProc: Process {
    id: actionProc
    command: []
    stdout: StdioCollector { onStreamFinished: root.applyState(text) }
    onRunningChanged: if (!running && root.queue.length) root.next()
  }

  Component.onCompleted: root.syncWatch()
}
