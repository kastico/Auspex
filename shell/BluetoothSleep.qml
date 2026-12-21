pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Watches logind sleep/resume for the Bluetooth on sleep Feature through one
// long-lived platform/bluetooth-sleep watch process.
QtObject {
  id: root

  readonly property bool needed: Features.isInstalled("bluetoothSleep")

  function ensure() {
    if (root.needed && !watchProc.running) watchProc.running = true
  }

  onNeededChanged: {
    if (!root.needed && watchProc.running) watchProc.running = false
    else if (root.needed) root.ensure()
  }

  property double started: 0

  property Process watchProc: Process {
    command: [Config.platformDir + "/bluetooth-sleep", "watch"]
    onRunningChanged: {
      if (running) {
        root.started = Date.now()
      } else if (Date.now() - root.started < 500) {
        slowRetry.restart()
      } else {
        keepAlive.restart()
      }
    }
  }

  property Timer keepAlive: Timer {
    interval: 5000
    repeat: false
    onTriggered: root.ensure()
  }

  property Timer slowRetry: Timer {
    interval: 120000
    repeat: false
    onTriggered: root.ensure()
  }

  Component.onCompleted: root.ensure()
}
