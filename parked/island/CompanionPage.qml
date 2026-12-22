import QtQuick
import ".."

// The companion's page: a bigger face, what it last said, and a way to say hi.
Item {
  id: page

  readonly property int contentHeight: 176

  implicitHeight: page.contentHeight

  Rectangle {
    width: parent.width
    height: page.contentHeight
    radius: 16
    color: Config.color("islandSurface", "#12e6dfd1")
    border.width: 1
    border.color: Config.color("islandHairline", "#26f04a32")

    Column {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - 32
      spacing: 8

      Item {
        width: parent.width
        height: 56

        Mascot {
          anchors.centerIn: parent
          size: 32
          animate: true
        }
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: Companion.line !== "" ? Companion.line : "…"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: "says hello now and then and reacts to what happens"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        HubButton {
          label: "Say Hello"
          onClicked: Companion.greet()
        }

        HubButton {
          label: "Greetings: " + (Companion.greetingsEnabled ? "On" : "Off")
          selected: Companion.greetingsEnabled
          onClicked: {
            Companion.greetingsEnabled = !Companion.greetingsEnabled
            Companion.saveSettings()
          }
        }

        HubButton {
          label: "every " + Math.round(Companion.greetInterval / 60000) + "m"
          onClicked: {
            var values = [30000, 60000, 300000, 900000]
            var idx = values.indexOf(Number(Companion.greetInterval))
            Companion.greetInterval = values[(idx + 1) % values.length]
            Companion.saveSettings()
          }
        }
      }
    }
  }
}
