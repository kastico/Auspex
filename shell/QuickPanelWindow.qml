import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pages.js" as Pages

// Quick launcher: a floating palette of the installed Island pages and tools.
PanelWindow {
  id: window

  property var ui
  property var favourites: []
  property bool editMode: false

  readonly property var available: {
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

  readonly property var entries: {
    var list = window.available
    if (window.favourites.length === 0) return list
    var ordered = []
    for (var i = 0; i < window.favourites.length; i++) {
      for (var j = 0; j < list.length; j++) {
        if (list[j].id === window.favourites[i]) {
          ordered.push(list[j])
          break
        }
      }
    }
    for (var k = 0; k < list.length; k++) {
      if (window.favourites.indexOf(list[k].id) < 0) ordered.push(list[k])
    }
    return ordered
  }

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(600, (window.targetScreen ? window.targetScreen.width : 1920) - 80)
  readonly property int boxH: Math.min(500, (window.targetScreen ? window.targetScreen.height : 1080) - 110)
  screen: window.targetScreen
  anchors.top: true
  anchors.left: true
  margins.top: Math.max(24, Math.round(((window.targetScreen ? window.targetScreen.height : 1080) - window.boxH) * 0.2))
  margins.left: Math.max(20, Math.round(((window.targetScreen ? window.targetScreen.width : 1920) - window.boxW) / 2))
  implicitWidth: window.boxW
  implicitHeight: window.boxH
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.quickOpen : false

  Shortcut {
    sequence: "Escape"
    onActivated: window.ui.quickOpen = false
  }

  onVisibleChanged: {
    if (window.visible) {
      window.editMode = false
      window.refreshFavourites()
    } else if (window.ui) {
      window.ui.quickOpen = false
    }
  }

  function refreshFavourites() {
    if (!quickProc.running) quickProc.running = true
  }

  function quickAction(args) {
    if (actionProc.running) return
    actionProc.command = [Config.platformDir + "/quick"].concat(args)
    actionProc.running = true
  }

  function toggleFavourite(id) {
    var next = window.favourites.slice()
    var idx = next.indexOf(id)
    if (idx >= 0) next.splice(idx, 1)
    else next.push(id)
    window.favourites = next
    window.quickAction(["toggle", String(id)])
  }

  function moveFavourite(id, direction) {
    window.quickAction(["move", String(id), String(direction)])
  }

  property Process quickProc: Process {
    command: [Config.platformDir + "/quick", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.favourites = Array.isArray(data.favourites) ? data.favourites : []
        } catch (e) {}
      }
    }
  }

  property Process actionProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (Array.isArray(data.favourites)) window.favourites = data.favourites
        } catch (e) {}
      }
    }
  }

  function run(id) {
    window.ui.quickOpen = false
    Config.ipc("auspex", "page", String(id))
  }

  Rectangle {
    anchors.fill: parent
    radius: 16
    color: Config.color("background", "#1c1c1e")
    border.width: 1
    border.color: Config.color("border", "#3a3a3c")
    clip: true

    Item {
      x: 16
      y: 8
      width: parent.width - 32
      height: 24

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: window.editMode
          ? "quick · click to favourite, ★ mark, ↑↓ reorder"
          : "quick · " + window.entries.length + " tools · right-click to favourite"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      HubButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 22
        label: window.editMode ? "done" : "edit favourites"
        selected: window.editMode
        onClicked: window.editMode = !window.editMode
      }
    }

    Flickable {
      x: 12
      y: 40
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

            Glyph {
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

            Glyph {
              anchors.top: parent.top
              anchors.topMargin: 7
              anchors.right: parent.right
              anchors.rightMargin: 9
              text: window.favourites.indexOf(tile.modelData.id) >= 0 ? "★" : ""
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
            }

            Row {
              visible: window.editMode && window.favourites.indexOf(tile.modelData.id) >= 0
              anchors.left: parent.left
              anchors.leftMargin: 6
              anchors.top: parent.top
              anchors.topMargin: 5
              spacing: 6

              Glyph {
                text: "↑"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: window.moveFavourite(tile.modelData.id, "up")
                }
              }

              Glyph {
                text: "↓"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: window.moveFavourite(tile.modelData.id, "down")
                }
              }
            }

            MouseArea {
              id: tileMouse
              anchors.fill: parent
              hoverEnabled: true
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              cursorShape: Qt.PointingHandCursor
              onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton || window.editMode) window.toggleFavourite(tile.modelData.id)
                else window.run(tile.modelData.id)
              }
            }
          }
        }
      }
    }
  }
}
