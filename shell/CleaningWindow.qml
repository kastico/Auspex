import QtQuick
import Quickshell
import Quickshell.Wayland

// Cleaning mode: a black fullscreen layer that swallows every key. Hold the
// pointer anywhere for two seconds to leave.
PanelWindow {
  id: window

  required property var modelData
  property var ui
  property real progress: 0

  screen: window.modelData
  anchors.top: true
  anchors.left: true
  implicitWidth: window.modelData && window.modelData.width ? window.modelData.width : 1920
  implicitHeight: window.modelData && window.modelData.height ? window.modelData.height : 1080
  color: "black"
  exclusionMode: ExclusionMode.Ignore
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.cleaningOpen : false

  onVisibleChanged: {
    if (window.visible) {
      window.progress = 0
      keyCatcher.forceActiveFocus()
    } else if (window.ui) {
      window.ui.cleaningOpen = false
    }
  }

  function finish() {
    window.progress = 0
    if (window.ui) window.ui.cleaningOpen = false
  }

  Item {
    id: keyCatcher
    anchors.fill: parent
    focus: true

    Keys.onPressed: function(event) {
      event.accepted = true
    }

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton
      onPressed: holdTimer.restart()
      onReleased: {
        holdTimer.stop()
        window.progress = 0
      }
    }

    Glyph {
      anchors.centerIn: parent
      text: "◌"
      color: Config.color("accent", "#f04a32")
      opacity: 0.45
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 42
    }

    Item {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 42
      width: 220
      height: 30

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        text: window.progress > 0.05
          ? "keep holding to unlock"
          : "cleaning mode · hold anywhere to unlock"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 150
        height: 4
        radius: 2
        color: Config.color("border", "#2a3035")

        Rectangle {
          width: parent.width * Math.max(0, Math.min(1, window.progress))
          height: parent.height
          radius: 2
          color: Config.color("accent", "#f04a32")
        }
      }
    }
  }

  Timer {
    id: holdTimer
    interval: 100
    repeat: true
    onTriggered: {
      window.progress += 0.05
      if (window.progress >= 1) {
        holdTimer.stop()
        window.finish()
      }
    }
  }
}
