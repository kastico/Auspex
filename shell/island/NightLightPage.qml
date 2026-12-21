import QtQuick
import QtQuick.Layouts
import ".."

// Night light: a warm tint on the display, with one switch and a warmth slider.
Item {
  id: page

  property bool active: false
  property int temperature: 4000
  property bool available: true
  signal toggled()
  signal moved(int value)

  readonly property int warmest: 2000
  readonly property int coolest: 6500
  readonly property int contentHeight: 116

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
    opacity: page.available ? 1 : 0.45

    Column {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      spacing: 12

      RowLayout {
        width: parent.width
        spacing: 10

        Text {
          text: "☾"
          color: page.active ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 18
        }

        Column {
          Layout.fillWidth: true
          spacing: 3

          Text {
            text: "Night light"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            font.bold: true
          }

          Text {
            width: parent.width
            text: !page.available
              ? "hyprsunset is not running"
              : (page.active ? page.temperature + " K · warm tint" : "off · normal colors")
            color: Config.color("muted", "#9a9a9a")
            elide: Text.ElideRight
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        IslandToggle {
          checked: page.active
          onToggled: page.toggled()
        }
      }

      RowLayout {
        width: parent.width
        spacing: 10

        Text {
          text: "warm"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
        }

        MiniSlider {
          Layout.fillWidth: true
          value: (page.temperature - page.warmest) / (page.coolest - page.warmest)
          enabled: page.active && page.available
          opacity: page.active && page.available ? 1 : 0.4
          onMoved: function(value) {
            page.moved(Math.round(page.warmest + value * (page.coolest - page.warmest)))
          }
        }

        Text {
          text: "cool"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
        }
      }
    }
  }
}
