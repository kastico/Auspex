import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Cache usage: the biggest folders in ~/.cache with a clean button each.
Item {
  id: page

  property var entries: []
  property int totalMb: 0
  property string root: ""
  property string status: ""
  property bool scanning: false

  readonly property int contentHeight: {
    var rows = page.entries.length === 0 ? 96 : page.entries.length * 44 + Math.max(0, page.entries.length - 1) * 6
    return Math.min(342, Math.max(64, 36 + rows + 16))
  }

  implicitHeight: page.contentHeight

  function apply(data) {
    page.entries = Array.isArray(data.entries) ? data.entries : []
    page.totalMb = Number(data.totalMb) || 0
    page.root = String(data.root || "")
  }

  function refresh() {
    if (scanProc.running || cleanProc.running) return
    page.scanning = true
    scanProc.command = [Config.platformDir + "/cleaner", "scan"]
    scanProc.running = true
  }

  function clean(name) {
    if (scanProc.running || cleanProc.running) return
    page.status = "clearing " + name + "…"
    cleanProc.command = [Config.platformDir + "/cleaner", "clean", name]
    cleanProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: scanProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.scanning = false
        try {
          page.apply(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  Process {
    id: cleanProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.apply(data)
          page.status = data.ok ? "cleared" : "could not clear that"
        } catch (e) {
          page.status = "could not clear that"
        }
      }
    }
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
        height: 30

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "cache · " + page.totalMb + " MB"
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
            label: page.scanning ? "scanning…" : "scan"
            enabled: !page.scanning
            onClicked: page.refresh()
          }
        }
      }

      RowLayout {
        visible: page.entries.length === 0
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
            text: "▨"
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
            text: page.scanning ? "scanning cache…" : "cache is empty"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "nothing worth clearing in ~/.cache"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.entries

        Rectangle {
          id: cacheRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: cacheButtons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideMiddle
            text: cacheRow.modelData.name
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          Row {
            id: cacheButtons
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: cacheRow.modelData.mb + " MB"
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            HubButton {
              label: "clean"
              onClicked: page.clean(cacheRow.modelData.name)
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
