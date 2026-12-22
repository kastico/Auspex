import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Island settings: panel layout (size, corners, tiles, layout style, side
// buttons, theme), compact badge behaviour, alert switches, home tile
// visibility/order and hosted widgets/extensions. Writes overrides through
// platform/island-config / island-widgets into ~/.config/auspex/tokens.json.
Item {
  id: page

  property var ui
  property var notifier
  property var widgets: []
  property var queue: []
  property var tileState: []

  readonly property var cfg: Config.tokens.island || ({})
  readonly property string badgeMode: Config.value(page.cfg, "badges", "finished")
  readonly property bool musicWings: Config.value(page.cfg, "musicWings", true)
  readonly property string musicStyle: Config.value(page.cfg, "musicStyle", "art")
  readonly property bool notifyFinish: Config.value(page.cfg, "notifyFinish", true)
  readonly property bool notifyAttention: Config.value(page.cfg, "notifyAttention", true)
  readonly property int panelWidth: Config.value(page.cfg, "width", 540)
  readonly property int panelHeight: Config.value(page.cfg, "maxHeight", 640)
  readonly property int cornerRadius: Config.value(page.cfg, "cornerRadius", 24)
  readonly property int tileColumns: Config.value(page.cfg, "tileColumns", 5)
  readonly property string tileLayout: String(Config.value(page.cfg, "tileLayout", "grid"))
  readonly property bool sideButtons: Config.value(page.cfg, "sideButtons", true)
  readonly property bool musicButton: Config.value(page.cfg, "musicButton", true)
  readonly property string themeName: String(Config.value(page.cfg, "theme", "blue"))
  readonly property int contentHeight: content.implicitHeight

  readonly property var themes: [
    { id: "blue", color: "#4c8dff" },
    { id: "orange", color: "#ff9f0a" },
    { id: "green", color: "#30d158" },
    { id: "purple", color: "#bf5af2" },
    { id: "pink", color: "#ff375f" },
    { id: "red", color: "#ff453a" }
  ]

  readonly property var tileCatalog: [
    { id: "agents", title: "AI agents", glyph: "✦" },
    { id: "music", title: "Now playing", glyph: "♪" },
    { id: "timer", title: "Timer", glyph: "◷" },
    { id: "notifications", title: "Notifications", glyph: "󰂚" },
    { id: "downloads", title: "Downloads", glyph: "↓" },
    { id: "companion", title: "Companion", glyph: "○" },
    { id: "calendar", title: "Calendar", glyph: "󰃭" },
    { id: "queue", title: "Up next", glyph: "󰐑" },
    { id: "accessories", title: "Accessories", glyph: "󰁹" },
    { id: "tools", title: "Tools", glyph: "▦" },
    { id: "settings", title: "Island Layout", glyph: "⚙" },
    { id: "capture", title: "Capture", glyph: "󰹑" },
    { id: "caffeine", title: "Caffeine", glyph: "☕" },
    { id: "nightlight", title: "Night light", glyph: "☾" },
    { id: "monitors", title: "Monitors", glyph: "󰍹" },
    { id: "watch", title: "Watch", glyph: "◉" },
    { id: "monitor", title: "Monitor", glyph: "󰍛" },
    { id: "mixer", title: "Mixer", glyph: "󰕾" },
    { id: "clipboard", title: "Clipboard", glyph: "▣" },
    { id: "shelf", title: "Shelf", glyph: "▧" },
    { id: "toggles", title: "Toggles", glyph: "◈" },
    { id: "processes", title: "Processes", glyph: "▩" },
    { id: "ports", title: "Ports", glyph: "↔" },
    { id: "cleaner", title: "Cleaner", glyph: "▨" },
    { id: "updates", title: "Updates", glyph: "▲" },
    { id: "wallpaper", title: "Wallpaper", glyph: "▯" },
    { id: "packages", title: "Packages", glyph: "◆" },
    { id: "command", title: "Command", glyph: "▸" },
    { id: "scratchpad", title: "Scratchpad", glyph: "▫" },
    { id: "apps", title: "Open apps", glyph: "■" },
    { id: "media", title: "Media", glyph: "▶" },
    { id: "quick", title: "Quick", glyph: "◑" },
    { id: "radial", title: "Radial", glyph: "◠" },
    { id: "cleaning", title: "Cleaning", glyph: "◌" },
    { id: "uninstaller", title: "Uninstaller", glyph: "□" },
    { id: "switcher", title: "Switcher", glyph: "▥" },
    { id: "layout", title: "Windows", glyph: "▤" },
    { id: "autoquit", title: "Auto quit", glyph: "◁" },
    { id: "input", title: "Input", glyph: "◈" }
  ]

  implicitHeight: page.contentHeight

  function sendArgs(args) {
    page.queue.push(args)
    if (!setProc.running) page.nextCommand()
  }

  function nextCommand() {
    if (page.queue.length === 0) return
    setProc.command = [Config.platformDir + "/island-config"].concat(page.queue.shift())
    setProc.running = true
  }

  function setValue(key, value) {
    page.sendArgs(["set", String(key), String(value)])
  }

  function setTheme(id) {
    page.sendArgs(["theme", String(id)])
  }

  function step(key, current, delta, minimum, maximum) {
    page.setValue(key, Math.max(minimum, Math.min(maximum, Number(current) + delta)))
  }

  function rebuildTiles() {
    var order = Array.isArray(page.cfg.tileOrder) ? page.cfg.tileOrder : []
    var hidden = Array.isArray(page.cfg.hiddenTiles) ? page.cfg.hiddenTiles : []
    var source = page.tileCatalog.slice()
    if (order.length > 0) {
      source.sort(function(a, b) {
        var ia = order.indexOf(a.id)
        var ib = order.indexOf(b.id)
        ia = ia < 0 ? 999 : ia
        ib = ib < 0 ? 999 : ib
        return ia - ib
      })
    }
    var out = []
    for (var i = 0; i < source.length; i++) out.push({ id: source[i].id, title: source[i].title, glyph: source[i].glyph, hidden: hidden.indexOf(source[i].id) >= 0 })
    page.tileState = out
  }

  function saveTiles() {
    var order = []
    var hidden = []
    for (var i = 0; i < page.tileState.length; i++) {
      order.push(page.tileState[i].id)
      if (page.tileState[i].hidden) hidden.push(page.tileState[i].id)
    }
    page.setValue("tileOrder", order.join(","))
    page.setValue("hiddenTiles", hidden.join(","))
  }

  function toggleTile(id) {
    var list = page.tileState.slice()
    for (var i = 0; i < list.length; i++) {
      if (list[i].id !== id) continue
      list[i] = { id: list[i].id, title: list[i].title, glyph: list[i].glyph, hidden: !list[i].hidden }
    }
    page.tileState = list
    page.saveTiles()
  }

  function moveTile(id, direction) {
    var list = page.tileState.slice()
    var idx = -1
    for (var i = 0; i < list.length; i++) if (list[i].id === id) idx = i
    if (idx < 0) return
    var swap = direction === "up" ? idx - 1 : idx + 1
    if (swap < 0 || swap >= list.length) return
    var item = list[idx]
    list[idx] = list[swap]
    list[swap] = item
    page.tileState = list
    page.saveTiles()
  }

  onVisibleChanged: if (page.visible) page.rebuildTiles()
  onCfgChanged: page.rebuildTiles()
  Component.onCompleted: page.rebuildTiles()

  property Process setProc: Process {
    id: setProc
    command: []
    onRunningChanged: if (!running && page.queue.length > 0) page.nextCommand()
  }

  Flickable {
    id: flick
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 4
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: content
      width: flick.width - 8
      spacing: 10

      // ----- Panel layout -----
      Column {
        width: parent.width
        spacing: 6

        Text {
          text: "PANEL LAYOUT"
          color: Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 9
          font.weight: Font.DemiBold
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Width · " + page.panelWidth + "px"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            HubButton { implicitHeight: 24; label: "−"; onClicked: page.step("width", page.panelWidth, -20, 360, 820) }
            HubButton { implicitHeight: 24; label: "+"; onClicked: page.step("width", page.panelWidth, 20, 360, 820) }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Max Height · " + page.panelHeight + "px"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            HubButton { implicitHeight: 24; label: "−"; onClicked: page.step("maxHeight", page.panelHeight, -40, 320, 960) }
            HubButton { implicitHeight: 24; label: "+"; onClicked: page.step("maxHeight", page.panelHeight, 40, 320, 960) }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Corner Radius · " + page.cornerRadius + "px"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            HubButton { implicitHeight: 24; label: "−"; onClicked: page.step("cornerRadius", page.cornerRadius, -4, 0, 40) }
            HubButton { implicitHeight: 24; label: "+"; onClicked: page.step("cornerRadius", page.cornerRadius, 4, 0, 40) }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Home Tiles per Row"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          HubButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 24
            label: page.tileColumns + " Columns"
            onClicked: {
              var values = [3, 4, 5, 6]
              var idx = values.indexOf(page.tileColumns)
              page.setValue("tileColumns", values[(idx + 1) % values.length])
            }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Home Layout"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            HubButton {
              implicitHeight: 24
              label: "Grid"
              selected: page.tileLayout === "grid"
              onClicked: page.setValue("tileLayout", "grid")
            }

            HubButton {
              implicitHeight: 24
              label: "List"
              selected: page.tileLayout === "list"
              onClicked: page.setValue("tileLayout", "list")
            }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Floating Side Buttons"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.sideButtons
            onToggled: page.setValue("sideButtons", !page.sideButtons)
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Music Note Button"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.musicButton
            onToggled: page.setValue("musicButton", !page.musicButton)
          }
        }

        Item {
          width: parent.width
          height: 30

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Accent Theme"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Repeater {
              model: page.themes

              Rectangle {
                required property var modelData
                width: 22
                height: 22
                radius: 11
                color: modelData.color
                border.width: page.themeName === modelData.id ? 2 : 0
                border.color: Config.color("foreground", "#f5f5f7")

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: page.setTheme(modelData.id)
                }
              }
            }
          }
        }
      }

      // ----- Compact island -----
      Column {
        width: parent.width
        spacing: 6

        Text {
          text: "COMPACT ISLAND"
          color: Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 9
          font.weight: Font.DemiBold
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Agent Badges"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
              model: [
                { id: "finished", label: "Finish" },
                { id: "running", label: "Running" },
                { id: "off", label: "Off" }
              ]

              HubButton {
                required property var modelData
                implicitHeight: 24
                label: modelData.label
                selected: page.badgeMode === modelData.id
                onClicked: page.setValue("badges", modelData.id)
              }
            }
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Music Artwork + Bars"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.musicWings
            onToggled: page.setValue("musicWings", !page.musicWings)
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Music Wing"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
              model: [
                { id: "art", label: "Art Cover" },
                { id: "title", label: "Song Name" }
              ]

              HubButton {
                required property var modelData
                implicitHeight: 24
                label: modelData.label
                selected: page.musicStyle === modelData.id
                onClicked: page.setValue("musicStyle", modelData.id)
              }
            }
          }
        }
      }

      // ----- Alert badges -----
      Column {
        width: parent.width
        spacing: 6

        Text {
          text: "ALERT BADGES"
          color: Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 9
          font.weight: Font.DemiBold
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "When an Agent Finishes"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.notifyFinish
            onToggled: page.setValue("notifyFinish", !page.notifyFinish)
          }
        }

        Item {
          width: parent.width
          height: 26

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "When an Agent Needs Input"
            color: Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          IslandToggle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: page.notifyAttention
            onToggled: page.setValue("notifyAttention", !page.notifyAttention)
          }
        }
      }

      // ----- Home tiles -----
      Column {
        width: parent.width
        spacing: 5

        Text {
          text: "HOME TILES · SHOW, HIDE AND REORDER"
          color: Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "Noto Sans")
          font.pixelSize: 9
          font.weight: Font.DemiBold
        }

        Repeater {
          model: page.tileState

          Rectangle {
            id: tileRow
            required property var modelData
            required property int index
            width: parent.width
            height: 28
            radius: 8
            color: Config.color("islandSurface", "#14ffffff")
            border.width: 1
            border.color: tileRow.modelData.hidden ? "transparent" : Config.color("border", "#3a3a3c")
            opacity: tileRow.modelData.hidden ? 0.55 : 1

            Row {
              anchors.left: parent.left
              anchors.leftMargin: 9
              anchors.right: tileButtons.left
              anchors.rightMargin: 6
              anchors.verticalCenter: parent.verticalCenter
              spacing: 8

              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tileRow.modelData.glyph
                color: Config.color("accent", "#4c8dff")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 12
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 24
                elide: Text.ElideRight
                text: tileRow.modelData.title
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
              }
            }

            Row {
              id: tileButtons
              anchors.right: parent.right
              anchors.rightMargin: 6
              anchors.verticalCenter: parent.verticalCenter
              spacing: 4

              HubButton {
                implicitHeight: 22
                label: "↑"
                enabled: tileRow.index > 0
                onClicked: page.moveTile(tileRow.modelData.id, "up")
              }

              HubButton {
                implicitHeight: 22
                label: "↓"
                enabled: tileRow.index < page.tileState.length - 1
                onClicked: page.moveTile(tileRow.modelData.id, "down")
              }

              HubButton {
                implicitHeight: 22
                label: tileRow.modelData.hidden ? "Show" : "Hide"
                selected: !tileRow.modelData.hidden
                onClicked: page.toggleTile(tileRow.modelData.id)
              }
            }
          }
        }
      }

      // ----- Island widgets -----
      WidgetsManager {
        width: parent.width
        widgets: page.widgets
        ui: page.ui
        notifier: page.notifier
      }
    }
  }

  Rectangle {
    visible: flick.contentHeight > flick.height
    width: 3
    height: Math.max(18, flick.height * flick.height / flick.contentHeight)
    radius: 1.5
    color: Config.color("islandScroll", "#33ffffff")
    x: flick.width - 3
    y: flick.contentHeight > flick.height
      ? flick.contentY / (flick.contentHeight - flick.height) * (flick.height - height)
      : 0
  }
}
