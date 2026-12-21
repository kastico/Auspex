pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Publishes Auspex as a StatusNotifierItem tray icon when the session has a
// StatusNotifierWatcher (a panel or bar with tray support). Polls for a host
// and runs platform/tray-icon run while one exists.
QtObject {
  id: root

  property bool watcher: false

  function check() {
    if (!checkProc.running) checkProc.running = true
  }

  function maybeRun() {
    if (root.watcher && !runProc.running) runProc.running = true
  }

  property Process checkProc: Process {
    command: [Config.platformDir + "/tray-icon", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.watcher = !!JSON.parse(text).watcher
        } catch (e) {
          root.watcher = false
        }
        root.maybeRun()
      }
    }
  }

  property Process runProc: Process {
    command: [Config.platformDir + "/tray-icon", "run"]
    onRunningChanged: if (!running) retry.restart()
  }

  property Timer poll: Timer {
    interval: 60000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.check()
  }

  property Timer retry: Timer {
    interval: 15000
    repeat: false
    onTriggered: root.check()
  }

  Component.onCompleted: root.check()
}
