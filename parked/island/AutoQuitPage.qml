import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Quit on close: pick open apps whose process should quit when its last
// window closes.
Item {
  id: page

  property var windows: []
  property var classes: []
  property string status: ""

  readonly property int contentHeight: Math.min(342, Math.max(64, 42
    + (page.windows.length === 0 ? 96
      : page.windows.length * 44 + Math.max(0, page.windows.length - 1) * 6)))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function toggle(name) {
    if (toggleProc.running) return
    toggleProc.command = [Config.platformDir + "/autoquit", "toggle", String(name)]
    toggleProc.running = true
  }

  function apply(data) {
    page.windows = Array.isArray(data.windows) ? data.windows : []
    page.classes = Array.isArray(data.classes) ? data.classes : []
  }

  function selected(name) {
    return page.classes.indexOf(String(name)) >= 0
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/autoquit", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { page.apply(JSON.parse(text)) } catch (e) {}
      }
    }
  }

  Process {
    id: toggleProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try { page.apply(JSON.parse(text)) } catch (e) {}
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
          text: "auto quit · " + page.classes.length + " selected"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter

          HubButton {
            label: "refresh"
            onClicked: page.refresh()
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
            text: "◁"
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
            text: "no open apps"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "selected apps quit when their last window closes"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.windows

        Rectangle {
          id: appRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: page.selected(appRow.modelData.class)
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: toggleButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: appRow.modelData.class
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: appRow.modelData.count + (appRow.modelData.count === 1 ? " window" : " windows")
                + " · " + appRow.modelData.title
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          HubButton {
            id: toggleButton
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            label: page.selected(appRow.modelData.class) ? "selected" : "select"
            selected: page.selected(appRow.modelData.class)
            onClicked: page.toggle(appRow.modelData.class)
          }
        }
      }
    }
  }
}
