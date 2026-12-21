import QtQuick
import Quickshell
import "pages.js" as Pages

// Quick launcher: a floating palette of the installed Island pages and tools.
FloatingWindow {
  id: window

  property var ui

  readonly property var entries: {
    var tick = Features.revision
    var out = []
    for (var i = 0; i < Pages.list.length; i++) {
      var page = Pages.list[i]
      if (page.id === "home" || page.id === "settings") continue
      if (page.id === "layout" && !Config.hyprland) continue
      for (var j = 0; j < page.features.length; j++) {
        if (Features.isInstalled(page.features[j])) {
          out.push(page)
          break
        }
      }
    }
    return out
  }

  visible: window.ui ? window.ui.quickOpen : false
  title: "Auspex Quick"
  implicitWidth: 560
  implicitHeight: 420
  minimumSize: Qt.size(420, 320)
  color: Config.color("background", "#0e1114")

  onVisibleChanged: if (!window.visible && window.ui) window.ui.quickOpen = false

  function run(id) {
    window.ui.quickOpen = false
    Config.ipc("auspex", "page", String(id))
  }

  Rectangle {
    anchors.fill: parent
    color: Config.color("background", "#0e1114")

    Text {
      x: 16
      y: 12
      text: "quick · " + window.entries.length + " tools"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
      font.bold: true
    }

    Flickable {
      x: 12
      y: 38
      width: parent.width - 24
      height: parent.height - 50
      clip: true
      contentWidth: width
      contentHeight: grid.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Grid {
        id: grid
        width: parent.width
        columns: 4
        spacing: 8

        Repeater {
          model: window.entries

          Rectangle {
            id: tile
            required property var modelData
            readonly property real cell: Math.floor((grid.width - grid.spacing * (grid.columns - 1)) / grid.columns)
            width: tile.cell
            height: 64
            radius: 12
            color: tileMouse.containsMouse
              ? Config.color("islandSurfaceHover", "#1fe6dfd1")
              : Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: tileMouse.containsMouse
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : Config.color("islandHairline", "#26f04a32")
            Behavior on color { ColorAnimation { duration: 110 } }

            Text {
              anchors.top: parent.top
              anchors.topMargin: 10
              anchors.horizontalCenter: parent.horizontalCenter
              text: tile.modelData.glyph || "◆"
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 15
            }

            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 9
              width: parent.width - 10
              horizontalAlignment: Text.AlignHCenter
              elide: Text.ElideRight
              text: tile.modelData.title || ""
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            MouseArea {
              id: tileMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: window.run(tile.modelData.id)
            }
          }
        }
      }
    }
  }
}
