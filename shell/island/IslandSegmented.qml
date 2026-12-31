import QtQuick
import ".."

// macOS-style segmented control for island pages.
Rectangle {
  id: root

  property var options: []
  property string current: ""
  signal picked(string id)

  height: 30
  radius: 9
  color: Config.color("islandTile", "#0dffffff")
  border.width: 1
  border.color: Config.color("islandHairline", "#26f04a32")

  Row {
    anchors.fill: parent
    anchors.margins: 2
    spacing: 2

    Repeater {
      model: root.options

      Rectangle {
        id: segment
        required property var modelData
        readonly property bool active: root.current === String(modelData.id)
        width: (root.width - 4 - 2 * Math.max(0, root.options.length - 1)) / Math.max(1, root.options.length)
        height: parent.height
        radius: 7
        color: segment.active
          ? Config.color("buttonHover", "#48484a")
          : (segmentMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
        Behavior on color { ColorAnimation { duration: 120 } }

        Text {
          anchors.centerIn: parent
          width: parent.width - 8
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          text: String(segment.modelData.label || "")
          color: segment.active
            ? Config.color("foreground", "#f5f5f7")
            : Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 10
          font.weight: segment.active ? Font.DemiBold : Font.Normal
        }

        MouseArea {
          id: segmentMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.picked(String(segment.modelData.id))
        }
      }
    }
  }
}
