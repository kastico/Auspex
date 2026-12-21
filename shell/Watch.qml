pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// State and polling for the Watch Feature: a screen region captured every few
// seconds; a change is reported once and alerts the companion.
QtObject {
  id: root

  property var state: ({ "geometry": "", "match": "" })
  property string stateText: ""
  property bool available: true
  property bool ocr: false
  property bool changed: false
  property bool matched: false
  property string text: ""
  property double lastChange: 0

  readonly property string geometry: root.state && root.state.geometry ? String(root.state.geometry) : ""
  readonly property string match: root.state && root.state.match ? String(root.state.match) : ""
  readonly property bool active: Features.isInstalled("notchWatch") && root.geometry !== "" && root.available

  function refreshState() {
    try {
      var data = root.stateText ? JSON.parse(root.stateText) : ({})
      root.state = data && typeof data === "object" ? data : ({ "geometry": "", "match": "" })
    } catch (e) {
      root.state = { "geometry": "", "match": "" }
    }
  }

  function run(args) {
    if (actionProc.running) return
    actionProc.command = [Config.platformDir + "/watch"].concat(args)
    actionProc.running = true
  }

  function check() {
    if (!root.active || !root.geometry || checkProc.running) return
    checkProc.running = true
  }

  onActiveChanged: if (!root.active) {
    root.changed = false
    root.matched = false
    root.text = ""
  }

  property Timer poll: Timer {
    interval: 3000
    repeat: true
    running: root.active
    onTriggered: root.check()
  }

  property Process actionProc: Process {
    id: actionProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && typeof data === "object") {
            if (typeof data.available === "boolean") root.available = data.available
            if (typeof data.ocr === "boolean") root.ocr = data.ocr
          }
        } catch (e) {}
      }
    }
  }

  property Process checkProc: Process {
    id: checkProc
    command: [Config.platformDir + "/watch", "check"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          var wasChanged = root.changed
          var wasMatched = root.matched
          root.changed = !!data.changed
          root.matched = !!data.matched
          root.text = String(data.text || "")
          if (root.changed && !wasChanged) {
            root.lastChange = Date.now()
            Companion.react("curious", "the watched region changed")
          }
          if (root.matched && !wasMatched) {
            Companion.react("happy", "found what you were waiting for")
          }
        } catch (e) {}
      }
    }
  }

  property FileView stateFile: FileView {
    path: Config.userDir + "/watch.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      root.stateText = text()
      root.refreshState()
    }
    onFileChanged: reload()
    onLoadFailed: {
      root.stateText = ""
      root.refreshState()
    }
  }
}
