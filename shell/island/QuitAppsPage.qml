import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Open windows (Hyprland): quit one, all, or all but the front one.
Item {
  id: page

  property var windows: []
  property bool available: true
  property string status: ""

  readonly property var activeWindow: page.windows.filter(function(item) { return item.active })[0] || null
  readonly property int contentHeight: Math.min(342, Math.max(64, 70
    + (page.windows.length === 0 ? 96 : page.windows.length * 44 + Math.max(0, page.windows.length - 1) * 6) + 16))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function quit(pid) {
    if (actionProc.running) return
    actionProc.command = [Config.platformDir + "/windows", "quit", String(pid)]
    actionProc.running = true
  }

  function quitAll(exceptPid) {
    if (actionProc.running) return
    var command = [Config.platformDir + "/windows", "quit-all"]
    if (exceptPid > 0) command.push("--except", String(exceptPid))
    actionProc.command = command
    actionProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/windows", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.available = data.available !== false
          page.windows = Array.isArray(data.windows) ? data.windows : []
        } catch (e) {}
      }
    }
  }

  Process {
    id: actionProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.closed !== undefined) page.status = "quit " + data.closed + (data.closed === 1 ? " app" : " apps")
          else page.status = data.ok ? "quit" : (data.error || "could not quit")
        } catch (e) {
          page.status = "could not quit"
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
          text: "open apps · " + page.windows.length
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
            label: "others"
            enabled: page.windows.length > 1 && page.activeWindow !== null
            onClicked: page.quitAll(page.activeWindow ? page.activeWindow.pid : 0)
          }

          HubButton {
            label: "quit all"
            enabled: page.windows.length > 0
            onClicked: page.quitAll(0)
          }
        }
      }

      RowLayout {
        visible: page.windows.length === 0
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
            text: "■"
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
            text: page.available ? "no open windows" : "windows unavailable"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.available ? "open apps show up here" : "needs a compositor adapter"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.windows

        Rectangle {
          id: winRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: winRow.modelData.active
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: quitButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: winRow.modelData.title || ""
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: (winRow.modelData.class || "window")
                + (winRow.modelData.active ? " · front" : "") + " · pid " + winRow.modelData.pid
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          HubButton {
            id: quitButton
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            label: "quit"
            onClicked: page.quit(winRow.modelData.pid)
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
