import QtQuick
import ".."

// Watch setup: pick a screen region, optionally wait for a word, and see the
// live status of the watch.
Item {
  id: page

  property string matchField: Watch.match

  readonly property int contentHeight: Math.min(342, Math.max(198, cards.implicitHeight))
  implicitHeight: page.contentHeight

  Connections {
    target: Watch
    function onStateChanged() { page.matchField = Watch.match }
  }

  function commitMatch() {
    Watch.run(["match", page.matchField])
  }

  Column {
    id: cards
    width: parent.width
    spacing: 8

    // Region card
    Rectangle {
      width: parent.width
      height: 64
      radius: 14
      color: Config.color("islandSurface", "#12e6dfd1")
      border.width: 1
      border.color: Config.color("islandHairline", "#26f04a32")

      Column {
        x: 12
        y: 9
        width: parent.width - 24
        spacing: 6

        Text {
          text: "WATCHED REGION"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.right: buttons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: Watch.geometry !== "" ? Watch.geometry : "no region picked"
            color: Watch.geometry !== "" ? Config.color("foreground", "#e6dfd1") : Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }

          Row {
            id: buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            HubButton {
              label: Watch.geometry !== "" ? "Region" : "Pick Region"
              onClicked: Watch.run(["pick"])
            }

            HubButton {
              label: "Window"
              onClicked: Watch.run(["set-window"])
            }

            HubButton {
              visible: Watch.geometry !== ""
              label: "Clear"
              onClicked: Watch.run(["clear"])
            }
          }
        }
      }
    }

    // Waiting-for text card
    Rectangle {
      width: parent.width
      height: 68
      radius: 14
      color: Config.color("islandSurface", "#12e6dfd1")
      border.width: 1
      border.color: Config.color("islandHairline", "#26f04a32")

      Column {
        x: 12
        y: 9
        width: parent.width - 24
        spacing: 5

        Text {
          text: "ALERT WHEN TEXT APPEARS"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Rectangle {
          width: parent.width
          height: 28
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: matchInput
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: page.matchField
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            clip: true
            onTextEdited: page.matchField = matchInput.text
            onEditingFinished: page.commitMatch()
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: matchInput.text === ""
            text: Watch.ocr ? "word or phrase to wait for" : "OCR needs tesseract installed"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }
    }

    // Poll interval + notifications
    Row {
      spacing: 6

      HubButton {
        label: "every " + (Watch.intervalMs / 1000).toFixed(0) + "s"
        onClicked: {
          var values = [1000, 2000, 3000, 5000, 10000]
          var idx = values.indexOf(Number(Watch.intervalMs))
          Watch.run(["config", "set", "intervalMs", String(values[(idx + 1) % values.length])])
        }
      }

      HubButton {
        label: "Notify: " + (Watch.notify ? "On" : "Off")
        selected: Watch.notify
        onClicked: Watch.run(["config", "set", "notify", Watch.notify ? "off" : "on"])
      }
    }

    // Live status
    Column {
      width: parent.width
      spacing: 3

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (Watch.geometry === "") return "pick a region to start watching"
          if (Watch.matched) return "found \"" + Watch.match + "\" in the watched region"
          if (Watch.changed) return "the watched region changed"
          return "watching · a change alerts the companion"
        }
        color: Watch.changed || Watch.matched
          ? Config.color("accent", "#f04a32")
          : Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Text {
        width: parent.width
        visible: Watch.text !== ""
        elide: Text.ElideRight
        text: Watch.text
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Repeater {
        model: Watch.history.slice(-3).reverse()

        Text {
          required property var modelData
          width: cards.width
          elide: Text.ElideRight
          text: (modelData.kind === "match" ? "✓ matched" : "◉ changed") + " · "
            + Qt.formatDateTime(new Date(Number(modelData.at || 0) * 1000), "HH:mm:ss")
            + (modelData.text ? " · " + String(modelData.text) : "")
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
        }
      }
    }
  }
}
