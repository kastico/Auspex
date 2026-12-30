import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Radial menu: a wheel of quick actions around the pointer. Open with
// `auspex ipc call auspex radial`; click an action, press 1..9, or Esc.
PanelWindow {
  id: window

  property var ui
  property real cursorX: 960
  property real cursorY: 540
  property var customOrder: []

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property real ringRadius: 118
  readonly property real centerX: Math.max(ringRadius + 44, Math.min((window.targetScreen ? window.targetScreen.width : 1920) - ringRadius - 44, window.cursorX))
  readonly property real centerY: Math.max(ringRadius + 44, Math.min((window.targetScreen ? window.targetScreen.height : 1080) - ringRadius - 44, window.cursorY))
  readonly property var availableItems: {
    var tick = Features.revision
    var out = []
    out.push({ id: "lock", title: "Lock", glyph: "▣" })
    if (Features.isInstalled("screenshot")) out.push({ id: "shot", title: "Region", glyph: "󰒅" })
    if (Features.isInstalled("clipboardHistory")) out.push({ id: "clipboard", title: "Clipboard", glyph: "▤" })
    if (Features.isInstalled("mixer") || Features.isInstalled("soundOutputSwitcher")) {
      out.push({ id: "mixer", title: "Sound", glyph: "󰕾" })
    }
    if (Features.isInstalled("soundOutputSwitcher")) {
      out.push({ id: "output", title: "Output", glyph: "↔" })
    }
    if (Features.isInstalled("commandBar")) out.push({ id: "command", title: "Command", glyph: "▸" })
    if (Features.isInstalled("scratchpad")) out.push({ id: "scratchpad", title: "Notes", glyph: "▫" })
    if (Features.isInstalled("quickToggles")) out.push({ id: "toggles", title: "Toggles", glyph: "◈" })
    out.push({ id: "island", title: "Island", glyph: "✦" })
    return out
  }
  readonly property var items: {
    var available = window.availableItems
    if (!Array.isArray(window.customOrder) || window.customOrder.length === 0) return available
    var ordered = []
    for (var i = 0; i < window.customOrder.length; i++) {
      for (var j = 0; j < available.length; j++) {
        if (available[j].id === window.customOrder[i]) {
          ordered.push(available[j])
          break
        }
      }
    }
    if (ordered.length === 0) return available
    return ordered
  }

  screen: window.targetScreen
  anchors.top: true
  anchors.left: true
  implicitWidth: window.targetScreen ? window.targetScreen.width : 1920
  implicitHeight: window.targetScreen ? window.targetScreen.height : 1080
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.radialOpen : false

  onVisibleChanged: {
    if (window.visible) {
      cursorProc.running = true
      radialListProc.running = true
      keyCatcher.forceActiveFocus()
    } else if (window.ui) {
      window.ui.radialOpen = false
    }
  }

  function closeRadial() {
    if (window.ui) window.ui.radialOpen = false
  }

  function runItem(id) {
    window.closeRadial()
    switch (id) {
    case "output":
      Quickshell.execDetached([Config.platformDir + "/audio", "cycle-sink"])
      break
    case "lock":
      Quickshell.execDetached([Config.platformDir + "/toggles", "lock"])
      break
    case "shot":
      Quickshell.execDetached([Config.platformDir + "/action", "run", "capture.region"])
      break
    case "clipboard":
      Config.ipc("auspex", "page", "clipboard")
      break
    case "mixer":
      Config.ipc("auspex", "page", "mixer")
      break
    case "command":
      Config.ipc("auspex", "command")
      break
    case "scratchpad":
      Config.ipc("auspex", "scratchpad")
      break
    case "toggles":
      Config.ipc("auspex", "page", "toggles")
      break
    case "island":
      Config.ipc("auspex", "toggle")
      break
    }
  }

  property Process radialListProc: Process {
    command: [Config.platformDir + "/radial", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.customOrder = Array.isArray(data.items) ? data.items : []
        } catch (e) {}
      }
    }
  }

  property Process cursorProc: Process {
    command: ["hyprctl", "cursorpos", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.cursorX = Number(data.x) || window.cursorX
          window.cursorY = Number(data.y) || window.cursorY
        } catch (e) {}
      }
    }
  }

  Item {
    id: keyCatcher
    anchors.fill: parent
    focus: true

    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) {
        window.closeRadial()
        event.accepted = true
        return
      }
      var index = event.key - Qt.Key_1
      if (index >= 0 && index < window.items.length) {
        window.runItem(window.items[index].id)
        event.accepted = true
      }
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: window.closeRadial()
    }

    Rectangle {
      x: Math.round(window.centerX - 5)
      y: Math.round(window.centerY - 5)
      width: 10
      height: 10
      radius: 5
      color: Config.color("accent", "#f04a32")
      opacity: 0.85
    }

    Repeater {
      model: window.items

      Item {
        id: ringItem
        required property var modelData
        required property int index
        readonly property real angle: (Math.PI * 2 * ringItem.index / window.items.length) - Math.PI / 2
        readonly property real radius: window.ringRadius
        x: Math.round(window.centerX + Math.cos(ringItem.angle) * ringItem.radius - 38)
        y: Math.round(window.centerY + Math.sin(ringItem.angle) * ringItem.radius - 38)
        width: 76
        height: 76

        Rectangle {
          anchors.fill: parent
          radius: 38
          color: itemMouse.containsMouse
            ? Config.color("islandSurfaceHover", "#1fe6dfd1")
            : Config.color("surface", "#171d21")
          border.width: 1
          border.color: itemMouse.containsMouse
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("border", "#2a3035")
          Behavior on color { ColorAnimation { duration: 110 } }

          Column {
            anchors.centerIn: parent
            spacing: 2

            Glyph {
              anchors.horizontalCenter: parent.horizontalCenter
              text: ringItem.modelData.glyph || "◆"
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 16
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: ringItem.modelData.title || ""
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }
          }
        }

        MouseArea {
          id: itemMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: window.runItem(ringItem.modelData.id)
        }
      }
    }
  }
}
