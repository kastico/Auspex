import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Text {
  id: root

  property var info: ({})

  Process {
    id: check
    command: [Config.platformDir + "/updates", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          root.info = { count: Array.isArray(data.updates) ? data.updates.length : 0 }
        } catch (e) {
          root.info = ({})
        }
      }
    }
  }

  Timer {
    interval: 30 * 60 * 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: check.running = true
  }

  text: "󰇚"
  color: root.info.count > 0 ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
  font.family: Config.value(Config.font, "family", "monospace")
  font.pixelSize: Config.value(Config.font, "size", 12)
  verticalAlignment: Text.AlignVCenter

  MouseArea {
    anchors.fill: parent
    onClicked: Quickshell.execDetached(Config.terminal.concat([Config.platformDir + "/update-apply"]))
  }
}
