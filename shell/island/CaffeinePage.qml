import QtQuick
import ".."

// Keep-awake switch: one card, one switch, no modes to learn.
Item {
  id: page

  property bool active: false
  signal toggled()

  readonly property int contentHeight: 84

  implicitHeight: page.contentHeight

  Rectangle {
    width: parent.width
    height: page.contentHeight
    radius: 16
    color: Config.color("islandSurface", "#12ffffff")
    border.width: 1
    border.color: page.active
      ? Config.color("islandHairlineStrong", "#40ffffff")
      : Config.color("islandHairline", "#1fffffff")

    Row {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      spacing: 12

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "☕"
        color: page.active ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 20
      }

      Column {
        width: parent.width - 20 - 12 - toggle.width - 24
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
          text: "Caffeine"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
          font.bold: true
        }

        Text {
          width: parent.width
          text: page.active ? "screen stays awake" : "normal sleep and lock"
          color: Config.color("muted", "#9a9a9a")
          elide: Text.ElideRight
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }
      }

      IslandToggle {
        id: toggle
        anchors.verticalCenter: parent.verticalCenter
        checked: page.active
        onToggled: page.toggled()
      }
    }
  }
}
