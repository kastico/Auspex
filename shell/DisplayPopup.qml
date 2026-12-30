import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "."

PopupCard {
  id: root

  property bool brightnessAvailable: false
  property real brightness: 0
  property var monitors: []
  property string selectedName: ""
  property bool hasHyprmoncfg: false

  readonly property var selectedMonitor: {
    var list = root.monitors
    if (!list || list.length === 0) return null
    for (var i = 0; i < list.length; i++)
      if (list[i].name === root.selectedName) return list[i]
    for (var j = 0; j < list.length; j++)
      if (list[j].focused) return list[j]
    return list[0]
  }

  readonly property var referenceMonitor: {
    var list = root.monitors
    var selected = root.selectedMonitor
    if (!list || !selected) return null
    for (var i = 0; i < list.length; i++)
      if (list[i] !== selected) return list[i]
    return null
  }

  function logicalWidth(m) {
    var transform = m && m.transform ? m.transform : 0
    var w = m ? m.width / (m.scale || 1) : 0
    var h = m ? m.height / (m.scale || 1) : 0
    return transform % 2 === 1 ? h : w
  }

  function logicalHeight(m) {
    var transform = m && m.transform ? m.transform : 0
    var w = m ? m.width / (m.scale || 1) : 0
    var h = m ? m.height / (m.scale || 1) : 0
    return transform % 2 === 1 ? w : h
  }

  function applyPosition(m, x, y) {
    if (!m) return
    var mode = m.width + "x" + m.height + "@" + (Math.round(m.refreshRate * 100) / 100)
    Quickshell.execDetached([
      "hyprctl", "keyword", "monitor",
      m.name + "," + mode + "," + Math.round(x) + "x" + Math.round(y) + "," + m.scale
    ])
    refreshTimer.restart()
  }

  function moveSelected(direction) {
    var m = root.selectedMonitor
    var ref = root.referenceMonitor
    if (!m || !ref) return
    var x = m.x
    var y = m.y
    if (direction === "left") {
      x = ref.x - root.logicalWidth(m)
      y = ref.y
    } else if (direction === "right") {
      x = ref.x + root.logicalWidth(ref)
      y = ref.y
    } else if (direction === "up") {
      x = ref.x
      y = ref.y - root.logicalHeight(m)
    } else if (direction === "down") {
      x = ref.x
      y = ref.y + root.logicalHeight(ref)
    }
    root.applyPosition(m, x, y)
  }

  function fmtRate(rate) {
    var n = Number(rate) || 0
    return (Math.round(n * 100) / 100) + " Hz"
  }

  width: 340
  height: layout.implicitHeight + root.contentPadding * 2

  Component.onCompleted: {
    brightProc.running = true
    monProc.running = true
    checkProc.running = true
  }

  Timer {
    id: refreshTimer
    interval: 450
    onTriggered: if (!monProc.running) monProc.running = true
  }

  Process {
    id: brightProc
    command: [Config.platformDir + "/brightness"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          root.brightnessAvailable = data.available === true
          root.brightness = (data.percent || 0) / 100
        } catch (e) {}
      }
    }
  }

  Process {
    id: monProc
    command: ["hyprctl", "monitors", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var list = JSON.parse(text)
          var out = []
          var focusedName = ""
          for (var i = 0; i < list.length; i++) {
            var m = list[i]
            if (m.disabled) continue
            if (m.focused) focusedName = String(m.name || "")
            out.push({
              name: String(m.name || ""),
              description: String(m.description || ""),
              width: Number(m.width) || 0,
              height: Number(m.height) || 0,
              refreshRate: Number(m.refreshRate) || 0,
              scale: Number(m.scale) || 1,
              x: Number(m.x) || 0,
              y: Number(m.y) || 0,
              transform: Number(m.transform) || 0,
              focused: m.focused === true
            })
          }
          root.monitors = out
          if (root.selectedName === "" || !out.some(function(m) { return m.name === root.selectedName }))
            root.selectedName = focusedName
        } catch (e) {}
      }
    }
  }

  Process {
    id: checkProc
    command: ["sh", "-c", "command -v hyprmoncfg >/dev/null 2>&1 && echo yes || echo no"]
    stdout: StdioCollector {
      onStreamFinished: root.hasHyprmoncfg = text.trim() === "yes"
    }
  }

  ColumnLayout {
    id: layout
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.contentPadding
    anchors.leftMargin: root.contentPadding
    anchors.rightMargin: root.contentPadding
    spacing: 10

    RowLayout {
      Layout.fillWidth: true

      Text {
        text: "Display"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "display", "DejaVu Serif")
        font.pixelSize: Config.value(Config.font, "titleSize", 16)
      }
      Item { Layout.fillWidth: true }
      Text {
        visible: root.hasHyprmoncfg
        text: "hyprmoncfg"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)

        MouseArea {
          anchors.fill: parent
          anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: Quickshell.execDetached(Config.terminal.concat(["hyprmoncfg"]))
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      visible: root.brightnessAvailable
      spacing: 8

      Glyph {
        text: "󰃞"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 12)
      }
      MiniSlider {
        Layout.fillWidth: true
        value: root.brightness
        onMoved: function(v) {
          root.brightness = v
          Quickshell.execDetached([Config.platformDir + "/brightness", "set", String(Math.round(v * 100))])
        }
      }
      Text {
        Layout.preferredWidth: 36
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.brightness * 100) + "%"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 12)
      }
    }

    Text {
      visible: !root.brightnessAvailable
      text: "Brightness unavailable on this display"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 11)
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Config.color("border", "#333333")
    }

    Repeater {
      model: root.monitors

      Rectangle {
        id: monitorRow
        required property var modelData
        readonly property bool selected: root.selectedMonitor && root.selectedMonitor.name === monitorRow.modelData.name

        Layout.fillWidth: true
        implicitHeight: 46
        radius: Config.value(Config.bar, "chipRadius", 3)
        color: monitorRow.selected
          ? Config.color("selectedFill", "#14ffffff")
          : (monitorHover.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")

        ColumnLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          anchors.leftMargin: root.rowPadding
          anchors.rightMargin: root.rowPadding
          spacing: 2

          RowLayout {
            Layout.fillWidth: true
            Text {
              text: monitorRow.modelData.name
              color: monitorRow.modelData.focused
                ? Config.color("accent", "#f04a32")
                : Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 12)
              font.bold: monitorRow.selected
            }
            Item { Layout.fillWidth: true }
            Text {
              text: monitorRow.modelData.width + "×" + monitorRow.modelData.height
              color: Config.color("muted", "#9a9a9a")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 11)
            }
          }

          Text {
            text: root.fmtRate(monitorRow.modelData.refreshRate)
              + "  ·  " + Math.round(monitorRow.modelData.scale * 100) + "% scale"
              + "  ·  " + monitorRow.modelData.x + "," + monitorRow.modelData.y
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 11)
          }
        }

        MouseArea {
          id: monitorHover
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.selectedName = monitorRow.modelData.name
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      visible: root.monitors.length > 1 && root.referenceMonitor !== null
      spacing: 8

      Text {
        text: "Position"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }

      Item { Layout.fillWidth: true }

      Row {
        spacing: 4

        Repeater {
          model: [
            { dir: "left", glyph: "←" },
            { dir: "up", glyph: "↑" },
            { dir: "down", glyph: "↓" },
            { dir: "right", glyph: "→" }
          ]

          Rectangle {
            id: moveButton
            required property var modelData

            width: 30
            height: 24
            radius: Config.value(Config.bar, "chipRadius", 3)
            color: moveHover.containsMouse
              ? Config.color("selectedFill", "#14ffffff")
              : Config.color("surface", "#242424")

            Glyph {
              anchors.centerIn: parent
              text: moveButton.modelData.glyph
              color: Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 12)
            }

            MouseArea {
              id: moveHover
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.moveSelected(moveButton.modelData.dir)
            }
          }
        }
      }
    }
  }
}
