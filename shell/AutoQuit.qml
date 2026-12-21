pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Watches the Hyprland event socket for the Quit on close Feature.
QtObject {
  id: root

  readonly property bool needed: Features.isInstalled("autoQuit")

  function ensure() {
    if (root.needed && !watchProc.running) watchProc.running = true
  }

  onNeededChanged: {
    if (!root.needed && watchProc.running) watchProc.running = false
    else if (root.needed) root.ensure()
  }

  property Process watchProc: Process {
    command: [Config.platformDir + "/autoquit", "watch"]
    onRunningChanged: if (!running) keepAlive.restart()
  }

  property Timer keepAlive: Timer {
    interval: 5000
    repeat: false
    onTriggered: root.ensure()
  }

  Component.onCompleted: root.ensure()
}
