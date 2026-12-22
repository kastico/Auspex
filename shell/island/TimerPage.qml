import QtQuick
import ".."

// Timers, a stopwatch and focused work sessions. State lives in Timers so the
// compact pill keeps the same countdown while the panel is closed.
Item {
  id: page

  readonly property var modeOptions: [
    { id: "timer", title: "Timer" },
    { id: "stopwatch", title: "Stopwatch" },
    { id: "focus", title: "Focus" }
  ]
  readonly property var timerPresets: [1, 5, 10, 25]
  readonly property var focusPresets: [15, 25, 45]
  readonly property var breakPresets: [5, 10, 15]
  readonly property string caption: {
    if (Timers.lastDone !== "" && !Timers.running) return Timers.lastDone
    if (Timers.mode === "focus") {
      return Timers.focusBreak
        ? "break · " + Timers.breakMinutes + " min"
        : "focus · " + Timers.focusMinutes + " min"
    }
    if (Timers.mode === "stopwatch") return "stopwatch"
    return "timer · " + Math.round(Timers.timerTotal / 60) + " min"
  }
  readonly property int contentHeight: Math.min(342, Math.max(Timers.mode === "focus" ? 228 : 196, cards.implicitHeight))

  implicitHeight: page.contentHeight

  Flickable {
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: cards.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

  Column {
    id: cards
    width: parent.width
    spacing: 10

    // Mode chips
    Item {
      width: parent.width
      height: 28

      Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
          model: page.modeOptions

          HubButton {
            id: modeChip
            required property var modelData
            label: modeChip.modelData.title
            selected: Timers.mode === modeChip.modelData.id
            onClicked: Timers.pickMode(modeChip.modelData.id)
          }
        }
      }
    }

    // Big readout and caption
    Column {
      width: parent.width
      spacing: 2

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Timers.display
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 32
        font.bold: true
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: page.caption
        color: Timers.lastDone !== "" && !Timers.running
          ? Config.color("accent", "#f04a32")
          : Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }

    // Start / Reset
    Item {
      width: parent.width
      height: 28

      Row {
        anchors.centerIn: parent
        spacing: 8

        HubButton {
          label: Timers.running ? "Pause" : "Start"
          selected: Timers.running
          onClicked: Timers.toggle()
        }

        HubButton {
          label: "Reset"
          onClicked: Timers.reset()
        }
      }
    }

    // Mode presets
    Column {
      width: parent.width
      spacing: 6

      Item {
        visible: Timers.mode === "timer"
        width: parent.width
        height: visible ? 28 : 0

        Row {
          anchors.centerIn: parent
          spacing: 6

          Repeater {
            model: page.timerPresets

            HubButton {
              id: timerPreset
              required property var modelData
              label: timerPreset.modelData + "m"
              selected: Timers.timerTotal === timerPreset.modelData * 60
              onClicked: Timers.setTimerMinutes(timerPreset.modelData)
            }
          }
        }
      }

      Item {
        visible: Timers.mode === "focus"
        width: parent.width
        height: visible ? 56 : 0

        Column {
          anchors.centerIn: parent
          spacing: 6

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "focus"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            Repeater {
              model: page.focusPresets

              HubButton {
                id: focusPreset
                required property var modelData
                label: focusPreset.modelData + "m"
                selected: Timers.focusMinutes === focusPreset.modelData
                onClicked: Timers.setFocusMinutes(focusPreset.modelData)
              }
            }
          }

          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "break"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            Repeater {
              model: page.breakPresets

              HubButton {
                id: breakPreset
                required property var modelData
                label: breakPreset.modelData + "m"
                selected: Timers.breakMinutes === breakPreset.modelData
                onClicked: Timers.setBreakMinutes(breakPreset.modelData)
              }
            }
          }
        }
      }
    }

    // Extra timers
    Item {
      width: parent.width
      height: 26

      Row {
        anchors.centerIn: parent
        spacing: 6

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "extra"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: [1, 5, 10, 25]

          HubButton {
            required property var modelData
            implicitHeight: 24
            label: "+" + modelData + "m"
            onClicked: Timers.addExtraTimer(modelData)
          }
        }
      }
    }

    Repeater {
      model: Timers.extraTimers

      Rectangle {
        id: extraRow
        required property var modelData
        width: parent.width
        height: 38
        radius: 10
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: extraRow.modelData.finished
          ? Config.color("islandHairlineStrong", "#4df04a32")
          : Config.color("islandHairline", "#26f04a32")

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.right: extraButtons.left
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          text: extraRow.modelData.label + " · " + Timers.fmt(extraRow.modelData.left, true)
          color: extraRow.modelData.finished
            ? Config.color("accent", "#f04a32")
            : Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          font.bold: true
        }

        Row {
          id: extraButtons
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 5

          HubButton {
            implicitHeight: 22
            label: extraRow.modelData.finished ? "again" : (extraRow.modelData.running ? "pause" : "start")
            onClicked: Timers.toggleExtra(extraRow.modelData.id)
          }

          HubButton {
            implicitHeight: 22
            label: "×"
            onClicked: Timers.removeExtra(extraRow.modelData.id)
          }
        }
      }
    }
  }
  }
}