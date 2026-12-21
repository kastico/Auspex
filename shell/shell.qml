import QtQuick
import Quickshell
import Quickshell.Io
import "."

// Auspex: the dynamic island on its own. One Island per screen; each draws its
// own top-center layer-shell surface, so no bar is required.
ShellRoot {
  id: shell

  property Ui ui: Ui {}
  property Notifier notifier: Notifier {}

  Variants {
    model: Quickshell.screens

    Item {
      required property var modelData

      Island {
        screen: parent.modelData
        ui: shell.ui
        notifier: shell.notifier
      }
    }
  }

  IpcHandler {
    target: "auspex"

    function toggle(): void { shell.ui.toggleIsland() }
    function open(): void { shell.ui.islandPinned = true }
    function close(): void {
      shell.ui.islandPinned = false
      if (shell.ui.island) shell.ui.island.close()
    }
    function extension(id: string): void {
      if (!shell.ui.island) return
      shell.ui.island.page = "tools"
      shell.ui.island.extension = id
      shell.ui.islandPinned = true
    }
  }
}
