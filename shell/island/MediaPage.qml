import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Media tools: compress a video or image, or turn a video into a GIF, locally
// with ffmpeg. The path is typed or pasted; output lands next to the input.
Item {
  id: page

  property string input: ""
  property string status: ""
  property bool running: false

  readonly property int contentHeight: 126
  implicitHeight: page.contentHeight

  function run(mode) {
    var path = page.input.trim()
    if (path === "" || page.running) return
    page.running = true
    page.status = "running ffmpeg…"
    mediaProc.command = [Config.platformDir + "/media", mode, path]
    mediaProc.running = true
  }

  Process {
    id: mediaProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.running = false
        try {
          var data = JSON.parse(text)
          page.status = data.ok ? "saved → " + data.output : (data.error || "ffmpeg failed")
        } catch (e) {
          page.status = "ffmpeg failed"
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: 8

    Text {
      text: "media tools"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
      font.bold: true
    }

    Rectangle {
      width: parent.width
      height: 30
      radius: 9
      color: Config.color("surface", "#171d21")
      border.width: 1
      border.color: Config.color("border", "#2a3035")

      TextInput {
        id: pathInput
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: page.input
        color: Config.color("foreground", "#e6dfd1")
        selectionColor: Config.color("accent", "#f04a32")
        selectedTextColor: Config.color("ink", "#0e1114")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
        clip: true
        onTextEdited: page.input = pathInput.text
        onAccepted: page.run("video")
      }

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: pathInput.text === ""
        text: "path to a video or image"
        color: Config.color("muted", "#8b918f")
        opacity: 0.7
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }

    Row {
      spacing: 6

      HubButton {
        label: "compress video"
        enabled: !page.running
        onClicked: page.run("video")
      }

      HubButton {
        label: "compress image"
        enabled: !page.running
        onClicked: page.run("image")
      }

      HubButton {
        label: "make gif"
        enabled: !page.running
        onClicked: page.run("gif")
      }
    }

    Text {
      visible: page.status !== ""
      width: parent.width
      elide: Text.ElideMiddle
      text: page.status
      color: Config.color("accent", "#f04a32")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
    }
  }
}
