import QtQuick

// The hub's action button: compact rounded surface, themed with Auspex tokens.
Rectangle {
  id: btn

  property string label: ""
  property bool selected: false
  signal clicked()

  readonly property bool hovered: mouse.containsMouse && btn.enabled

  implicitWidth: labelText.implicitWidth + 20
  implicitHeight: 28
  radius: 9
  opacity: btn.enabled ? 1 : 0.45
  activeFocusOnTab: btn.enabled
  Accessible.role: Accessible.Button
  Accessible.name: btn.label
  Accessible.description: btn.selected ? "selected" : ""
  color: btn.selected
    ? Config.color("accent", "#4c8dff")
    : (btn.hovered ? Config.color("buttonHover", "#48484a")
      : (btn.activeFocus ? Config.color("buttonHover", "#48484a") : Config.color("button", "#3a3a3c")))
  border.width: 1
  border.color: btn.activeFocus
    ? Config.color("accent", "#4c8dff")
    : (btn.selected ? Config.color("accent", "#4c8dff") : Config.color("border", "#3a3a3c"))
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
    color: btn.selected ? "#ffffff" : Config.color("foreground", "#f5f5f7")
    font.family: Config.value(Config.font, "family", "Noto Sans")
    font.pixelSize: 10
    font.weight: Font.DemiBold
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
