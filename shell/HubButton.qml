import QtQuick

// The hub's action button: compact rounded surface, themed with Auspex tokens.
Rectangle {
  id: btn

  property string label: ""
  property bool selected: false
  signal clicked()

  readonly property bool hovered: mouse.containsMouse && btn.enabled

  implicitWidth: labelText.implicitWidth + 24
  implicitHeight: 28
  radius: 8
  opacity: btn.enabled ? 1 : 0.45
  activeFocusOnTab: btn.enabled
  Accessible.role: Accessible.Button
  Accessible.name: btn.label
  Accessible.description: btn.selected ? "selected" : ""
  color: btn.selected
    ? Config.color("selectedFill", "#26f04a32")
    : (btn.hovered ? Config.color("islandSurfaceHover", "#1fe6dfd1") : Config.color("surface", "#171d21"))
  border.width: 1
  border.color: btn.activeFocus
    ? Config.color("accent", "#f04a32")
    : (btn.selected
      ? Config.color("islandHairlineStrong", "#4df04a32")
      : Config.color("border", "#2a3035"))
  Keys.onPressed: function(event) {
    if (!btn.enabled) return
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
      btn.clicked()
      event.accepted = true
    }
  }
  Behavior on color { ColorAnimation { duration: 120 } }

  Text {
    id: labelText
    anchors.centerIn: parent
    text: btn.label
    color: btn.selected ? Config.color("accent", "#f04a32") : Config.color("foreground", "#e6dfd1")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 10
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: btn.enabled
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
      if (btn.enabled) btn.forceActiveFocus()
      btn.clicked()
    }
  }
}
