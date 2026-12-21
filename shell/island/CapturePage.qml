import QtQuick
import QtQuick.Layouts
import ".."

// Screenshot actions, one row each. The Island runs the action and gets out of
// the way first so the Island never ends up in the capture.
Item {
  id: page

  signal run(string id)

  readonly property var actions: [
    { id: "capture.screen", title: "Screen", hint: "whole monitor", glyph: "󰹑" },
    { id: "capture.region", title: "Region", hint: "select an area", glyph: "󰒅" },
    { id: "capture.window", title: "Window", hint: "click a window", glyph: "󰖯" },
    { id: "capture.active", title: "Active window", hint: "the focused window", glyph: "󰖲" },
    { id: "capture.clipboard", title: "To clipboard", hint: "region, clipboard only", glyph: "󰅌" }
  ]
  readonly property int rowHeight: 38
  readonly property int rowGap: 6
  readonly property int contentHeight: page.actions.length * page.rowHeight
    + (page.actions.length - 1) * page.rowGap

  implicitHeight: page.contentHeight

  Column {
    width: parent.width
    spacing: page.rowGap

    Repeater {
      model: page.actions

      Rectangle {
        id: row
        required property var modelData
        readonly property bool hovered: rowMouse.containsMouse
        width: parent.width
        height: page.rowHeight
        radius: 12
        color: row.hovered
          ? Config.color("islandSurfaceHover", "#1affffff")
          : Config.color("islandSurface", "#12ffffff")
        border.width: 1
        border.color: row.hovered
          ? Config.color("islandHairlineStrong", "#40ffffff")
          : Config.color("islandHairline", "#1fffffff")
        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 10

          Text {
            text: row.modelData.glyph
            color: row.hovered
              ? Config.color("accent", "#f04a32")
              : Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 15
          }

          Text {
            text: row.modelData.title
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: row.modelData.hint
            color: Config.color("muted", "#9a9a9a")
            elide: Text.ElideRight
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          Text {
            text: "›"
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 13
          }
        }

        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: page.run(row.modelData.id)
        }
      }
    }
  }
}
