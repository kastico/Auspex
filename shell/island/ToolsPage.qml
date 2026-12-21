import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."
import "widgetMeta.js" as Meta

// Island widgets as live tiles. Each tile renders the real bar widget and
// opens its content inside the Island as a page instead of a popup.
Item {
  id: page

  property var widgets: []
  property var ui
  property var notifier
  property bool active: false
  signal openWidget(string id)

  readonly property int columns: page.width >= 420 ? 2 : 1
  readonly property int tileHeight: 58
  readonly property int gap: 8
  readonly property int contentHeight: page.widgets.length === 0
    ? 108
    : Math.ceil(page.widgets.length / page.columns) * page.tileHeight
      + (Math.ceil(page.widgets.length / page.columns) - 1) * page.gap
  implicitHeight: contentHeight

  RowLayout {
    visible: page.widgets.length === 0
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: 108
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Text {
        anchors.centerIn: parent
        text: "▦"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 17
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        text: "no widgets in the island"
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        text: "pick widgets to show here in Settings → island widgets"
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  Grid {
    id: grid
    visible: page.widgets.length > 0
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    columns: page.columns
    spacing: page.gap
    rowSpacing: page.gap

    Repeater {
      // Only build the live widget hosts while the page is actually shown:
      // each host runs its own polling processes.
      model: page.active ? page.widgets : []

      Rectangle {
        id: tile
        required property string modelData
        readonly property bool hovered: tileMouse.containsMouse
        width: (grid.width - (grid.columns - 1) * page.gap) / grid.columns
        height: page.tileHeight
        radius: 14
        color: tile.hovered
          ? Config.color("islandSurfaceHover", "#1affffff")
          : Config.color("islandSurface", "#12ffffff")
        border.width: 1
        border.color: tile.hovered
          ? Config.color("islandHairlineStrong", "#40ffffff")
          : Config.color("islandHairline", "#1fffffff")

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }

        Text {
          anchors.left: parent.left
          anchors.top: parent.top
          anchors.leftMargin: 12
          anchors.topMargin: 8
          text: Meta.titleFor(tile.modelData)
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }

        WidgetHost {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: 7
          modelData: tile.modelData
          ui: page.ui
          notifier: page.notifier
        }

        Text {
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.rightMargin: 10
          anchors.topMargin: 8
          text: "›"
          color: tile.hovered ? Config.color("foreground", "#ffffff") : Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
        }

        MouseArea {
          id: tileMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: page.openWidget(tile.modelData)
        }
      }
    }
  }
}
