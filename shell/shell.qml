import QtQuick
import Quickshell
import Quickshell.Io
import "."

// Auspex: the island, the feature hub and their shared state. One Island per
// screen; each draws its own top-center layer-shell surface, so no bar is
// required.
ShellRoot {
  id: shell

  property Ui ui: Ui {}
  property Notifier notifier: Notifier {}

  Variants {
    model: Quickshell.screens

    Item {
      id: screenSlot
      required property var modelData

      Loader {
        active: Features.isInstalled("island")
        sourceComponent: islandComponent
        onLoaded: {
          item.screen = screenSlot.modelData
          item.ui = shell.ui
          item.notifier = shell.notifier
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens

    CleaningWindow {
      ui: shell.ui
    }
  }

  SettingsWindow {
    ui: shell.ui
  }

  CommandBarWindow {
    ui: shell.ui
  }

  ScratchpadWindow {
    ui: shell.ui
  }

  QuickPanelWindow {
    ui: shell.ui
  }

  RadialWindow {
    ui: shell.ui
  }

  SwitcherWindow {
    ui: shell.ui
  }

  CaptureEditorWindow {
    ui: shell.ui
  }

  Variants {
    model: shell.ui ? shell.ui.pins : []

    PinWindow {
      required property var modelData
      ui: shell.ui
      path: String(modelData)
      index: shell.ui ? shell.ui.pins.indexOf(String(modelData)) : 0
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
    function settings(): void { shell.ui.settingsOpen = !shell.ui.settingsOpen }
    function settingsPage(section: string): void {
      shell.ui.settingsSection = section
      shell.ui.settingsOpen = true
    }
    function command(): void { shell.ui.commandOpen = !shell.ui.commandOpen }
    function scratchpad(): void { shell.ui.scratchpadOpen = !shell.ui.scratchpadOpen }
    function quick(): void { shell.ui.quickOpen = !shell.ui.quickOpen }
    function radial(): void { shell.ui.radialOpen = !shell.ui.radialOpen }
    function cleaning(): void { shell.ui.cleaningOpen = !shell.ui.cleaningOpen }
    function switcher(): void { shell.ui.switcherOpen = !shell.ui.switcherOpen }
    function maximize(): void { Quickshell.execDetached([Config.platformDir + "/windows", "maximize"]) }
    function output(): void { Sound.cycleSink() }
    function editor(path: string): void {
      shell.ui.editorPath = path
      shell.ui.editorOpen = true
      shell.ui.editorRevision = shell.ui.editorRevision + 1
    }
    function pin(path: string): void {
      shell.ui.pins = shell.ui.pins.concat([path])
    }
    function unpin(path: string): void {
      shell.ui.pins = shell.ui.pins.filter(function(item) { return item !== path })
    }
    function page(id: string): void {
      if (!shell.ui.island) return
      shell.ui.island.page = id
      shell.ui.island.extension = ""
      shell.ui.islandPinned = true
    }
  }

  Component {
    id: islandComponent

    Island {}
  }

  Component.onCompleted: {
    Calendar.refresh()
    BluetoothSleep.ensure()
    AutoQuit.ensure()
    Input.sync()
    Tray.check()
    MonitorAlerts.ensure()
  }
}
