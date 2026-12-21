import QtQuick
import ".."

// Small Auspex-style switch.
Rectangle {
  id: root

  property bool checked: false
  signal toggled()

  width: 32
  height: 18
  radius: 9
  color: root.checked
    ? Config.color("success", "#67b26f")
    : Config.color("islandSurfaceHover", "#1affffff")
  Behavior on color { ColorAnimation { duration: 180 } }

  Rectangle {
    width: 14
    height: 14
    radius: 7
    y: 2
    x: root.checked ? root.width - width - 2 : 2
    color: "#f4f4f6"
    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled()
  }
}
