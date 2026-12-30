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

      Text {
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        text: "Settings"
        color: Config.color("foreground", "#f5f5f7")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 12
        font.weight: Font.DemiBold
      }

      Rectangle {
        id: closeBtn
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 28
        height: 28
        radius: 14
        color: closeMouse.containsMouse
          ? Config.color("buttonHover", "#48484a")
          : Config.color("button", "#3a3a3c")

        Glyph {
          anchors.centerIn: parent
          text: "✕"
          color: Config.color("foreground", "#f5f5f7")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 12
        }

        MouseArea {
          id: closeMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: window.closeWindow()
        }
      }
    }

    Item {
      id: hubArea
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: titleBar.bottom
      anchors.bottom: parent.bottom

      FeatureHub {
        ui: window.ui
        requestedSpecial: window.ui ? window.ui.settingsSection : ""
        anchors.fill: parent
        anchors.leftMargin: 1
        anchors.rightMargin: 1
        anchors.bottomMargin: 1
      }
    }
  }
}
