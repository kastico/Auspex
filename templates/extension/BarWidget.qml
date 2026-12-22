import QtQuick

// Captive bar widget loaded by Auspex's WidgetHost. The host injects
// `ui`, `notifier` and `bar` when they exist on the root item.
Item {
  id: root

  property var ui
  property var notifier
  property var bar

  implicitWidth: 28
  implicitHeight: 24

  Rectangle {
    anchors.fill: parent
    radius: 7
    color: mouse.containsMouse ? "#1fffffff" : "transparent"

    Text {
      anchors.centerIn: parent
      text: "✦"
      color: "#4c8dff"
      font.pixelSize: 12
    }

    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        if (root.ui) root.ui.islandPinned = !root.ui.islandPinned
      }
    }
  }
}
