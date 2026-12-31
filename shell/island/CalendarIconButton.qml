import QtQuick
import ".."

// Small rounded icon button for month navigation.
Rectangle {
  id: btn

  property string glyph: ""
  signal clicked()

  width: 28
  height: 28
  radius: 9
  color: btnMouse.containsMouse
    ? Config.color("islandSurfaceHover", "#1fe6dfd1")
    : "transparent"

  Glyph {
    anchors.centerIn: parent
    text: btn.glyph
    color: Config.color("foreground", "#e6dfd1")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 16
  }

  MouseArea {
    id: btnMouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: btn.clicked()
  }
}
