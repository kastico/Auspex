import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Open windows (Hyprland): quit one, all, or all but the front one.
Item {
  id: page

  property var windows: []
  property bool available: true
  property string status: ""
  property bool groupApps: false

  readonly property var shown: {
    if (!page.groupApps) return page.windows
    var out = []
    var index = {}
    for (var i = 0; i < page.windows.length; i++) {
      var item = page.windows[i]
      var key = String(item.class || "window")
      if (index[key] === undefined) {
        index[key] = out.length
        out.push({ group: true, class: key, title: key, pid: item.pid, active: !!item.active,
                   count: 1, pids: [item.pid] })
      } else {
        var entry = out[index[key]]
        entry.count += 1
        if (item.active) entry.active = true
        if (entry.pids.indexOf(item.pid) < 0) entry.pids.push(item.pid)
      }
    }
    return out
  }

  readonly property var activeWindow: page.windows.filter(function(item) { return item.active })[0] || null
  readonly property int contentHeight: Math.min(342, Math.max(64, 70
    + (page.windows.length === 0 ? 96 : page.windows.length * 44 + Math.max(0, page.windows.length - 1) * 6) + 16))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function quit(pid, force) {
    if (actionProc.running) return
    var command = [Config.platformDir + "/windows", "quit", String(pid)]
    if (force === true) command.push("--force")
    actionProc.command = command
    actionProc.running = true
  }

  function quitClass(klass, force) {
    if (actionProc.running) return
    var command = [Config.platformDir + "/windows", "quit-class", String(klass)]
    if (force === true) command.push("--force")
    actionProc.command = command
    actionProc.running = true
  }

  function quitAll(exceptPid) {
    if (actionProc.running) return
    var command = [Config.platformDir + "/windows", "quit-all"]
    if (exceptPid > 0) command.push("--except", String(exceptPid))
    actionProc.command = command
    actionProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/windows", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.available = data.available !== false
          page.windows = Array.isArray(data.windows) ? data.windows : []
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
          if (data.closed !== undefined) {
            page.status = (data.class ? data.class + " · " : "") + "quit " + data.closed
              + (data.closed === 1 ? " app" : " apps")
          }
          else page.status = data.ok ? "quit" : (data.error || "could not quit")
        } catch (e) {
          page.status = "could not quit"
        }
        page.refresh()
      }
    }
  }

  Timer {
    interval: 6000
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
          text: "OPEN APPS · " + page.windows.length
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
            label: page.groupApps ? "grouped" : "group apps"
            selected: page.groupApps
            onClicked: page.groupApps = !page.groupApps
          }

          HubButton {
            label: "Others"
            enabled: page.windows.length > 1 && page.activeWindow !== null
            onClicked: page.quitAll(page.activeWindow ? page.activeWindow.pid : 0)
          }

          HubButton {
            label: "Quit All"
            enabled: page.windows.length > 0
            onClicked: page.quitAll(0)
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
            text: "■"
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
            text: page.available ? "no open windows" : "windows unavailable"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.available ? "open apps show up here" : "needs a compositor adapter"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.shown

        Rectangle {
          id: winRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: winRow.modelData.active
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: quitButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: winRow.modelData.group
                ? winRow.modelData.class + "  ×" + winRow.modelData.count
                : (winRow.modelData.title || "")
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: (winRow.modelData.group
                ? (winRow.modelData.active ? "front" : "background") + " · " + winRow.modelData.count + " windows"
                : (winRow.modelData.class || "window")
                  + (winRow.modelData.active ? " · front" : "") + " · pid " + winRow.modelData.pid)
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          Row {
            id: quitButton
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            HubButton {
              implicitHeight: 22
              label: "Force"
              onClicked: {
                if (winRow.modelData.group) page.quitClass(winRow.modelData.class, true)
                else page.quit(winRow.modelData.pid, true)
              }
            }

            HubButton {
              implicitHeight: 22
              label: "Quit"
              onClicked: {
                if (winRow.modelData.group) page.quitClass(winRow.modelData.class, false)
                else page.quit(winRow.modelData.pid, false)
              }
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
