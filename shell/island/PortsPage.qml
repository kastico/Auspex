import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Listening TCP/UDP ports and the process behind each one.
Item {
  id: page

  property var ports: []
  property string status: ""

  readonly property int contentHeight: {
    var rows = page.ports.length === 0 ? 96 : page.ports.length * 44 + Math.max(0, page.ports.length - 1) * 6
    return Math.min(342, Math.max(64, 42 + rows + 16))
  }

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function kill(pid) {
    if (killProc.running) return
    killProc.command = [Config.platformDir + "/ports", "kill", String(pid)]
    killProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/ports", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.ports = Array.isArray(data.ports) ? data.ports : []
        } catch (e) {}
      }
    }
  }

  Process {
    id: killProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.status = data.ok ? "process stopped" : (data.error || "could not stop")
        } catch (e) {
          page.status = "could not stop"
        }
        page.refresh()
      }
    }
  }

  Timer {
    interval: 6000
    repeat: true
    running: page.visible
    onTriggered: page.refresh()
  }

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
      spacing: 6

      Item {
        width: parent.width
        height: 28

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "LISTENING PORTS · " + page.ports.length
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          HubButton {
            label: "refresh"
            onClicked: page.refresh()
          }
        }
      }

      RowLayout {
        visible: page.ports.length === 0
        width: parent.width
        height: 96
        spacing: 14

        Rectangle {
          Layout.preferredWidth: 44
          Layout.preferredHeight: 44
          radius: 14
          color: Config.color("islandTile", "#0dffffff")

          Text {
            anchors.centerIn: parent
            text: "↔"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 18
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "no listening ports"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "open ports and their processes show up here"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.ports

        Rectangle {
          id: portRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: portButtons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: ":" + portRow.modelData.port + " · " + portRow.modelData.proto
                + (portRow.modelData.process ? " · " + portRow.modelData.process : "")
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideMiddle
              text: (portRow.modelData.addr || "*")
                + (portRow.modelData.pid > 0 ? " · pid " + portRow.modelData.pid : " · owner hidden")
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          Row {
            id: portButtons
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter

            HubButton {
              visible: portRow.modelData.pid > 0
              label: "kill"
              onClicked: page.kill(portRow.modelData.pid)
            }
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
}
