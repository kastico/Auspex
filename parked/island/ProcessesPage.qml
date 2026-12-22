import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Running processes by CPU, searchable, with a kill button per row.
Item {
  id: page

  property string query: ""
  property var processes: []
  property string status: ""

  readonly property var filtered: {
    var q = page.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < page.processes.length; i++) {
      var item = page.processes[i]
      if (q === "" || String(item.name).toLowerCase().indexOf(q) >= 0
          || String(item.command).toLowerCase().indexOf(q) >= 0) out.push(item)
    }
    return out
  }
  readonly property int contentHeight: {
    var rows = page.filtered.length === 0 ? 96 : page.filtered.length * 44 + Math.max(0, page.filtered.length - 1) * 6
    return Math.min(342, Math.max(64, 70 + rows + 16))
  }

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function kill(pid) {
    if (killProc.running) return
    killProc.command = [Config.platformDir + "/processes", "kill", String(pid)]
    killProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/processes", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.processes = Array.isArray(data.processes) ? data.processes : []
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
    interval: 5000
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
          text: "PROCESSES · " + page.processes.length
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

      Rectangle {
        width: parent.width
        height: 30
        radius: 9
        color: Config.color("surface", "#171d21")
        border.width: 1
        border.color: Config.color("border", "#2a3035")

        Text {
          id: searchGlyph
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: "󰍉"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        TextInput {
          id: searchInput
          anchors.left: searchGlyph.right
          anchors.leftMargin: 7
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          selectedTextColor: Config.color("ink", "#0e1114")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          clip: true
          onTextEdited: page.query = searchInput.text

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: searchInput.text === ""
            text: "Search processes"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      RowLayout {
        visible: page.filtered.length === 0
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
            text: "▩"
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
            text: page.query.trim() === "" ? "no processes" : "no matches"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.query.trim() === "" ? "running processes show up here" : "try another search"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.filtered

        Rectangle {
          id: procRow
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
            anchors.right: procButtons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: (procRow.modelData.name || "") + " · " + procRow.modelData.pid
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: procRow.modelData.command || ""
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          Row {
            id: procButtons
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: (Number(procRow.modelData.cpu) || 0).toFixed(1) + "% · "
                + (Number(procRow.modelData.mem) || 0).toFixed(1) + "%"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }

            HubButton {
              label: "kill"
              onClicked: page.kill(procRow.modelData.pid)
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
