import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Quick toggles: one-click actions (lock the session, empty the trash, clear
// the clipboard).
Item {
  id: page

  property string status: ""
  property bool dnd: false
  property string appearance: "unknown"
  property var removable: []

  readonly property var rows: {
    var out = [
      { id: "dnd", title: "Do not disturb", hint: page.dnd ? "notifications stay quiet" : "silence notification popups",
        glyph: "◌", action: "toggle", active: page.dnd },
      { id: "appearance", title: "Appearance", hint: "switch light/dark preference · " + page.appearance,
        glyph: "◐", action: "run", active: page.appearance === "dark" },
      { id: "lock", title: "Lock screen", hint: "lock the session now", glyph: "▣" },
      { id: "trash", title: "Empty trash", hint: "remove everything in the trash", glyph: "▧" },
      { id: "clip", title: "Clear clipboard", hint: "replace the clipboard text with nothing", glyph: "▤" }
    ]
    for (var i = 0; i < page.removable.length; i++) {
      var drive = page.removable[i]
      out.push({ id: "eject:" + drive.device, title: "Eject " + drive.label,
                 hint: "unmount " + drive.mount, glyph: "⏏" })
    }
    return out
  }
  readonly property int contentHeight: Math.min(342, page.rows.length * 56 + Math.max(0, page.rows.length - 1) * 6 + 22)

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function apply(data) {
    page.dnd = !!data.dnd
    page.appearance = String(data.appearance || "unknown")
    page.removable = Array.isArray(data.removable) ? data.removable : []
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  property Process listProc: Process {
    command: [Config.platformDir + "/toggles", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { page.apply(JSON.parse(text)) } catch (e) {}
      }
    }
  }

  property Process toggleProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.apply(data)
          page.status = data.ok === false ? (data.error || "could not do that") : "done"
        } catch (e) {
          page.status = "could not do that"
        }
      }
    }
  }

  function run(id) {
    if (id === "clip") {
      Quickshell.clipboardText = ""
      page.status = "Clipboard cleared"
      return
    }
    if (actionProc.running) return
    if (id === "dnd") {
      page.status = "Updating…"
      actionProc.command = [Config.platformDir + "/toggles", "dnd"]
      actionProc.running = true
      return
    }
    if (id === "appearance") {
      page.status = "Switching appearance…"
      actionProc.command = [Config.platformDir + "/toggles", "appearance"]
      actionProc.running = true
      return
    }
    if (String(id).indexOf("eject:") === 0) {
      page.status = "Ejecting…"
      actionProc.command = [Config.platformDir + "/toggles", "eject", String(id).slice(6)]
      actionProc.running = true
      return
    }
    page.status = id === "lock" ? "Locking…" : "Emptying trash…"
    actionProc.command = [Config.platformDir + "/toggles", id === "lock" ? "lock" : "empty-trash"]
    actionProc.running = true
  }

  Process {
    id: actionProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.dnd !== undefined) page.apply(data)
          page.status = data.ok === false ? (data.error || "could not do that") : "done"
        } catch (e) {
          page.status = "could not do that"
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: 6

    Repeater {
      model: page.rows

      Rectangle {
        id: toggleRow
        required property var modelData
        width: parent.width
        height: 56
        radius: 12
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: toggleRow.modelData.active
          ? Config.color("islandHairlineStrong", "#4df04a32")
          : Config.color("islandHairline", "#26f04a32")

        Rectangle {
          id: toggleIcon
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          width: 34
          height: 34
          radius: 10
          color: Config.color("islandTile", "#0dffffff")

          Glyph {
            anchors.centerIn: parent
            text: toggleRow.modelData.glyph
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 14
          }
        }

        Column {
          anchors.left: toggleIcon.right
          anchors.leftMargin: 12
          anchors.right: toggleBtn.left
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: toggleRow.modelData.title
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: toggleRow.modelData.hint
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        HubButton {
          id: toggleBtn
          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          label: toggleRow.modelData.id === "dnd" ? (toggleRow.modelData.active ? "On" : "Off") : "Run"
          selected: toggleRow.modelData.active === true
          onClicked: page.run(toggleRow.modelData.id)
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
