import QtQuick
import ".."

Item {
  id: root

  property var ui
  property var notifier
  readonly property int count: root.notifier ? root.notifier.count : 0

  implicitWidth: 22
  implicitHeight: Math.round(Config.value(Config.bar, "height", 31) * 0.78)

  function togglePopup() {
    if (!root.ui) return
    var point = root.mapToItem(null, root.width / 2, root.height)
    root.ui.togglePopup("notifications", point.x, point.y)
  }

  Rectangle {
    anchors.fill: parent
    radius: Config.value(Config.bar, "chipRadius", 3)
    color: mouse.containsMouse || (root.ui && root.ui.popup === "notifications")
      ? Config.color("hoverFill", "#14ffffff")
      : "transparent"
  }

  Text {
    anchors.centerIn: parent
    text: root.count > 0 ? "󰂚" : "󰂛"
    color: root.count > 0
      ? Config.color("accent", "#f04a32")
      : (root.ui && root.ui.popup === "notifications" ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff"))
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: Config.value(Config.font, "size", 12)
  }

  Rectangle {
    visible: root.count > 0
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.topMargin: -1
    anchors.rightMargin: -3
    width: Math.max(12, countLabel.implicitWidth + 5)
    height: 12
    radius: 6
    color: Config.color("accent", "#f04a32")

    Text {
      id: countLabel
      anchors.centerIn: parent
      text: root.count > 9 ? "9+" : root.count
      color: Config.color("background", "#191919")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
      font.bold: true
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.togglePopup()
  }
}
