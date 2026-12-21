import QtQuick
import "."

Item {
  id: root

  property real value: 0
  property color fillColor: Config.color("accent", "#f04a32")

  implicitHeight: 6

  Rectangle {
    anchors.fill: parent
    radius: 3
    color: Config.color("border", "#333333")
  }

  Rectangle {
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width * Math.max(0, Math.min(1, root.value))
    height: parent.height
    radius: 3
    color: root.fillColor
  }
}
