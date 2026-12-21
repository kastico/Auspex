import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Quick toggles: one-click actions (lock the session, empty the trash, clear
// the clipboard).
Item {
  id: page

  property string status: ""

  readonly property var rows: [
    { id: "lock", title: "Lock screen", hint: "lock the session now", glyph: "▣" },
    { id: "trash", title: "Empty trash", hint: "remove everything in the trash", glyph: "▧" },
    { id: "clip", title: "Clear clipboard", hint: "replace the clipboard text with nothing", glyph: "▤" }
  ]
  readonly property int contentHeight: page.rows.length * 56 + Math.max(0, page.rows.length - 1) * 6 + 22

  implicitHeight: page.contentHeight

  function run(id) {
    if (id === "clip") {
      Quickshell.clipboardText = ""
      page.status = "clipboard cleared"
      return
    }
    if (actionProc.running) return
    page.status = id === "lock" ? "locking…" : "emptying trash…"
    actionProc.command = [Config.platformDir + "/toggles", id === "lock" ? "lock" : "empty-trash"]
    actionProc.running = true
  }

  Process {
    id: actionProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.status = data.ok ? "done" : "could not do that"
        } catch (e) {
          page.status = "could not do that"
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: 6

    Repeater {
      model: page.rows

      Rectangle {
        id: toggleRow
        required property var modelData
        width: parent.width
        height: 56
        radius: 12
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Rectangle {
          id: toggleIcon
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          width: 34
          height: 34
          radius: 10
          color: Config.color("islandTile", "#0dffffff")

          Text {
            anchors.centerIn: parent
            text: toggleRow.modelData.glyph
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 14
          }
        }

        Column {
          anchors.left: toggleIcon.right
          anchors.leftMargin: 12
          anchors.right: toggleBtn.left
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: toggleRow.modelData.title
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: toggleRow.modelData.hint
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        HubButton {
          id: toggleBtn
          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          label: "run"
          onClicked: page.run(toggleRow.modelData.id)
        }
      }
    }

    Text {
      visible: page.status !== ""
      width: parent.width
      elide: Text.ElideRight
      text: page.status
      color: Config.color("accent", "#f04a32")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
    }
  }
}
