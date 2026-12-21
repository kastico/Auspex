pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Applies the compositor-side Input Features (focusFollowsMouse,
// mouseAcceleration, scrollSpeed, superKey) and keeps the auspex input helper
// running when it has the access it needs.
QtObject {
  id: root

  property bool available: false
  property string reason: ""
  property var helperFeatures: []

  readonly property var helperIds: [
    "scrollInverter", "scrollHorizontal", "scrollZoom", "smoothScroll", "linearScroll",
    "mouseNavigation", "mouseButtonShortcuts", "middleClick", "mouseClickDebounce",
    "keyboardDebounce", "textSnippets", "quitWindowProtection"
  ]

  readonly property bool helperNeeded: {
    var tick = Features.revision
    for (var i = 0; i < root.helperIds.length; i++) {
      if (Features.isInstalled(root.helperIds[i])) return true
    }
    return false
  }

  function applyStatus(data) {
    root.available = !!data.available
    root.reason = String(data.reason || "")
    root.helperFeatures = Array.isArray(data.helperFeatures) ? data.helperFeatures : []
    root.syncWatch()
  }

  function sync() {
    if (syncProc.running) return
    syncProc.running = true
  }

  function syncWatch() {
    if (root.helperNeeded && root.available) {
      if (!watchProc.running) watchProc.running = true
    } else if (watchProc.running) {
      watchProc.running = false
    }
  }

  property Connections featuresWatch: Connections {
    target: Features
    function onRevisionChanged() { root.sync() }
  }

  property Process syncProc: Process {
    command: [Config.platformDir + "/input", "sync"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.applyStatus(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  property Process watchProc: Process {
    command: [Config.platformDir + "/input", "watch"]
    onRunningChanged: if (!running) keepAlive.restart()
  }

  property Timer keepAlive: Timer {
    interval: 4000
    repeat: false
    onTriggered: root.syncWatch()
  }

  Component.onCompleted: root.sync()
}
