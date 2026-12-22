import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Windows controls: maximize the active window (windowMaximizer) and snap,
// move, save and restore window layouts (windowLayout).
Item {
  id: page

  property var active: null
  property string status: ""
  property bool busy: false

  readonly property bool showMaximize: Features.isInstalled("windowMaximizer")
  readonly property bool showLayout: Features.isInstalled("windowLayout")
  readonly property int contentHeight: page.showLayout ? 332 : 118

  implicitHeight: page.contentHeight

  function refresh() {
    if (!activeProc.running) activeProc.running = true
  }

  function run(args) {
    if (actionProc.running) return
    actionProc.command = [Config.platformDir + "/windows"].concat(args)
    actionProc.running = true
  }

  function cycleMode() {
    if (modeProc.running) return
    modeProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: activeProc
    command: [Config.platformDir + "/windows", "active"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.active = data.available ? data.window : null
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
          if (data.ok) page.status = data.preset ? "snapped " + data.preset
            : data.maximized !== undefined ? (data.maximized ? "maximized" : "restored")
            : data.saved !== undefined ? "saved " + data.saved + " window(s)"
            : data.restored !== undefined ? "restored " + data.restored + " window(s)"
            : data.preset !== undefined ? (data.saved !== undefined ? "saved preset " + data.preset
              : "restored preset " + data.preset)
            : data.workspace !== undefined ? "moved to workspace " + data.workspace
            : "done"
          else page.status = data.error || "could not do that"
        } catch (e) {
          page.status = "could not do that"
        }
        page.refresh()
      }
    }
  }

  Process {
    id: modeProc
    command: [Config.platformDir + "/workspace-mode", "cycle"]
    stdout: StdioCollector {
      onStreamFinished: page.status = "workspace layout: " + String(text).trim()
    }
  }

  Timer {
    interval: 2500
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
      spacing: 8

      Text {
        text: "windows"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
        font.bold: true
      }

      Rectangle {
        width: parent.width
        height: 48
        radius: 12
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          x: 12
          y: 8
          width: parent.width - 24
          spacing: 2

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: page.active ? (page.active.title || page.active.class) : "no active window"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: page.active
              ? page.active.class + " · workspace " + page.active.workspace
                + (page.active.floating ? " · floating" : "")
                + (page.active.fullscreen ? " · maximized" : "")
              : "open a window to control it"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
          }
        }
      }

      Row {
        visible: page.showMaximize
        spacing: 6

        HubButton {
          label: page.active && page.active.fullscreen ? "restore size" : "maximize"
          enabled: page.active !== null
          onClicked: page.run(["maximize"])
        }
      }

      Column {
        visible: page.showLayout
        width: parent.width
        spacing: 6

        Row {
          spacing: 6

          HubButton { label: "left"; enabled: page.active !== null; onClicked: page.run(["layout", "snap", "left"]) }
          HubButton { label: "right"; enabled: page.active !== null; onClicked: page.run(["layout", "snap", "right"]) }
          HubButton { label: "top"; enabled: page.active !== null; onClicked: page.run(["layout", "snap", "top"]) }
          HubButton { label: "bottom"; enabled: page.active !== null; onClicked: page.run(["layout", "snap", "bottom"]) }
          HubButton { label: "center"; enabled: page.active !== null; onClicked: page.run(["layout", "snap", "center"]) }
          HubButton { label: "cycle layout"; onClicked: page.cycleMode() }
        }

        Row {
          spacing: 6

          HubButton { label: "move left"; enabled: page.active !== null; onClicked: page.run(["layout", "move", "l"]) }
          HubButton { label: "move right"; enabled: page.active !== null; onClicked: page.run(["layout", "move", "r"]) }
          HubButton { label: "move up"; enabled: page.active !== null; onClicked: page.run(["layout", "move", "u"]) }
          HubButton { label: "move down"; enabled: page.active !== null; onClicked: page.run(["layout", "move", "d"]) }
        }

        Row {
          spacing: 6

          HubButton { label: "ws prev"; enabled: page.active !== null; onClicked: page.run(["layout", "ws", "prev"]) }
          HubButton { label: "ws next"; enabled: page.active !== null; onClicked: page.run(["layout", "ws", "next"]) }
          HubButton { label: "monitor"; enabled: page.active !== null; onClicked: page.run(["layout", "monitor", "next"]) }
        }

        Row {
          spacing: 6

          HubButton { label: "restore window"; enabled: page.active !== null; onClicked: page.run(["layout", "restore", "active"]) }
          HubButton { label: "save layout"; onClicked: page.run(["layout", "save-all"]) }
          HubButton { label: "restore layout"; onClicked: page.run(["layout", "restore-all"]) }
          HubButton { label: "save preset"; onClicked: page.run(["layout", "preset", "save", "layout"]) }
          HubButton { label: "load preset"; onClicked: page.run(["layout", "preset", "restore", "layout"]) }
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
