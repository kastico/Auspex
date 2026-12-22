import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "widgetMeta.js" as Meta

// Controls which bar widgets/extensions are shown inside the Island
// (island.widgets), independently from the right side of the bar. Every
// available widget is a tile; clicking toggles its place in the Island
// through platform/island-widgets.
Item {
  id: page

  property var ui
  property var notifier
  property var widgets: []
  property var available: []
  property var adapterWidgets: null
  property string togglingId: ""

  readonly property var activeWidgets: page.adapterWidgets !== null ? page.adapterWidgets : page.widgets
  readonly property int columns: page.width >= 430 ? 4 : (page.width >= 310 ? 3 : 2)
  readonly property int tileHeight: 78
  readonly property int gap: 8
  readonly property int hintHeight: 22
  readonly property int contentHeight: page.hintHeight + tiles.implicitHeight
  implicitHeight: contentHeight
  height: contentHeight

  function isShown(id) {
    var list = page.activeWidgets || []
    for (var i = 0; i < list.length; i++) {
      if (String(list[i]) === id) return true
    }
    return false
  }

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function toggle(id) {
    if (!id || toggleProc.running) return
    page.togglingId = id
    toggleProc.command = [Config.platformDir + "/island-widgets", "toggle", id]
    toggleProc.running = true
  }

  onWidgetsChanged: {
    page.adapterWidgets = null
    page.refresh()
  }

  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/island-widgets", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && Array.isArray(data.available)) page.available = data.available
          if (data && Array.isArray(data.widgets)) page.adapterWidgets = data.widgets
        } catch (e) {
          console.warn("Auspex: invalid island-widgets list: " + e)
        }
      }
    }
  }

  Process {
    id: toggleProc
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && Array.isArray(data.widgets)) page.adapterWidgets = data.widgets
        } catch (e) {}
      }
    }
    onExited: {
      page.togglingId = ""
      page.refresh()
    }
  }

  Column {
    anchors.left: parent.left
    anchors.right: parent.right
    spacing: 4

    Item {
      width: parent.width
      height: page.hintHeight

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "island widgets"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: (page.activeWidgets ? page.activeWidgets.length : 0) + " in the island · click to toggle"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }

    Grid {
      id: tiles
      width: parent.width
      columns: page.columns
      spacing: page.gap
      rowSpacing: page.gap

      Repeater {
        model: page.available

        Rectangle {
          id: tile
          required property var modelData
          readonly property bool shown: page.isShown(tile.modelData.id)
          readonly property bool busy: page.togglingId === tile.modelData.id
          readonly property color accentColor: Config.color("accent", "#f04a32")
          readonly property color successColor: Config.color("success", "#67b26f")
          width: (tiles.width - (tiles.columns - 1) * page.gap) / tiles.columns
          height: page.tileHeight
          radius: 16
          color: tile.shown
            ? Config.color("islandSurfaceHover", "#1affffff")
            : (tileMouse.containsMouse ? Config.color("islandSurface", "#1affffff") : Config.color("islandSurface", "#12ffffff"))
          border.width: 1
          border.color: tile.shown
            ? Qt.rgba(tile.accentColor.r, tile.accentColor.g, tile.accentColor.b, 0.55)
            : Config.color("islandHairline", "#1fffffff")
          opacity: tile.busy ? 0.45 : 1

          Behavior on color { ColorAnimation { duration: 140 } }
          Behavior on border.color { ColorAnimation { duration: 140 } }

          Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 11
            width: 34
            height: 34
            radius: 17
            color: tile.shown
              ? Qt.rgba(tile.accentColor.r, tile.accentColor.g, tile.accentColor.b, 0.16)
              : Config.color("islandTile", "#0dffffff")

            Text {
              anchors.centerIn: parent
              text: Meta.glyphFor(tile.modelData.id)
              color: tile.shown
                ? Config.color("foreground", "#ffffff")
                : Config.color("muted", "#9a9a9a")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 15
            }
          }

          Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 51
            width: parent.width - 10
            text: Meta.titleFor(tile.modelData.id, tile.modelData.title)
            color: tile.shown
              ? Config.color("foreground", "#ffffff")
              : Config.color("muted", "#9a9a9a")
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: tile.shown
          }

          Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.rightMargin: 8
            width: 14
            height: 14
            radius: 7
            color: "transparent"
            border.width: 1.5
            border.color: tile.shown
              ? Config.color("success", "#67b26f")
              : Config.color("islandHairlineStrong", "#33ffffff")

            Rectangle {
              visible: tile.shown
              anchors.centerIn: parent
              width: 8
              height: 8
              radius: 4
              color: Config.color("success", "#67b26f")
            }
          }

          MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: page.toggle(tile.modelData.id)
          }
        }
      }
    }
  }
}
