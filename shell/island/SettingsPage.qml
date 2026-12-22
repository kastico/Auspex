import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Dynamic Island settings, Vorssaint-style: Layout, Content, Activity and
// Behavior tabs with a live preview, compact/spacious/custom size tiles,
// section visibility, feature indicators and opening behavior. Writes through
// platform/island-config into ~/.config/auspex/tokens.json.
Item {
  id: page

  property var ui
  property var notifier
  property var widgets: []
  property var queue: []
  property var tileState: []
  property string tab: "layout"
  property string selectedTile: "mixer"
  property bool customOpen: false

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
  readonly property bool translucent: Config.value(page.cfg, "translucent", true)
  readonly property bool showOutline: Config.value(page.cfg, "showOutline", true)
  readonly property string openMode: String(Config.value(page.cfg, "openMode", "hover"))
  readonly property string themeName: String(Config.value(page.cfg, "theme", "blue"))

  readonly property bool compactMatch: page.panelWidth === 480 && page.panelHeight === 560
    && page.cornerRadius === 22 && page.tileColumns === 4
  readonly property bool spaciousMatch: page.panelWidth === 540 && page.panelHeight === 640
    && page.cornerRadius === 24 && page.tileColumns === 5
  readonly property string sizeMode: page.customOpen ? "custom"
    : (page.compactMatch ? "compact" : (page.spaciousMatch ? "spacious" : "custom"))
  readonly property bool showCustom: page.sizeMode === "custom"

  readonly property var themes: [
    { id: "blue", color: "#4c8dff" },
    { id: "orange", color: "#ff9f0a" },
    { id: "green", color: "#30d158" },
    { id: "purple", color: "#bf5af2" },
    { id: "pink", color: "#ff375f" },
    { id: "red", color: "#ff453a" }
  ]
  readonly property var palette: ["#4c8dff", "#bf5af2", "#30d158", "#ff9f0a", "#ff375f", "#64d2ff", "#ff453a", "#5e5ce6"]

  readonly property var tileCatalog: [
    { id: "agents", title: "AI Agents", glyph: "✦" },
    { id: "music", title: "Now Playing", glyph: "♪" },
    { id: "timer", title: "Timer", glyph: "◷" },
    { id: "notifications", title: "Notifications", glyph: "󰂚" },
    { id: "downloads", title: "Downloads", glyph: "↓" },
    { id: "companion", title: "Companion", glyph: "○" },
    { id: "calendar", title: "Calendar", glyph: "󰃭" },
    { id: "queue", title: "Up Next", glyph: "󰐑" },
    { id: "accessories", title: "Accessories", glyph: "󰁹" },
    { id: "tools", title: "Tools", glyph: "▦" },
    { id: "settings", title: "Island Layout", glyph: "⚙" },
    { id: "capture", title: "Capture", glyph: "󰹑" },
    { id: "caffeine", title: "Keep Awake", glyph: "☕" },
    { id: "nightlight", title: "Night Light", glyph: "☾" },
    { id: "monitors", title: "Displays", glyph: "󰍹" },
    { id: "watch", title: "Watch", glyph: "◉" },
    { id: "monitor", title: "System Monitor", glyph: "󰍛" },
    { id: "mixer", title: "Volume Mixer", glyph: "󰕾" },
    { id: "clipboard", title: "Clipboard", glyph: "▣" },
    { id: "shelf", title: "Shelf", glyph: "▧" },
    { id: "toggles", title: "Quick Toggles", glyph: "◈" },
    { id: "processes", title: "Processes", glyph: "▩" },
    { id: "ports", title: "Ports", glyph: "↔" },
    { id: "cleaner", title: "Cleaner", glyph: "▨" },
    { id: "updates", title: "Updates", glyph: "▲" },
    { id: "wallpaper", title: "Wallpaper", glyph: "▯" },
    { id: "packages", title: "Packages", glyph: "◆" },
    { id: "command", title: "Command Bar", glyph: "▸" },
    { id: "scratchpad", title: "Scratchpad", glyph: "▫" },
    { id: "apps", title: "Open Apps", glyph: "■" },
    { id: "media", title: "Media Tools", glyph: "▶" },
    { id: "quick", title: "Quick Launcher", glyph: "◑" },
    { id: "radial", title: "Radial Menu", glyph: "◠" },
    { id: "cleaning", title: "Cleaning Mode", glyph: "◌" },
    { id: "uninstaller", title: "Uninstaller", glyph: "□" },
    { id: "switcher", title: "Window Switcher", glyph: "▥" },
    { id: "layout", title: "Window Layout", glyph: "▤" },
    { id: "autoquit", title: "Auto Quit", glyph: "◁" },
    { id: "input", title: "Input", glyph: "▦" }
  ]

  readonly property var indicators: [
    { id: "mixer", feature: "mixer", title: "Volume", glyph: "󰕾" },
    { id: "monitorCPU", feature: "monitorCPU", title: "System", glyph: "󰍛" },
    { id: "keepAwake", feature: "keepAwake", title: "Keep Awake", glyph: "☕" },
    { id: "notchTimer", feature: "notchTimer", title: "Timer", glyph: "◷" },
    { id: "notchCalendar", feature: "notchCalendar", title: "Calendar", glyph: "󰃭" },
    { id: "notchNotifications", feature: "notchNotifications", title: "Alerts", glyph: "󰂚" },
    { id: "clipboardHistory", feature: "clipboardHistory", title: "Clipboard", glyph: "▣" },
    { id: "screenshot", feature: "screenshot", title: "Captures", glyph: "󰹑" },
    { id: "notchAgents", feature: "notchAgents", title: "AI Agents", glyph: "✦" },
    { id: "notchDownloads", feature: "notchDownloads", title: "Downloads", glyph: "↓" },
    { id: "notchLyrics", feature: "notchLyrics", title: "Lyrics", glyph: "♫" },
    { id: "notchWatch", feature: "notchWatch", title: "Watch", glyph: "◉" }
  ]

  readonly property int featureTick: Features.revision
  readonly property var selectedEntry: {
    var list = page.tileState
    for (var i = 0; i < list.length; i++) if (list[i].id === page.selectedTile) return list[i]
    return list.length > 0 ? list[0] : { id: "music", title: "Now Playing", glyph: "♪", hidden: false, color: "#fa2e4a" }
  }
  readonly property var visibleTiles: {
    var out = []
    for (var i = 0; i < page.tileState.length; i++) if (!page.tileState[i].hidden) out.push(page.tileState[i])
    return out
  }

  readonly property int contentHeight: content.implicitHeight + 6
  implicitHeight: page.contentHeight

  function tileColor(id) {
    var idx = 0
    for (var i = 0; i < page.tileCatalog.length; i++) if (page.tileCatalog[i].id === id) idx = i
    return page.palette[idx % page.palette.length]
  }

  function tileDesc(id) {
    var map = {
      agents: "Follow AI sessions and running tasks.",
      music: "Your music and playback controls appear here.",
      timer: "Timers, stopwatch and focus sessions.",
      notifications: "New system notifications in the island.",
      downloads: "Files arriving in your download folder.",
      companion: "A little friend who reacts to what happens.",
      calendar: "Browse the month and upcoming appointments.",
      queue: "See the actual upcoming songs from your player.",
      accessories: "Connected accessories and low battery alerts.",
      tools: "Hosted tools and widgets.",
      settings: "Panel layout, tiles and compact island behavior.",
      capture: "Screenshot, recording and color tools.",
      caffeine: "Keep the island and session awake.",
      nightlight: "Warm the display at night.",
      monitors: "Brightness and display controls.",
      watch: "Turn part of a window into a live activity.",
      monitor: "Processor, graphics, memory and network.",
      mixer: "Playback, volume, brightness and your shortcuts.",
      clipboard: "Clipboard history and quick restore.",
      shelf: "Park files, links and text.",
      toggles: "One-click actions like dark mode and Trash.",
      processes: "Search and stop running processes.",
      ports: "Listening ports and their owners.",
      cleaner: "Clear caches and junk files.",
      updates: "Available package updates.",
      wallpaper: "Pick a still wallpaper.",
      packages: "Search and install packages.",
      command: "Find and run everything Auspex does.",
      scratchpad: "Floating pads for short-lived notes.",
      apps: "Open windows and quit apps.",
      media: "Compress, trim and convert media.",
      quick: "Your favourite tools in a floating panel.",
      radial: "A wheel of favourite actions around the pointer.",
      cleaning: "Lock input and screen for cleaning.",
      uninstaller: "Remove apps and their leftovers.",
      switcher: "Switch apps and windows with previews.",
      layout: "Arrange windows with presets and snapping.",
      autoquit: "Quit apps when their last window closes.",
      input: "Scroll, snippets and input tweaks."
    }
    return map[String(id || "")] || "A home tile in the Dynamic Island panel."
  }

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

  function applyPreset(name) {
    page.customOpen = false
    page.sendArgs(["preset", String(name)])
  }

  function setTheme(id) {
    page.sendArgs(["theme", String(id)])
  }

  function step(key, current, delta, minimum, maximum) {
    page.setValue(key, Math.max(minimum, Math.min(maximum, Number(current) + delta)))
  }

  function cycleColumns() {
    var values = [3, 4, 5, 6]
    var idx = values.indexOf(page.tileColumns)
    page.setValue("tileColumns", values[(idx + 1) % values.length])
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
    for (var i = 0; i < source.length; i++) {
      out.push({
        id: source[i].id,
        title: source[i].title,
        glyph: source[i].glyph,
        hidden: hidden.indexOf(source[i].id) >= 0,
        color: page.tileColor(source[i].id)
      })
    }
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
      list[i] = {
        id: list[i].id, title: list[i].title, glyph: list[i].glyph,
        hidden: !list[i].hidden, color: list[i].color
      }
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

  // ----- Small inline components -----
  component Segmented: Rectangle {
    id: segmented
    property var options: []
    property string current: ""
    signal picked(string id)
    width: parent ? parent.width : 0
    height: 26
    radius: 8
    color: Config.color("surface", "#2c2c2e")

    Row {
      anchors.fill: parent
      anchors.margins: 2
      spacing: 2

      Repeater {
        model: segmented.options
        Rectangle {
          required property var modelData
          readonly property bool active: segmented.current === String(modelData.id)
          width: (segmented.width - 4 - 2 * Math.max(0, segmented.options.length - 1)) / Math.max(1, segmented.options.length)
          height: parent.height
          radius: 6
          color: active
            ? Config.color("buttonHover", "#48484a")
            : (segMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
          Behavior on color { ColorAnimation { duration: 120 } }

          Text {
            anchors.centerIn: parent
            text: modelData.label
            color: active
              ? Config.color("foreground", "#f5f5f7")
              : Config.color("muted", "#98989d")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 10
            font.weight: active ? Font.DemiBold : Font.Normal
          }

          MouseArea {
            id: segMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: segmented.picked(String(modelData.id))
          }
        }
      }
    }
  }

  component SwitchRow: Item {
    id: row
    property string title: ""
    property string desc: ""
    property bool checked: false
    signal toggled()
    width: parent ? parent.width : 0
    height: row.desc !== "" ? 46 : 30

    Column {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.right: rowToggle.left
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Text {
        width: parent.width
        elide: Text.ElideRight
        text: row.title
        color: Config.color("foreground", "#f5f5f7")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 10
        font.weight: Font.DemiBold
      }

      Text {
        visible: row.desc !== ""
        width: parent.width
        elide: Text.ElideRight
        text: row.desc
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 9
      }
    }

    IslandToggle {
      id: rowToggle
      anchors.right: parent.right
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      checked: row.checked
      onToggled: row.toggled()
    }
  }

  component ChoiceTile: Rectangle {
    id: choice
    property string glyph: ""
    property string label: ""
    property string desc: ""
    property bool selected: false
    signal clicked()
    height: 76
    radius: 12
    color: selected
      ? Config.color("selectedFill", "#264c8dff")
      : (choiceMouse.containsMouse ? Config.color("islandSurfaceHover", "#1fffffff") : Config.color("islandSurface", "#14ffffff"))
    border.width: 1
    border.color: selected
      ? Config.color("accent", "#4c8dff")
      : Config.color("islandHairline", "#1fffffff")
    Behavior on color { ColorAnimation { duration: 120 } }

    Column {
      anchors.centerIn: parent
      width: parent.width - 12
      spacing: 5

      Text {
        visible: choice.glyph !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        text: choice.glyph
        color: choice.selected ? Config.color("accent", "#4c8dff") : Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 18
      }

      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: choice.label
        color: choice.selected ? Config.color("accent", "#4c8dff") : Config.color("foreground", "#f5f5f7")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 10
        font.weight: Font.DemiBold
      }

      Text {
        visible: choice.desc !== ""
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: choice.desc
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 8
      }
    }

    MouseArea {
      id: choiceMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: choice.clicked()
    }
  }

  component MiniCircle: Rectangle {
    id: circle
    property string glyph: ""
    property bool plus: false
    signal clicked()
    width: 26
    height: 26
    radius: 13
    color: circle.plus
      ? "transparent"
      : Config.color("islandBackground", "#0d0d0f")
    border.width: 1
    border.color: circle.plus
      ? Config.color("accent", "#4c8dff")
      : Config.color("border", "#3a3a3c")

    Text {
      anchors.centerIn: parent
      text: circle.plus ? "+" : circle.glyph
      color: circle.plus ? Config.color("accent", "#4c8dff") : Config.color("muted", "#98989d")
      font.family: Config.value(Config.font, "family", "Noto Sans")
      font.pixelSize: circle.plus ? 14 : 12
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: circle.clicked()
    }
  }

  Rectangle {
    visible: flick.contentHeight > flick.height
    width: 3
    height: Math.max(18, flick.height * flick.height / flick.contentHeight)
    radius: 1.5
    color: Config.color("islandScroll", "#26ffffff")
    x: flick.width - 3
    y: flick.contentHeight > flick.height
      ? flick.contentY / (flick.contentHeight - flick.height) * (flick.height - height)
      : 0
    z: 3
  }

  Flickable {
    id: flick
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + 6
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: content
      x: 0
      width: flick.width - 8
      spacing: 10

      // ----- Tabs: Layout / Content / Activity / Behavior -----
      Segmented {
        width: parent.width
        options: [
          { id: "layout", label: "Layout" },
          { id: "content", label: "Content" },
          { id: "activity", label: "Activity" },
          { id: "behavior", label: "Behavior" }
        ]
        current: page.tab
        onPicked: page.tab = id
      }

      // =====================================================================
      // Layout
      // =====================================================================
      Column {
        visible: page.tab === "layout"
        width: parent.width
        spacing: 10

        // Preview card
        Rectangle {
          width: parent.width
          height: previewCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: previewCol
            x: 0
            y: 8
            width: parent.width
            spacing: 6

            Item {
              id: preview
              width: parent.width
              height: 194
              readonly property real mockW: Math.max(176, Math.min(preview.width - 132, Math.round(page.panelWidth * 0.58)))
              readonly property real mockH: 124
              readonly property real panelX: Math.round((preview.width - preview.mockW) / 2)
              readonly property real panelY: 18

              Rectangle {
                x: preview.panelX
                y: preview.panelY
                width: preview.mockW
                height: preview.mockH
                radius: Math.min(16, Math.max(8, page.cornerRadius * 0.55))
                color: Config.color("islandBackground", "#0d0d0f")
                opacity: page.translucent ? 0.94 : 1
                border.width: 1
                border.color: page.showOutline ? Config.color("accent", "#4c8dff") : "transparent"

                Item {
                  x: 10
                  y: 8
                  width: parent.width - 20
                  height: 14

                  Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Controls"
                    color: Config.color("foreground", "#f5f5f7")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 8
                    font.weight: Font.Bold
                  }

                  Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "⋯"
                    color: Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 8
                  }
                }

                // Left card: nothing playing
                Rectangle {
                  x: 10
                  y: 26
                  width: Math.round((parent.width - 26) * 0.52)
                  height: 42
                  radius: 8
                  color: Config.color("surface", "#2c2c2e")

                  Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "♪"
                    color: Config.color("accent", "#4c8dff")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 11
                  }

                  Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: "Nothing playing"
                      color: Config.color("foreground", "#f5f5f7")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 7
                      font.weight: Font.DemiBold
                    }

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: "Your music and playback controls appear here."
                      color: Config.color("muted", "#98989d")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 5
                    }
                  }
                }

                // Right card: volume + brightness
                Rectangle {
                  x: 10 + Math.round((parent.width - 26) * 0.52) + 6
                  y: 26
                  width: parent.width - x - 10
                  height: 42
                  radius: 8
                  color: Config.color("surface", "#2c2c2e")

                  Column {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 6

                    Item {
                      width: parent.width
                      height: 8

                      Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰕾"
                        color: Config.color("foreground", "#f5f5f7")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 7
                      }

                      Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.right: parent.right
                        height: 3
                        radius: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Config.color("border", "#3a3a3c")

                        Rectangle {
                          width: parent.width * 0.45
                          height: parent.height
                          radius: 1.5
                          color: Config.color("accent", "#4c8dff")
                        }
                      }
                    }

                    Item {
                      width: parent.width
                      height: 8

                      Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "☀"
                        color: Config.color("foreground", "#f5f5f7")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 7
                      }

                      Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.right: parent.right
                        height: 3
                        radius: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Config.color("border", "#3a3a3c")

                        Rectangle {
                          width: parent.width * 0.65
                          height: parent.height
                          radius: 1.5
                          color: Config.color("accent", "#4c8dff")
                        }
                      }
                    }
                  }
                }

                // Bottom tiles
                Row {
                  x: 10
                  y: 76
                  width: parent.width - 20
                  spacing: Math.max(4, Math.round((parent.width - 20 - Math.min(4, page.visibleTiles.length) * 34) / 3))

                  Repeater {
                    model: page.visibleTiles.slice(0, 4)

                    Column {
                      required property var modelData
                      width: 42
                      spacing: 3

                      Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 22
                        height: 22
                        radius: 7
                        color: Config.color("surface", "#2c2c2e")

                        Text {
                          anchors.centerIn: parent
                          text: modelData.glyph
                          color: Config.color("accent", "#4c8dff")
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 9
                        }
                      }

                      Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: modelData.title
                        color: Config.color("muted", "#98989d")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 5
                      }
                    }
                  }
                }
              }

              // Left side buttons
              Column {
                visible: page.sideButtons
                x: preview.panelX - 34
                y: preview.panelY + 12
                spacing: 8

                MiniCircle { glyph: "‹" }
                MiniCircle { glyph: "⏻" }
              }

              Column {
                visible: !page.sideButtons
                x: preview.panelX - 34
                y: preview.panelY + 12
                spacing: 8

                MiniCircle { glyph: "+"; plus: true; onClicked: page.setValue("sideButtons", "true") }
              }

              // Right side buttons
              Column {
                visible: page.sideButtons
                x: preview.panelX + preview.mockW + 8
                y: preview.panelY + 12
                spacing: 8

                MiniCircle { glyph: "⚙" }
                MiniCircle { glyph: "󰕾" }
              }

              Column {
                visible: !page.sideButtons
                x: preview.panelX + preview.mockW + 8
                y: preview.panelY + 12
                spacing: 8

                MiniCircle { glyph: "+"; plus: true; onClicked: page.setValue("sideButtons", "true") }
              }

              // Bottom music button
              MiniCircle {
                visible: page.musicButton
                x: Math.round((preview.width - width) / 2)
                y: preview.panelY + preview.mockH + 8
                glyph: "♪"
              }

              MiniCircle {
                visible: !page.musicButton
                plus: true
                x: Math.round((preview.width - width) / 2)
                y: preview.panelY + preview.mockH + 8
                onClicked: page.setValue("musicButton", "true")
              }
            }

            Text {
              x: 12
              text: "◉  Preview"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 8
            }

            Text {
              x: 12
              width: parent.width - 24
              wrapMode: Text.WordWrap
              text: "Click + to add a button. Uncheck a button below to hide it from the island."
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 9
            }
          }
        }

        // Size card
        Rectangle {
          width: parent.width
          height: sizeCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: sizeCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "Size"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Row {
              width: parent.width
              spacing: 8

              ChoiceTile {
                width: (parent.width - 16) / 3
                glyph: "▣"
                label: "Compact"
                selected: page.sizeMode === "compact"
                onClicked: page.applyPreset("compact")
              }

              ChoiceTile {
                width: (parent.width - 16) / 3
                glyph: "▤"
                label: "Spacious"
                selected: page.sizeMode === "spacious"
                onClicked: page.applyPreset("spacious")
              }

              ChoiceTile {
                width: (parent.width - 16) / 3
                glyph: "⚙"
                label: "Custom"
                selected: page.sizeMode === "custom"
                onClicked: page.customOpen = true
              }
            }

            Column {
              visible: page.showCustom
              width: parent.width
              spacing: 2

              Repeater {
                model: [
                  { key: "width", label: "Width", min: 360, max: 820, step: 20 },
                  { key: "maxHeight", label: "Height", min: 320, max: 960, step: 40 },
                  { key: "cornerRadius", label: "Corner radius", min: 0, max: 40, step: 4 }
                ]

                Item {
                  required property var modelData
                  width: parent.width
                  height: 30
                  readonly property int current: Number(page.cfg[modelData.key] !== undefined
                    ? page.cfg[modelData.key]
                    : (modelData.key === "width" ? page.panelWidth
                      : modelData.key === "maxHeight" ? page.panelHeight : page.cornerRadius))

                  Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.label + " · " + parent.current + "px"
                    color: Config.color("foreground", "#f5f5f7")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 10
                  }

                  Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    HubButton {
                      implicitHeight: 22
                      label: "−"
                      onClicked: page.step(modelData.key, parent.parent.current, -modelData.step, modelData.min, modelData.max)
                    }
                    HubButton {
                      implicitHeight: 22
                      label: "+"
                      onClicked: page.step(modelData.key, parent.parent.current, modelData.step, modelData.min, modelData.max)
                    }
                  }
                }
              }
            }
          }
        }

        // Panel options card
        Rectangle {
          width: parent.width
          height: panelCol.implicitHeight + 8
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: panelCol
            x: 0
            y: 4
            width: parent.width
            spacing: 0

            SwitchRow {
              title: "Translucent background"
              desc: "When open, the panel lets what is behind it show through."
              checked: page.translucent
              onToggled: page.setValue("translucent", page.translucent ? "off" : "on")
            }

            SwitchRow {
              title: "Show outline"
              desc: "A subtle border around the floating island card."
              checked: page.showOutline
              onToggled: page.setValue("showOutline", page.showOutline ? "off" : "on")
            }

            SwitchRow {
              title: "Floating side buttons"
              desc: "Circular buttons beside the open panel."
              checked: page.sideButtons
              onToggled: page.setValue("sideButtons", page.sideButtons ? "off" : "on")
            }

            SwitchRow {
              title: "Music note button"
              desc: "The music circle under the open panel."
              checked: page.musicButton
              onToggled: page.setValue("musicButton", page.musicButton ? "off" : "on")
            }

            Item {
              width: parent.width
              height: 38

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Home layout"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  implicitHeight: 22
                  label: "Grid"
                  selected: page.tileLayout === "grid"
                  onClicked: page.setValue("tileLayout", "grid")
                }
                HubButton {
                  implicitHeight: 22
                  label: "List"
                  selected: page.tileLayout === "list"
                  onClicked: page.setValue("tileLayout", "list")
                }
                HubButton {
                  implicitHeight: 22
                  label: page.tileColumns + " Columns"
                  onClicked: page.cycleColumns()
                }
              }
            }

            Item {
              width: parent.width
              height: 36

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Accent theme"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Row {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Repeater {
                  model: page.themes
                  Rectangle {
                    required property var modelData
                    width: 20
                    height: 20
                    radius: 10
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
        }
      }

      // =====================================================================
      // Content
      // =====================================================================
      Column {
        visible: page.tab === "content"
        width: parent.width
        spacing: 10

        Row {
          width: parent.width
          spacing: 10

          // Sections list
          Rectangle {
            width: Math.max(168, Math.round(parent.width * 0.35))
            height: 378
            radius: 14
            color: Config.color("surface", "#2c2c2e")
            border.width: 1
            border.color: Config.color("islandHairline", "#1fffffff")
            clip: true

            Column {
              x: 10
              y: 10
              width: parent.width - 20
              spacing: 4

              Text {
                text: "Sections"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Uncheck a tile to hide it. Select a tile to see it and reorder with ↑ ↓."
                color: Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 8
              }

              Item { width: 1; height: 2 }

              Flickable {
                id: sectionFlick
                width: parent.width + 6
                height: 310
                contentWidth: width
                contentHeight: sectionList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.VerticalFlick
                interactive: contentHeight > height

                Column {
                  id: sectionList
                  width: sectionFlick.width - 6
                  spacing: 2

                  Repeater {
                    model: page.tileState

                    Rectangle {
                      id: sectionRow
                      required property var modelData
                      required property int index
                      readonly property bool selected: page.selectedTile === sectionRow.modelData.id
                      width: sectionList.width
                      height: 28
                      radius: 7
                      color: sectionRow.selected
                        ? Config.color("selectedFill", "#264c8dff")
                        : (sectionMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
                      Behavior on color { ColorAnimation { duration: 100 } }

                      // Checkbox
                      Rectangle {
                        id: check
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: 13
                        height: 13
                        radius: 4
                        color: sectionRow.modelData.hidden
                          ? "transparent"
                          : Config.color("accent", "#4c8dff")
                        border.width: 1
                        border.color: sectionRow.modelData.hidden
                          ? Config.color("border", "#3a3a3c")
                          : Config.color("accent", "#4c8dff")

                        Text {
                          visible: !sectionRow.modelData.hidden
                          anchors.centerIn: parent
                          text: "✓"
                          color: "#ffffff"
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 8
                          font.weight: Font.Bold
                        }

                        MouseArea {
                          anchors.fill: parent
                          anchors.margins: -4
                          cursorShape: Qt.PointingHandCursor
                          onClicked: page.toggleTile(sectionRow.modelData.id)
                        }
                      }

                      Rectangle {
                        id: sectionIcon
                        x: 26
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        radius: 5
                        color: sectionRow.modelData.color
                        opacity: sectionRow.modelData.hidden ? 0.4 : 1

                        Text {
                          anchors.centerIn: parent
                          text: sectionRow.modelData.glyph
                          color: "#ffffff"
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 9
                        }
                      }

                      Text {
                        id: sectionTitle
                        anchors.left: sectionIcon.right
                        anchors.leftMargin: 7
                        anchors.right: sectionArrows.left
                        anchors.rightMargin: 3
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: sectionRow.modelData.title
                        color: sectionRow.modelData.hidden
                          ? Config.color("muted", "#98989d")
                          : Config.color("foreground", "#f5f5f7")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 9
                        font.weight: Font.DemiBold
                      }

                      Row {
                        id: sectionArrows
                        anchors.right: parent.right
                        anchors.rightMargin: 3
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        visible: sectionRow.selected

                        Text {
                          text: "↑"
                          color: Config.color("accent", "#4c8dff")
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 10
                          opacity: sectionRow.index > 0 ? 1 : 0.25

                          MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            onClicked: page.moveTile(sectionRow.modelData.id, "up")
                          }
                        }

                        Text {
                          text: "↓"
                          color: Config.color("accent", "#4c8dff")
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 10
                          opacity: sectionRow.index < page.tileState.length - 1 ? 1 : 0.25

                          MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            onClicked: page.moveTile(sectionRow.modelData.id, "down")
                          }
                        }
                      }

                      MouseArea {
                        id: sectionMouse
                        anchors.fill: parent
                        anchors.rightMargin: 30
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.selectedTile = sectionRow.modelData.id
                      }
                    }
                  }
                }
              }
            }
          }

          // Right detail column
          Column {
            width: parent.width - Math.max(168, Math.round(parent.width * 0.35)) - 10
            spacing: 10

            Rectangle {
              width: parent.width
              height: detailCol.implicitHeight + 16
              radius: 14
              color: Config.color("surface", "#2c2c2e")
              border.width: 1
              border.color: Config.color("islandHairline", "#1fffffff")

              Column {
                id: detailCol
                x: 12
                y: 10
                width: parent.width - 24
                spacing: 8

                Row {
                  width: parent.width
                  spacing: 8

                  Rectangle {
                    width: 30
                    height: 30
                    radius: 8
                    color: page.selectedEntry.color || Config.color("accent", "#4c8dff")

                    Text {
                      anchors.centerIn: parent
                      text: page.selectedEntry.glyph || "◆"
                      color: "#ffffff"
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 14
                    }
                  }

                  Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 48
                    spacing: 1

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: page.selectedEntry.title
                      color: Config.color("foreground", "#f5f5f7")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 11
                      font.weight: Font.DemiBold
                    }

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: page.tileDesc(page.selectedEntry.id)
                      color: Config.color("muted", "#98989d")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 8
                    }
                  }
                }

                Rectangle {
                  width: parent.width
                  height: 86
                  radius: 10
                  color: Config.color("islandBackground", "#0d0d0f")
                  border.width: 1
                  border.color: page.showOutline ? Config.color("border", "#3a3a3c") : "transparent"

                  Column {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                      anchors.horizontalCenter: parent.horizontalCenter
                      text: page.selectedEntry.glyph || "◆"
                      color: Config.color("accent", "#4c8dff")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 22
                    }

                    Text {
                      anchors.horizontalCenter: parent.horizontalCenter
                      text: page.selectedEntry.title + (page.selectedEntry.hidden ? " · Hidden" : " · Shown")
                      color: Config.color("foreground", "#f5f5f7")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 9
                      font.weight: Font.DemiBold
                    }

                    Text {
                      anchors.horizontalCenter: parent.horizontalCenter
                      text: page.tileLayout === "grid" ? "Home grid · " + page.tileColumns + " columns" : "Home list"
                      color: Config.color("muted", "#98989d")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 8
                    }
                  }
                }

                Text {
                  text: "◉  Preview"
                  color: Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 8
                }
              }
            }

            Column {
              width: parent.width
              spacing: 6

              Text {
                text: "Home tiles"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Flow {
                width: parent.width
                spacing: 6

                Repeater {
                  model: page.tileState

                  Rectangle {
                    id: gridTile
                    required property var modelData
                    readonly property bool selected: page.selectedTile === gridTile.modelData.id
                    width: Math.floor((parent.width - 12) / 3)
                    height: 56
                    radius: 10
                    color: selected
                      ? Config.color("selectedFill", "#264c8dff")
                      : (gridMouse.containsMouse ? Config.color("islandSurfaceHover", "#1fffffff") : Config.color("surface", "#2c2c2e"))
                    border.width: 1
                    border.color: selected
                      ? Config.color("accent", "#4c8dff")
                      : Config.color("islandHairline", "#1fffffff")
                    opacity: gridTile.modelData.hidden ? 0.45 : 1

                    Text {
                      anchors.centerIn: parent
                      anchors.verticalCenterOffset: -6
                      text: gridTile.modelData.glyph
                      color: Config.color("accent", "#4c8dff")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 15
                    }

                    Text {
                      anchors.left: parent.left
                      anchors.right: parent.right
                      anchors.bottom: parent.bottom
                      anchors.bottomMargin: 6
                      horizontalAlignment: Text.AlignHCenter
                      elide: Text.ElideRight
                      text: gridTile.modelData.title
                      color: Config.color("foreground", "#f5f5f7")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 7
                    }

                    Rectangle {
                      visible: !gridTile.modelData.hidden
                      x: parent.width - 15
                      y: 4
                      width: 12
                      height: 12
                      radius: 6
                      color: Config.color("accent", "#4c8dff")

                      Text {
                        anchors.centerIn: parent
                        text: "✓"
                        color: "#ffffff"
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 7
                        font.weight: Font.Bold
                      }
                    }

                    MouseArea {
                      id: gridMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        page.selectedTile = gridTile.modelData.id
                        page.toggleTile(gridTile.modelData.id)
                      }
                    }
                  }
                }
              }
            }
          }
        }

        WidgetsManager {
          width: parent.width
          widgets: page.widgets
          ui: page.ui
          notifier: page.notifier
        }
      }

      // =====================================================================
      // Activity
      // =====================================================================
      Column {
        visible: page.tab === "activity"
        width: parent.width
        spacing: 10

        Rectangle {
          width: parent.width
          height: activityCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: activityCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "At rest"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Row {
              width: parent.width
              spacing: 6

              ChoiceTile {
                width: (parent.width - 18) / 4
                height: 72
                glyph: ""
                label: "Nothing"
                selected: page.badgeMode === "off"
                onClicked: page.setValue("badges", "off")
              }

              ChoiceTile {
                width: (parent.width - 18) / 4
                height: 72
                glyph: "♫"
                label: "Music"
                selected: page.musicWings
                onClicked: page.setValue("musicWings", "on")
              }

              ChoiceTile {
                width: (parent.width - 18) / 4
                height: 72
                glyph: "✦"
                label: "Finished"
                selected: page.badgeMode === "finished"
                onClicked: {
                  page.setValue("badges", "finished")
                  page.setValue("notifyFinish", "on")
                }
              }

              ChoiceTile {
                width: (parent.width - 18) / 4
                height: 72
                glyph: "●"
                label: "Running"
                selected: page.badgeMode === "running"
                onClicked: page.setValue("badges", "running")
              }
            }

            SwitchRow {
              title: "Music artwork + bars"
              desc: "Artwork and equalizer bars move with the music in the compact island."
              checked: page.musicWings
              onToggled: page.setValue("musicWings", page.musicWings ? "off" : "on")
            }

            SwitchRow {
              title: "Alerts when an agent finishes"
              desc: "Show a compact badge when a session completes."
              checked: page.notifyFinish
              onToggled: page.setValue("notifyFinish", page.notifyFinish ? "off" : "on")
            }

            SwitchRow {
              title: "Alerts when an agent needs input"
              desc: "Show a compact badge when a session is waiting for you."
              checked: page.notifyAttention
              onToggled: page.setValue("notifyAttention", page.notifyAttention ? "off" : "on")
            }
          }
        }

        Rectangle {
          width: parent.width
          height: indicatorsCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: indicatorsCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "Indicators"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "Choose which features and indicators are available inside the island."
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 8
            }

            Flow {
              width: parent.width
              spacing: 6

              Repeater {
                model: page.indicators

                Rectangle {
                  id: indicatorTile
                  required property var modelData
                  readonly property bool on: {
                    var tick = page.featureTick
                    return Features.isInstalled(indicatorTile.modelData.feature)
                  }
                  width: Math.floor((parent.width - 18) / 4)
                  height: 66
                  radius: 10
                  color: on
                    ? Config.color("selectedFill", "#264c8dff")
                    : Config.color("islandSurface", "#14ffffff")
                  border.width: 1
                  border.color: on
                    ? Config.color("accent", "#4c8dff")
                    : Config.color("islandHairline", "#1fffffff")

                  Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -5
                    text: indicatorTile.modelData.glyph
                    color: Config.color("accent", "#4c8dff")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 15
                  }

                  Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 6
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: indicatorTile.modelData.title
                    color: Config.color("foreground", "#f5f5f7")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 7
                  }

                  Rectangle {
                    visible: indicatorTile.on
                    id: indicatorCheck
                    x: parent.width - 16
                    y: 4
                    width: 12
                    height: 12
                    radius: 6
                    color: Config.color("accent", "#4c8dff")

                    Text {
                      anchors.centerIn: parent
                      text: "✓"
                      color: "#ffffff"
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 7
                      font.weight: Font.Bold
                    }
                  }

                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Features.setInstalled(indicatorTile.modelData.feature, !indicatorTile.on)
                  }
                }
              }
            }
          }
        }
      }

      // =====================================================================
      // Behavior
      // =====================================================================
      Column {
        visible: page.tab === "behavior"
        width: parent.width
        spacing: 10

        Rectangle {
          width: parent.width
          height: behaviorCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: behaviorCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "Opening"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Row {
              width: parent.width
              spacing: 8

              ChoiceTile {
                width: (parent.width - 8) / 2
                height: 78
                glyph: "◉"
                label: "Preview on hover"
                desc: "Open when the pointer reaches the island"
                selected: page.openMode === "hover"
                onClicked: page.setValue("openMode", "hover")
              }

              ChoiceTile {
                width: (parent.width - 8) / 2
                height: 78
                glyph: "▸"
                label: "Click to open"
                desc: "Open only when the island is clicked"
                selected: page.openMode === "click"
                onClicked: page.setValue("openMode", "click")
              }
            }

            SwitchRow {
              title: "Dynamic Island gestures"
              desc: "Scroll down to open, scroll up over the top row to close, swipe to change tracks."
              checked: {
                var tick = page.featureTick
                return Features.isInstalled("notchGestures")
              }
              onToggled: Features.setInstalled("notchGestures", !Features.isInstalled("notchGestures"))
            }

            SwitchRow {
              title: "Music note button"
              desc: "Show the music circle under the open panel."
              checked: page.musicButton
              onToggled: page.setValue("musicButton", page.musicButton ? "off" : "on")
            }
          }
        }

        Rectangle {
          width: parent.width
          height: musicCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: musicCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "Compact music wing"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Row {
              width: parent.width
              spacing: 8

              ChoiceTile {
                width: (parent.width - 8) / 2
                height: 70
                glyph: "▣"
                label: "Art cover"
                selected: page.musicStyle === "art"
                onClicked: page.setValue("musicStyle", "art")
              }

              ChoiceTile {
                width: (parent.width - 8) / 2
                height: 70
                glyph: "♫"
                label: "Song name"
                selected: page.musicStyle === "title"
                onClicked: page.setValue("musicStyle", "title")
              }
            }
          }
        }

        Rectangle {
          width: parent.width
          height: accentCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: accentCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "Accent theme"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "Applies to the accent, selected fills, active workspace and island hairline."
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 9
            }

            Row {
              width: parent.width
              spacing: 10

              Repeater {
                model: page.themes

                Rectangle {
                  required property var modelData
                  width: 30
                  height: 30
                  radius: 15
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
      }
    }
  }
}
