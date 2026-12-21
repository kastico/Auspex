import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Island settings: compact badge mode, music wings, alert switches, and which
// widgets/extensions live in the Island (independent of bar.right). Writes
// overrides through platform/island-config and platform/island-widgets into
// ~/.config/auspex/tokens.json (hot-reloaded).
Item {
  id: page

  property var ui
  property var notifier
  property var widgets: []

  readonly property var cfg: Config.tokens.island || ({})
  readonly property string badgeMode: Config.value(page.cfg, "badges", "finished")
  readonly property bool musicWings: Config.value(page.cfg, "musicWings", true)
  readonly property string musicStyle: Config.value(page.cfg, "musicStyle", "art")
  readonly property bool notifyFinish: Config.value(page.cfg, "notifyFinish", true)
  readonly property bool notifyAttention: Config.value(page.cfg, "notifyAttention", true)
  readonly property int contentHeight: content.implicitHeight

  implicitHeight: contentHeight

  function setValue(key, value) {
    setProc.command = [Config.platformDir + "/island-config", "set", key, String(value)]
    if (!setProc.running) setProc.running = true
  }

  Process {
    id: setProc
    command: []
  }

  Flickable {
    id: flick
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 4
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: content
      width: flick.width - 8
      spacing: 12

      // ----- Compact island -----
      Column {
        width: parent.width
        spacing: 6

        Text {
          text: "compact island"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "agent badges"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Repeater {
              model: [
                { id: "finished", label: "finish" },
                { id: "running", label: "running" },
                { id: "off", label: "off" }
              ]

              Rectangle {
                id: option
                required property var modelData
                readonly property bool selected: page.badgeMode === option.modelData.id
                width: optionLabel.implicitWidth + 16
                height: 22
                radius: 6
                color: option.selected
                  ? Config.color("islandSurfaceHover", "#1affffff")
                  : (optionMouse.containsMouse ? Config.color("islandSurface", "#12ffffff") : "transparent")
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                  id: optionLabel
                  anchors.centerIn: parent
                  text: option.modelData.label
                  color: option.selected ? Config.color("foreground", "#ffffff") : Config.color("muted", "#9a9a9a")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                  font.bold: option.selected
                }

                MouseArea {
                  id: optionMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: page.setValue("badges", option.modelData.id)
                }
              }
            }
          }
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "music artwork + bars"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.musicWings
            onToggled: page.setValue("musicWings", !page.musicWings)
          }
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "music wing"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Repeater {
              model: [
                { id: "art", label: "art cover" },
                { id: "title", label: "song name" }
              ]

              Rectangle {
                id: musicOption
                required property var modelData
                readonly property bool selected: page.musicStyle === musicOption.modelData.id
                width: musicLabel.implicitWidth + 16
                height: 22
                radius: 6
                color: musicOption.selected
                  ? Config.color("islandSurfaceHover", "#1affffff")
                  : (musicOptionMouse.containsMouse ? Config.color("islandSurface", "#12ffffff") : "transparent")
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                  id: musicLabel
                  anchors.centerIn: parent
                  text: musicOption.modelData.label
                  color: musicOption.selected ? Config.color("foreground", "#ffffff") : Config.color("muted", "#9a9a9a")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                  font.bold: musicOption.selected
                }

                MouseArea {
                  id: musicOptionMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: page.setValue("musicStyle", musicOption.modelData.id)
                }
              }
            }
          }
        }
      }

      // ----- Alerts -----
      Column {
        width: parent.width
        spacing: 6

        Text {
          text: "alert badges"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "when an agent finishes"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.notifyFinish
            onToggled: page.setValue("notifyFinish", !page.notifyFinish)
          }
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "when an agent needs input"
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.notifyAttention
            onToggled: page.setValue("notifyAttention", !page.notifyAttention)
          }
        }
      }

      // ----- Island widgets -----
      WidgetsManager {
        width: parent.width
        widgets: page.widgets
        ui: page.ui
        notifier: page.notifier
      }
    }
  }

  Rectangle {
    visible: flick.contentHeight > flick.height
    width: 3
    height: Math.max(18, flick.height * flick.height / flick.contentHeight)
    radius: 1.5
    color: Config.color("islandScroll", "#33ffffff")
    x: flick.width - 3
    y: flick.contentHeight > flick.height
      ? flick.contentY / (flick.contentHeight - flick.height) * (flick.height - height)
      : 0
  }
}
