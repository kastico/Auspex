import QtQuick
import Quickshell
import Quickshell.Io

// Window switcher: searchable list of open windows; Enter or click focuses.
FloatingWindow {
  id: window

  property var ui
  property string query: ""
  property var windows: []
  property int selected: 0

  readonly property var filtered: {
    var q = window.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < window.windows.length; i++) {
      var item = window.windows[i]
      if (q === "" || String(item.title).toLowerCase().indexOf(q) >= 0
          || String(item.class).toLowerCase().indexOf(q) >= 0) out.push(item)
    }
    return out
  }

  visible: window.ui ? window.ui.switcherOpen : false
  title: "Auspex Switcher"
  implicitWidth: 580
  implicitHeight: 430
  minimumSize: Qt.size(420, 300)
  color: Config.color("background", "#0e1114")

  onVisibleChanged: {
    if (window.visible) {
      window.query = ""
      window.selected = 0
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
        } catch (e) {}
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    color: Config.color("background", "#0e1114")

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

      Text {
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

    Flickable {
      x: 8
      y: 58
      width: parent.width - 16
      height: parent.height - 66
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
            width: listColumn.width
            height: 46
            radius: 9
            color: winRow.current
              ? Config.color("selectedFill", "#26f04a32")
              : (rowMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
            border.width: 1
            border.color: winRow.modelData.active
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : "transparent"

            Column {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: winRow.modelData.title || ""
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
