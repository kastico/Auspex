import QtQuick
import Quickshell
import Quickshell.Wayland
import "."

// A pinned screenshot: small always-on-top image card near the top-right.
// Click × to unpin; double-click to copy the file path.
PanelWindow {
  id: pin

  property var ui
  property string path: ""
  property int index: 0

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int cardWidth: 360
  readonly property bool hovered: mouse.containsMouse

  screen: pin.targetScreen
  anchors.top: true
  anchors.right: true
  margins.top: 64 + pin.index * 24
  margins.right: 24 + pin.index * 16
  implicitWidth: pin.cardWidth
  implicitHeight: Math.min(280, Math.max(90, Math.round(pin.cardWidth * 9 / 16))) + 26
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: false
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Rectangle {
    anchors.fill: parent
    radius: 12
    color: Config.color("background", "#0e1114")
    border.width: 1
    border.color: Config.color("islandHairlineStrong", "#4df04a32")
    clip: true

    Image {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.bottom: bar.top
      source: pin.path !== "" ? "file://" + pin.path.split("/").map(function(p) { return encodeURIComponent(p) }).join("/") : ""
      sourceSize.width: pin.cardWidth
      sourceSize.height: Math.round(pin.cardWidth * 9 / 16)
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      cache: false
    }

    Rectangle {
      id: bar
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: 26
      color: Config.color("surface", "#171d21")

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 48
        elide: Text.ElideMiddle
        text: pin.path.split("/").pop()
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
      }

      HubButton {
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 20
        label: "×"
        onClicked: if (pin.ui) pin.ui.unpin(pin.path)
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    onDoubleClicked: {
      Quickshell.clipboardText = pin.path
    }
  }
}
