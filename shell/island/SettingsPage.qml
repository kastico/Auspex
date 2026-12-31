import QtQuick
import Quickshell.Io
import ".."

// Dynamic Island settings: Layout, Content, Activity and
// Behavior tabs with a live preview, compact/spacious/custom size tiles,
// section visibility, feature indicators and opening behavior. Writes through
// platform/island-config into ~/.config/auspex/tokens.json.
Item {
  id: page

  property var ui
  property var notifier
  property var widgets: []
  property var queue: []
  property string tab: "layout"
  property string selectedTile: "mixer"
  property bool customOpen: false

  readonly property var cfg: Config.tokens.island || ({})
  readonly property var favorites: Array.isArray(page.cfg.favorites) ? page.cfg.favorites : []
  readonly property string badgeMode: Config.value(page.cfg, "badges", "finished")
  readonly property string badgeStyle: String(Config.value(page.cfg, "badgeStyle", "multi"))
  readonly property string agentsLayout: String(Config.value(page.cfg, "agentsLayout", "list"))
  readonly property bool musicWings: Config.value(page.cfg, "musicWings", true)
  readonly property string musicStyle: Config.value(page.cfg, "musicStyle", "art")
  readonly property bool notifyFinish: Config.value(page.cfg, "notifyFinish", true)
  readonly property bool notifyAttention: Config.value(page.cfg, "notifyAttention", true)
  readonly property int panelWidth: Config.value(page.cfg, "width", 540)
  readonly property int panelHeight: Config.value(page.cfg, "maxHeight", 640)
  readonly property int cornerRadius: Config.value(page.cfg, "cornerRadius", 24)
  readonly property int tileColumns: Config.value(page.cfg, "tileColumns", 5)
  readonly property string compactShape: String(Config.value(page.cfg, "compactShape", "pill"))
  readonly property string musicVisual: String(Config.value(page.cfg, "musicVisual", "bars"))
  readonly property string tileLayout: String(Config.value(page.cfg, "tileLayout", "grid"))
  readonly property bool sideButtons: Config.value(page.cfg, "sideButtons", true)
  readonly property bool musicButton: Config.value(page.cfg, "musicButton", true)
  readonly property bool translucent: Config.value(page.cfg, "translucent", true)
  readonly property bool showOutline: Config.value(page.cfg, "showOutline", true)
  readonly property bool attachTop: Config.value(page.cfg, "attachTop", true)
  readonly property string openMode: String(Config.value(page.cfg, "openMode", "hover"))
  readonly property string leftTopPage: String(Modules.activeButtons.leftTop || "home")
  readonly property string leftBottomPage: String(Modules.activeButtons.leftBottom || "toggles")
  readonly property string rightTopPage: String(Modules.activeButtons.rightTop || "settingsWindow")
  readonly property string rightBottomPage: String(Modules.activeButtons.rightBottom || "mixer")
  readonly property string bottomPage: String(Modules.activeButtons.bottom || "music")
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
    { id: "calendar", title: "Calendar", glyph: "󰃭" },
    { id: "tools", title: "Tools", glyph: "▦" },
    { id: "settings", title: "Island Layout", glyph: "⚙" },
    { id: "monitors", title: "Displays", glyph: "󰍹" },
    { id: "mixer", title: "Volume Mixer", glyph: "󰕾" },
    { id: "toggles", title: "Quick Toggles", glyph: "◈" },
    { id: "command", title: "Command Bar", glyph: "▸" },
    { id: "scratchpad", title: "Scratchpad", glyph: "▫" },
    { id: "quick", title: "Quick Launcher", glyph: "◑" },
    { id: "radial", title: "Radial Menu", glyph: "◠" },
    { id: "cleaning", title: "Cleaning Mode", glyph: "◌" },
    { id: "switcher", title: "Window Switcher", glyph: "▥" }
  ]

  readonly property var indicators: [
    { id: "mixer", feature: "mixer", title: "Volume", glyph: "󰕾" },
    { id: "notchTimer", feature: "notchTimer", title: "Timer", glyph: "◷" },
    { id: "notchCalendar", feature: "notchCalendar", title: "Calendar", glyph: "󰃭" },
    { id: "notchNotifications", feature: "notchNotifications", title: "Alerts", glyph: "󰂚" },
    { id: "notchAgents", feature: "notchAgents", title: "AI Agents", glyph: "✦" },
    { id: "notchLyrics", feature: "notchLyrics", title: "Lyrics", glyph: "♫" }
  ]

  readonly property int featureTick: Features.revision
  readonly property var catalogState: {
    var tick = Modules.revision
    var ft = Features.revision
    var out = []
    for (var i = 0; i < Modules.modules.length; i++) {
      var m = Modules.modules[i]
      out.push({
        id: String(m.id),
        moduleId: String(m.id),
        title: String(m.title || m.id),
        glyph: String(m.glyph || "◆"),
        hidden: !Modules.isActiveModule(String(m.id)),
        color: String(m.color || page.tileColor(String(m.id))),
        summary: String(m.summary || ""),
        kind: String(m.kind || "builtin"),
        category: String(m.category || "tools"),
        available: Modules.isAvailable(m),
        requires: Array.isArray(m.requires) ? m.requires : [],
        requiresAny: Array.isArray(m.requiresAny) ? m.requiresAny : []
      })
    }
    return out
  }
  readonly property var instanceState: {
    var tick = Modules.revision
    var ft = Features.revision
    var out = []
    for (var i = 0; i < Modules.activeInstances.length; i++) {
      var inst = Modules.activeInstances[i]
      var m = Modules.module(inst.module)
      if (!m) continue
      out.push({
        id: String(inst.id),
        instanceId: String(inst.id),
        moduleId: String(inst.module),
        title: String(m.title || inst.module),
        glyph: String(m.glyph || "◆"),
        hidden: false,
        color: String(m.color || page.tileColor(String(inst.module))),
        summary: String(m.summary || ""),
        kind: String(m.kind || "builtin"),
        category: String(m.category || "tools"),
        available: Modules.isAvailable(m),
        requires: Array.isArray(m.requires) ? m.requires : [],
        requiresAny: Array.isArray(m.requiresAny) ? m.requiresAny : [],
        config: inst.config || ({})
      })
    }
    return out
  }
  readonly property var tileState: page.instanceState
  readonly property var buttonTargets: {
    var tick = Modules.revision
    var ft = Features.revision
    var out = [
      { id: "home", title: "Home" },
      { id: "settingsWindow", title: "Settings Window" }
    ]
    for (var i = 0; i < Modules.modules.length; i++) {
      var m = Modules.modules[i]
      if (!m.page && !m.window && !m.module && !m.ext && !m.widget) continue
      if (!Modules.isAvailable(m)) continue
      out.push({ id: String(m.id), title: String(m.title || m.id) })
    }
    return out
  }
  readonly property var selectedEntry: {
    var list = page.catalogState
    for (var i = 0; i < list.length; i++) if (list[i].id === page.selectedTile) return list[i]
    return list.length > 0 ? list[0] : { id: "music", moduleId: "music", title: "Now Playing", glyph: "♪", hidden: false, color: "#fa2e4a", available: true, kind: "builtin" }
  }
  readonly property var visibleTiles: {
    var out = []
    for (var i = 0; i < page.instanceState.length; i++) {
      if (page.instanceState[i].available) out.push(page.instanceState[i])
    }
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
    var m = Modules.module(String(id || ""))
    if (m && String(m.summary || "") !== "") return String(m.summary)
    return "A home tile in the Dynamic Island panel."
  }

  function moduleKindLabel(id) {
    var m = Modules.module(String(id || ""))
    if (!m) return "Built-in"
    if (m.kind === "extension") return "Extension"
    if (m.kind === "widget") return m.builtin ? "Widget · Built-in" : "Widget · User"
    return "Built-in"
  }

  function targetTitle(id) {
    for (var i = 0; i < page.buttonTargets.length; i++) {
      if (page.buttonTargets[i].id === String(id)) return page.buttonTargets[i].title
    }
    return String(id || "Home")
  }

  function cycleTarget(slot, current) {
    var list = page.buttonTargets
    if (list.length === 0) return
    var idx = -1
    for (var i = 0; i < list.length; i++) if (list[i].id === String(current)) idx = i
    Modules.setButton(slot, list[(idx + 1) % list.length].id)
  }

  function createCustomView() {
    var n = 1
    while (true) {
      var id = "custom-" + n
      var exists = false
      for (var i = 0; i < Modules.views.length; i++) if (Modules.views[i].id === id) exists = true
      if (!exists) {
        Modules.createView(id, "Custom View " + n)
        return
      }
      n++
    }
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

  function isFavorite(id) {
    return page.favorites.indexOf(String(id)) >= 0
  }

  function toggleFavorite(id) {
    var key = String(id)
    var list = page.favorites.slice()
    var idx = list.indexOf(key)
    if (idx >= 0) list.splice(idx, 1)
    else list.push(key)
    page.setValue("favorites", list.join(","))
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

  function removeInstance(instanceId) {
    Modules.remove(String(instanceId))
  }

  function toggleModule(moduleId) {
    Modules.toggle(String(moduleId))
  }

  function moveInstance(instanceId, direction) {
    Modules.move(String(instanceId), String(direction))
  }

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

      Glyph {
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
              readonly property real panelY: page.attachTop ? 4 : 18

              Rectangle {
                x: preview.panelX
                y: preview.panelY
                width: preview.mockW
                height: preview.mockH
                radius: page.attachTop ? Math.min(12, page.cornerRadius * 0.35) : Math.min(16, Math.max(8, page.cornerRadius * 0.55))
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

                  Glyph {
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

                  Glyph {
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

                      Glyph {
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

                      Glyph {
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

                        Glyph {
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

            SwitchRow {
              title: "Attach to top edge"
              desc: "Flush with the top of the screen like a notch, instead of a floating card."
              checked: page.attachTop
              onToggled: page.setValue("attachTop", page.attachTop ? "off" : "on")
            }

            Item {
              width: parent.width
              height: 34

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Side buttons"
                color: Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 8
                font.weight: Font.DemiBold
              }
            }

            Repeater {
              model: [
                { slot: "leftTop", label: "Left top button", value: page.leftTopPage },
                { slot: "leftBottom", label: "Left bottom button", value: page.leftBottomPage },
                { slot: "rightTop", label: "Right top button", value: page.rightTopPage },
                { slot: "rightBottom", label: "Right bottom button", value: page.rightBottomPage },
                { slot: "bottom", label: "Music button", value: page.bottomPage }
              ]

              Item {
                required property var modelData
                width: panelCol.width
                height: 34

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: 12
                  anchors.verticalCenter: parent.verticalCenter
                  text: modelData.label
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                  font.weight: Font.DemiBold
                }

                HubButton {
                  anchors.right: parent.right
                  anchors.rightMargin: 10
                  anchors.verticalCenter: parent.verticalCenter
                  implicitHeight: 22
                  label: page.targetTitle(modelData.value)
                  onClicked: page.cycleTarget(modelData.slot, modelData.value)
                }
              }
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
              height: 92

              Column {
                x: 12
                y: 8
                width: parent.width - 24
                spacing: 6

                Text {
                  text: "Compact shape"
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                  font.weight: Font.DemiBold
                }

                Row {
                  spacing: 6

                  Repeater {
                    model: [
                      { id: "pill", label: "Pill", top: 9, bottom: 9, shoulder: 0 },
                      { id: "notch", label: "Notch", top: 0, bottom: 9, shoulder: 7 },
                      { id: "rect", label: "Rect", top: 4, bottom: 4, shoulder: 0 }
                    ]

                    Rectangle {
                      id: shapeTile
                      required property var modelData
                      readonly property bool picked: page.compactShape === shapeTile.modelData.id
                      width: (panelCol.width - 24 - 12) / 3
                      height: 56
                      radius: 10
                      color: picked
                        ? Config.color("selectedFill", "#264c8dff")
                        : (shapeMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
                      border.width: 1
                      border.color: picked
                        ? Config.color("accent", "#4c8dff")
                        : Config.color("border", "#3a3a3c")
                      Behavior on color { ColorAnimation { duration: 100 } }

                      NotchShape {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 9
                        width: 54
                        height: 18
                        fill: Config.color("foreground", "#f5f5f7")
                        topRadius: shapeTile.modelData.top
                        bottomRadius: shapeTile.modelData.bottom
                        shoulderRadius: shapeTile.modelData.shoulder
                      }

                      Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        text: shapeTile.modelData.label
                        color: shapeTile.picked
                          ? Config.color("accent", "#4c8dff")
                          : Config.color("muted", "#98989d")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 9
                      }

                      MouseArea {
                        id: shapeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.setValue("compactShape", shapeTile.modelData.id)
                      }
                    }
                  }
                }
              }
            }

            Item {
              width: parent.width
              height: 104

              Column {
                x: 12
                y: 8
                width: parent.width - 24
                spacing: 6

                Text {
                  text: "Music visual"
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                  font.weight: Font.DemiBold
                }

                Row {
                  spacing: 6

                  Repeater {
                    model: [
                      { id: "bars", label: "Bars" },
                      { id: "oscilloscope", label: "Scope" },
                      { id: "round-scope", label: "Round" },
                      { id: "border", label: "Inner" },
                      { id: "outer", label: "Outer" }
                    ]

                    Rectangle {
                      id: visualTile
                      required property var modelData
                      readonly property bool picked: page.musicVisual === visualTile.modelData.id
                      width: (panelCol.width - 24 - 24) / 5
                      height: 68
                      radius: 10
                      color: picked
                        ? Config.color("selectedFill", "#264c8dff")
                        : (visualMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
                      border.width: 1
                      border.color: picked
                        ? Config.color("accent", "#4c8dff")
                        : Config.color("border", "#3a3a3c")
                      Behavior on color { ColorAnimation { duration: 100 } }

                      Item {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 7
                        width: 56
                        height: 28

                        EqBars {
                          visible: visualTile.modelData.id === "bars" || visualTile.modelData.id === "oscilloscope" || visualTile.modelData.id === "round-scope"
                          anchors.centerIn: parent
                          style: visualTile.modelData.id
                          level: 0.5
                          levels: [0.45, 0.75, 0.55, 0.8, 0.4]
                          wave: [0, 0.4, 0.8, 0.2, -0.5, -0.9, -0.3, 0.3, 0.7, 0.1, -0.6, -0.2, 0.5, 0.9, 0.2, -0.4, -0.8, -0.1, 0.4, 0.6, -0.2, -0.7, 0.1, 0.5, 0.3, -0.5, -0.3, 0.2, 0.6, 0]
                        }

                        NotchBorder {
                          visible: visualTile.modelData.id === "border" || visualTile.modelData.id === "outer"
                          anchors.fill: parent
                          tint: Config.color("accent", "#4c8dff")
                          levels: [0.45, 0.75, 0.55, 0.8, 0.4]
                          topRadius: 10
                          bottomRadius: 10
                          shoulder: 0
                          flush: true
                          outer: visualTile.modelData.id === "outer"
                        }
                      }

                      Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        text: visualTile.modelData.label
                        color: visualTile.picked
                          ? Config.color("accent", "#4c8dff")
                          : Config.color("muted", "#98989d")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 9
                      }

                      MouseArea {
                        id: visualMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.setValue("musicVisual", visualTile.modelData.id)
                      }
                    }
                  }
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

        Rectangle {
          width: parent.width
          height: 44
          radius: 12
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Row {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 8
            spacing: 6

            Column {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - presetRow.width - 18
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: "Modules · " + Modules.activeViewName
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: "Add content, tools, widgets and extensions to this view."
                color: Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 8
              }
            }

            Row {
              id: presetRow
              anchors.verticalCenter: parent.verticalCenter
              spacing: 4

              Repeater {
                model: [
                  { id: "simple", label: "Simple" },
                  { id: "balanced", label: "Balanced" },
                  { id: "complex", label: "Complex" }
                ]

                HubButton {
                  required property var modelData
                  implicitHeight: 22
                  label: modelData.label
                  selected: Modules.activeView === modelData.id
                  onClicked: Modules.selectView(modelData.id)
                }
              }

              HubButton {
                implicitHeight: 22
                label: "+ View"
                onClicked: page.createCustomView()
              }
            }
          }
        }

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
                text: "Added modules"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Uncheck to remove. Select a module and use ↑ ↓ to reorder. ☆ keeps it in the two favourite rows."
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
                      readonly property bool selected: page.selectedTile === sectionRow.modelData.moduleId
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

                        Glyph {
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
                          onClicked: page.removeInstance(sectionRow.modelData.instanceId)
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

                        Glyph {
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
                        anchors.right: sectionStar.left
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

                      Glyph {
                        id: sectionStar
                        anchors.right: sectionArrows.left
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: page.isFavorite(sectionRow.modelData.moduleId) ? "★" : "☆"
                        color: page.isFavorite(sectionRow.modelData.moduleId)
                          ? Config.color("accent", "#4c8dff")
                          : Config.color("muted", "#98989d")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 11

                        MouseArea {
                          anchors.fill: parent
                          anchors.margins: -4
                          cursorShape: Qt.PointingHandCursor
                          onClicked: page.toggleFavorite(sectionRow.modelData.moduleId)
                        }
                      }

                      Row {
                        id: sectionArrows
                        anchors.right: parent.right
                        anchors.rightMargin: 3
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        visible: sectionRow.selected

                        Glyph {
                          text: "↑"
                          color: Config.color("accent", "#4c8dff")
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 10
                          opacity: sectionRow.index > 0 ? 1 : 0.25

                          MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            onClicked: page.moveInstance(sectionRow.modelData.instanceId, "up")
                          }
                        }

                        Glyph {
                          text: "↓"
                          color: Config.color("accent", "#4c8dff")
                          font.family: Config.value(Config.font, "family", "Noto Sans")
                          font.pixelSize: 10
                          opacity: sectionRow.index < page.instanceState.length - 1 ? 1 : 0.25

                          MouseArea {
                            anchors.fill: parent
                            anchors.margins: -3
                            onClicked: page.moveInstance(sectionRow.modelData.instanceId, "down")
                          }
                        }
                      }

                      MouseArea {
                        id: sectionMouse
                        anchors.fill: parent
                        anchors.rightMargin: 30
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: page.selectedTile = sectionRow.modelData.moduleId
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

                    Glyph {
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

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: page.moduleKindLabel(page.selectedEntry.id)
                        + (!page.selectedEntry.available ? " · unavailable until its Feature is installed" : "")
                      color: page.selectedEntry.available ? Config.color("muted", "#98989d") : Config.color("warning", "#ff9f0a")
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

                    Glyph {
                      anchors.horizontalCenter: parent.horizontalCenter
                      text: page.selectedEntry.glyph || "◆"
                      color: Config.color("accent", "#4c8dff")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 22
                    }

                    Text {
                      anchors.horizontalCenter: parent.horizontalCenter
                      text: page.selectedEntry.title + (Modules.isActiveModule(page.selectedEntry.id) ? " · Added" : " · Not added")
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
                text: "All modules"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Flow {
                width: parent.width
                spacing: 6

                Repeater {
                  model: page.catalogState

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

                    Glyph {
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

                      Glyph {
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
                        page.toggleModule(gridTile.modelData.id)
                      }
                    }
                  }
                }
              }
            }
          }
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
          height: agentOptsCol.implicitHeight + 16
          radius: 14
          color: Config.color("surface", "#2c2c2e")
          border.width: 1
          border.color: Config.color("islandHairline", "#1fffffff")

          Column {
            id: agentOptsCol
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 8

            Text {
              text: "AI agents"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "Choose how working agents look in the compact island and on the AI Agents page."
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 8
            }

            Item {
              width: parent.width
              height: 28

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Compact badge"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  implicitHeight: 22
                  label: "Multiple"
                  selected: page.badgeStyle === "multi"
                  onClicked: page.setValue("badgeStyle", "multi")
                }

                HubButton {
                  implicitHeight: 22
                  label: "Gradient"
                  selected: page.badgeStyle === "gradient"
                  onClicked: page.setValue("badgeStyle", "gradient")
                }
              }
            }

            Item {
              width: parent.width
              height: 28

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Agents page"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  implicitHeight: 22
                  label: "List"
                  selected: page.agentsLayout === "list"
                  onClicked: page.setValue("agentsLayout", "list")
                }

                HubButton {
                  implicitHeight: 22
                  label: "Grid"
                  selected: page.agentsLayout === "grid"
                  onClicked: page.setValue("agentsLayout", "grid")
                }

                HubButton {
                  implicitHeight: 22
                  label: "Compact"
                  selected: page.agentsLayout === "compact"
                  onClicked: page.setValue("agentsLayout", "compact")
                }
              }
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

                  Glyph {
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

                    Glyph {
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
