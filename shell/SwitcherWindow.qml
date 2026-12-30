import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Window switcher: searchable list of open windows with live previews,
// monitor filter and app grouping; Enter or click focuses.
PanelWindow {
  id: window

  property var ui
  property string query: ""
  property var windows: []
  property var monitors: []
  property int monitorFilter: -1
  property bool groupApps: false
  property bool previews: true
  property int selected: 0

  readonly property var filtered: {
    var q = window.query.trim().toLowerCase()
    var items = []
    for (var i = 0; i < window.windows.length; i++) {
      var item = window.windows[i]
      if (window.monitorFilter >= 0 && Number(item.monitor) !== window.monitorFilter) continue
      if (q === "" || String(item.title).toLowerCase().indexOf(q) >= 0
          || String(item.class).toLowerCase().indexOf(q) >= 0) items.push(item)
    }
    if (!window.groupApps) return items
    var groups = []
    var index = {}
    for (var j = 0; j < items.length; j++) {
      var key = String(items[j].class || "window")
      if (index[key] === undefined) {
        index[key] = groups.length
        groups.push({
          address: items[j].address, pid: items[j].pid, class: items[j].class,
          title: items[j].title, active: items[j].active, workspace: items[j].workspace,
          floating: items[j].floating, monitor: items[j].monitor, fullscreen: items[j].fullscreen,
          count: 1, members: [items[j].address]
        })
      } else {
        var group = groups[index[key]]
        group.count += 1
        group.members.push(items[j].address)
        if (items[j].active) {
          group.address = items[j].address
          group.title = items[j].title
          group.active = true
        }
      }
    }
    return groups
  }

  function topFor(item) {
    var list = ToplevelManager.toplevels && ToplevelManager.toplevels.values
      ? ToplevelManager.toplevels.values : []
    if (!list || !list.length) return null
    var klass = String(item.class || "").toLowerCase()
    var title = String(item.title || "")
    var fallback = null
    for (var i = 0; i < list.length; i++) {
      var top = list[i]
      if (!top) continue
      var appId = String(top.appId || "").toLowerCase()
      if (appId === klass) {
        if (String(top.title || "") === title) return top
        if (fallback === null) fallback = top
      }
    }
    return fallback
  }

  function cycleMonitor() {
    if (!window.monitors.length) return
    var ids = [-1]
    for (var i = 0; i < window.monitors.length; i++) ids.push(Number(window.monitors[i].id))
    var idx = ids.indexOf(window.monitorFilter)
    window.monitorFilter = ids[(idx + 1) % ids.length]
    window.selected = 0
  }

  function monitorLabel() {
    if (window.monitorFilter < 0) return "all displays"
    for (var i = 0; i < window.monitors.length; i++) {
      if (Number(window.monitors[i].id) === window.monitorFilter) return String(window.monitors[i].name || "display")
    }
    return "display " + window.monitorFilter
  }

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(760, (window.targetScreen ? window.targetScreen.width : 1920) - 90)
  readonly property int boxH: Math.min(560, (window.targetScreen ? window.targetScreen.height : 1080) - 110)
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
  visible: window.ui ? window.ui.switcherOpen : false

  onVisibleChanged: {
    if (window.visible) {
      window.query = ""
      window.selected = 0
      window.monitorFilter = -1
      searchField.text = ""
      window.refresh()
      searchField.forceActiveFocus()
    } else if (window.ui) {
      window.ui.switcherOpen = false
    }
  }

  function refresh() {
    if (!proc.running) proc.running = true
  }

  function closeWindow() {
    if (window.ui) window.ui.switcherOpen = false
  }

  function choose(index) {
    if (index < 0 || index >= window.filtered.length) return
    var item = window.filtered[index]
    window.closeWindow()
    Quickshell.execDetached([Config.platformDir + "/windows", "focus", String(item.address)])
  }

  Process {
    id: proc
    command: [Config.platformDir + "/windows", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.windows = Array.isArray(data.windows) ? data.windows : []
          window.monitors = Array.isArray(data.monitors) ? data.monitors : []
        } catch (e) {}
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: 16
    color: Config.color("background", "#1c1c1e")
    border.width: 1
    border.color: Config.color("border", "#3a3a3c")
    clip: true

    Rectangle {
      id: searchBox
      x: 14
      y: 14
      width: parent.width - 28
      height: 36
      radius: 10
      color: Config.color("surface", "#171d21")
      border.width: 1
      border.color: Config.color("border", "#2a3035")

      Glyph {
        id: searchGlyph
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      TextInput {
        id: searchField
        anchors.left: searchGlyph.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        color: Config.color("foreground", "#e6dfd1")
        selectionColor: Config.color("accent", "#f04a32")
        selectedTextColor: Config.color("ink", "#0e1114")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
        clip: true
        onTextEdited: {
          window.query = searchField.text
          window.selected = 0
        }
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Down) {
            window.selected = Math.min(Math.max(0, window.filtered.length - 1), window.selected + 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            window.selected = Math.max(0, window.selected - 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            window.choose(window.selected)
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            window.closeWindow()
            event.accepted = true
          }
        }

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          visible: searchField.text === ""
          text: "search windows"
          color: Config.color("muted", "#8b918f")
          opacity: 0.7
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }
      }
    }

    Row {
      x: 14
      y: 56
      spacing: 6

      HubButton {
        implicitHeight: 22
        label: window.monitorLabel()
        onClicked: window.cycleMonitor()
      }

      HubButton {
        implicitHeight: 22
        label: window.groupApps ? "grouped" : "group apps"
        selected: window.groupApps
        onClicked: {
          window.groupApps = !window.groupApps
          window.selected = 0
        }
      }

      HubButton {
        implicitHeight: 22
        label: window.previews ? "previews" : "previews off"
        selected: window.previews
        onClicked: window.previews = !window.previews
      }
    }

    Flickable {
      x: 8
      y: 86
      width: parent.width - 16
      height: parent.height - 94
      clip: true
      contentWidth: width
      contentHeight: listColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: listColumn
        width: parent.width
        spacing: 3

        Repeater {
          model: window.filtered

          Rectangle {
            id: winRow
            required property var modelData
            required property int index
            readonly property bool current: winRow.index === window.selected
            readonly property var toplevel: window.previews ? window.topFor(winRow.modelData) : null
            width: listColumn.width
            height: 56
            radius: 9
            color: winRow.current
              ? Config.color("selectedFill", "#26f04a32")
              : (rowMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
            border.width: 1
            border.color: winRow.modelData.active
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : "transparent"

            Rectangle {
              id: preview
              anchors.left: parent.left
              anchors.leftMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              width: 68
              height: 40
              radius: 6
              color: Config.color("surface", "#171d21")
              border.width: 1
              border.color: Config.color("border", "#2a3035")
              clip: true

              Text {
                anchors.centerIn: parent
                visible: winRow.toplevel === null || winRow.toplevel === undefined
                text: String(winRow.modelData.class || "?").slice(0, 1).toUpperCase()
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 14
                font.bold: true
              }

              ScreencopyView {
                anchors.fill: parent
                visible: winRow.toplevel !== null && winRow.toplevel !== undefined
                captureSource: winRow.toplevel
                live: false
                paintCursor: false
              }
            }

            Column {
              anchors.left: preview.right
              anchors.leftMargin: 10
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: (winRow.modelData.title || "")
                  + (winRow.modelData.count > 1 ? "  ×" + winRow.modelData.count : "")
                color: winRow.current
                  ? Config.color("accent", "#f04a32")
                  : Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
                font.bold: winRow.current
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: winRow.modelData.class + " · workspace " + winRow.modelData.workspace
                  + (winRow.modelData.active ? " · active" : "")
                  + (winRow.modelData.floating ? " · floating" : "")
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
              }
            }

            MouseArea {
              id: rowMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: window.selected = winRow.index
              onClicked: window.choose(winRow.index)
            }
          }
        }
      }
    }

    Text {
      visible: window.filtered.length === 0
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 26
      text: "no open windows"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 10
    }
  }
}
