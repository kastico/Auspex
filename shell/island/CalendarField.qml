import QtQuick
import ".."

// Rounded text field used by the calendar event editor.
Rectangle {
  id: field

  property alias text: input.text
  property alias inputItem: input
  property string placeholder: ""

  implicitWidth: 80
  implicitHeight: 32
  height: 32
  radius: 10
  color: Config.color("islandTile", "#0dffffff")
  border.width: 1
  border.color: input.activeFocus
    ? Config.color("accent", "#4c8dff")
    : Config.color("islandHairline", "#26f04a32")

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: 11
    anchors.rightMargin: 11
    verticalAlignment: TextInput.AlignVCenter
    color: Config.color("foreground", "#e6dfd1")
    selectionColor: Config.color("accent", "#f04a32")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 11
    selectByMouse: true
  }

  Text {
    visible: input.text === ""
    anchors.left: parent.left
    anchors.leftMargin: 11
    anchors.verticalCenter: parent.verticalCenter
    text: field.placeholder
    color: Config.color("muted", "#8b918f")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 11
  }
}
