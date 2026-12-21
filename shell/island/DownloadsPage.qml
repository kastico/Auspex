import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Files arriving in the Downloads folder, newest first.
Item {
  id: page

  property var files: []
  property string dir: ""
  property bool failed: false

  readonly property int shown: Math.min(page.files.length, 4)
  readonly property int contentHeight: page.files.length === 0 ? 108 : 30 + page.shown * 54

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function fmtSize(bytes) {
    var n = Number(bytes) || 0
    if (n < 1024) return n + " B"
    if (n < 1024 * 1024) return (n / 1024).toFixed(1) + " KB"
    if (n < 1024 * 1024 * 1024) return (n / 1048576).toFixed(1) + " MB"
    return (n / 1073741824).toFixed(1) + " GB"
  }

  function fmtAge(seconds) {
    var s = Math.max(0, Number(seconds) || 0)
    if (s < 60) return "just now"
    if (s < 3600) return Math.floor(s / 60) + "m ago"
    if (s < 86400) return Math.floor(s / 3600) + "h ago"
    return Math.floor(s / 86400) + "d ago"
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/downloads"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.dir = String(data.dir || "")
          page.files = Array.isArray(data.files) ? data.files : []
          page.failed = false
        } catch (e) {
          page.files = []
          page.failed = true
        }
      }
    }
  }

  Timer {
    interval: 5000
    repeat: true
    running: page.visible
    onTriggered: page.refresh()
  }

  // Empty state
  RowLayout {
    visible: page.files.length === 0
    anchors.fill: parent
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Text {
        anchors.centerIn: parent
        text: "↓"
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
        text: "nothing in Downloads"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: page.failed ? "cannot read the Downloads folder" : "new files show up here"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // List
  Column {
    visible: page.files.length > 0
    width: parent.width
    spacing: 6

    Text {
      width: parent.width
      elide: Text.ElideMiddle
      text: "Downloads · " + page.dir
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
      font.bold: true
    }

    Flickable {
      width: parent.width
      height: page.shown * 54
      clip: true
      contentWidth: width
      contentHeight: fileColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: fileColumn
        width: parent.width
        spacing: 6

        Repeater {
          model: page.files

          Rectangle {
            id: fileRow
            required property var modelData
            width: fileColumn.width - 8
            height: 48
            radius: 12
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: Config.color("islandHairline", "#26f04a32")

            Rectangle {
              id: fileIcon
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: 28
              height: 28
              radius: 8
              color: Config.color("islandTile", "#0dffffff")

              Text {
                anchors.centerIn: parent
                text: "↓"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
              }
            }

            Column {
              anchors.left: fileIcon.right
              anchors.leftMargin: 10
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideMiddle
                text: fileRow.modelData && fileRow.modelData.name ? String(fileRow.modelData.name) : ""
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: page.fmtSize(fileRow.modelData.size) + " · " + page.fmtAge(fileRow.modelData.age)
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }
          }
        }
      }
    }
  }
}
