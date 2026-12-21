import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Input Features status: compositor-side ones apply automatically; the
// interception Features need the auspex-input helper with /dev/input and
// /dev/uinput access.
Item {
  id: page

  property bool available: Input.available
  property string reason: Input.reason
  property string status: ""

  readonly property int contentHeight: 272

  implicitHeight: page.contentHeight

  function refresh() {
    if (!statusProc.running) statusProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: statusProc
    command: [Config.platformDir + "/input", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.available = !!data.available
          page.reason = String(data.reason || "")
        } catch (e) {}
      }
    }
  }

  Column {
    width: parent.width
    spacing: 10

    Rectangle {
      width: parent.width
      height: 86
      radius: 14
      color: Config.color("islandSurface", "#12e6dfd1")
      border.width: 1
      border.color: Config.color("islandHairline", "#26f04a32")

      Column {
        x: 12
        y: 10
        width: parent.width - 24
        spacing: 4

        Text {
          text: "input helper"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Text {
          width: parent.width
          elide: Text.ElideRight
          text: page.available ? "access ok · helper available" : "needs access"
          color: page.available
            ? Config.color("success", "#56b7a5")
            : Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          font.bold: true
        }

        Text {
          width: parent.width
          visible: !page.available
          wrapMode: Text.WordWrap
          text: page.reason
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }
      }
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      visible: !page.available
      text: "to enable interception:  sudo usermod -aG input $USER  ·  add a udev rule for /dev/uinput:  KERNEL==\"uinput\", TAG+=\"uaccess\"  ·  then log out and back in"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      text: "focus follows mouse, mouse acceleration, scroll speed and Super key apply through the compositor. The other input features (scroll tricks, mouse buttons, middle click, debouncing, snippets, quit protection) need the helper."
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
    }

    Text {
      width: parent.width
      wrapMode: Text.WordWrap
      text: "snippets: ~/.config/auspex/snippets.json · other options: ~/.config/auspex/input.json"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
    }

    Item {
      width: parent.width
      height: 28

      HubButton {
        anchors.left: parent.left
        label: "re-check"
        onClicked: page.refresh()
      }
    }
  }
}
