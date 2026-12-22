import QtQuick
import Quickshell
import Quickshell.Wayland

// Floating settings window in a centered overlay card, so it never gets
// tiled by the compositor. Hosts the Feature hub with a small title bar.
PanelWindow {
  id: window

  property var ui

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(1100, (window.targetScreen ? window.targetScreen.width : 1920) - 96)
  readonly property int boxH: Math.min(760, (window.targetScreen ? window.targetScreen.height : 1080) - 96)

  screen: window.targetScreen
  anchors.top: true
  anchors.left: true
  margins.top: Math.max(18, Math.round(((window.targetScreen ? window.targetScreen.height : 1080) - window.boxH) / 2))
  margins.left: Math.max(18, Math.round(((window.targetScreen ? window.targetScreen.width : 1920) - window.boxW) / 2))
  implicitWidth: window.boxW
  implicitHeight: window.boxH
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.settingsOpen : false

  onVisibleChanged: if (!window.visible && window.ui) window.ui.settingsOpen = false

  function closeWindow() {
    if (window.ui) window.ui.settingsOpen = false
  }

  Shortcut {
    sequence: "Escape"
    onActivated: window.closeWindow()
  }

  Rectangle {
    anchors.fill: parent
    radius: 18
    color: Config.color("background", "#1c1c1e")
    border.width: 1
    border.color: Config.color("border", "#3a3a3c")

    // Absorb clicks on empty card space so they never reach the hub by mistake.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.AllButtons
      onPressed: function(mouse) { mouse.accepted = true }
    }

    Rectangle {
      id: titleBar
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      height: 40
      radius: 18
      color: Config.color("background", "#1c1c1e")

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 18
        color: parent.color
      }

      Row {
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Repeater {
          model: ["#ff5f57", "#febc2e", "#28c840"]

          Rectangle {
            required property var modelData
            width: 12
            height: 12
            radius: 6
            color: modelData
          }
        }
      }

      Text {
        anchors.centerIn: parent
        text: "Auspex Settings"
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 11
        font.weight: Font.DemiBold
      }

      MouseArea {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 80
        cursorShape: Qt.PointingHandCursor
        onClicked: window.closeWindow()
      }
    }

    Item {
      id: hubArea
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: titleBar.bottom
      anchors.bottom: parent.bottom

      FeatureHub {
        anchors.fill: parent
        anchors.leftMargin: 1
        anchors.rightMargin: 1
        anchors.bottomMargin: 1
      }
    }
  }
}
