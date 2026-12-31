import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "."
import "island"
import "island/widgetMeta.js" as Meta

// The center Island: a compact pill around the clock (music artwork and
// equalizer while playing) that morphs into a panel which visually grows out
// of the bar itself — same bar color, square top join, red accent border.
// Drawn in its own top-layer surface so the morph never resizes the Wayland
// window. The expanded panel opens on a Auspex-style gallery of module
// tiles; each tile opens a page (agents, now-playing music, hosted widget
// popups, extensions or Island settings).
Item {
  id: root

  property var ui
  property var notifier
  // The screen this island is drawn on. Standalone there is no bar window to
  // inherit it from; shell.qml assigns it from Quickshell.screens.
  property var screen
  readonly property var agents: AgentSources.agents
  property var lastAgents: null
  property bool open: false
  property bool hovered: false
  property bool dismissed: false
  property string popupAtOpen: ""
  property double nowMs: Date.now()
  property string page: {
    var stored = Config.value(Config.tokens.island || ({}), "page", "home")
    return stored === "bar" ? "settings" : stored
  }
  property var finishedBadges: []
  property string extension: ""
  property string activeModule: ""
  property bool searchOpen: false
  property string searchText: ""
  property bool moreOpen: false
  property bool caffeine: false
  property bool nightLight: false
  property int nightLightTemperature: 4000
  property bool nightLightAvailable: true
  property string captureAction: ""
  property bool notifMode: false
  property bool notifReady: false
  property var notifData: null
  property int lastNotifCount: 0

  readonly property bool home: root.page === "home" && root.extension === ""

  readonly property var cfg: Config.tokens.island || ({})
  readonly property int barHeight: Config.value(Config.bar, "height", 31)
  readonly property int pillHeight: Math.max(18, root.barHeight - 4)
  readonly property int pillTop: Math.round((root.barHeight - root.pillHeight) / 2)
  readonly property int pillRadius: Math.round(root.pillHeight / 2)
  // Compact shape: pill (default), notch (flush to the top edge with concave
  // shoulders) or rect (small radius).
  readonly property string compactShape: String(Config.value(root.cfg, "compactShape", "pill"))
  readonly property bool flushCompact: root.compactShape === "notch"
  readonly property real compactHeight: root.flushCompact ? root.barHeight : root.pillHeight
  readonly property real compactY: root.flushCompact ? 0 : root.pillTop
  readonly property real compactTopCorner: {
    if (root.compactShape === "notch") return 0
    if (root.compactShape === "rect") return 8
    return root.pillRadius
  }
  readonly property real compactBottomCorner: {
    if (root.compactShape === "notch") return Math.min(12, root.pillRadius)
    if (root.compactShape === "rect") return 8
    return root.pillRadius
  }
  // Concave shoulders that flare the notch into the top edge, macOS style.
  readonly property real compactShoulder: root.compactShape === "notch" ? Math.min(10, root.pillRadius) : 0
  readonly property real shoulderCorner: root.mix(root.compactShoulder, 0)
  // Compact music visual: bars, wave, dots, orbit, pulse or border.
  readonly property string musicVisual: String(Config.value(root.cfg, "musicVisual", "bars"))
  readonly property color musicAccent: CoverPalette.primary
  readonly property color musicAccent2: CoverPalette.secondary
  readonly property bool musicBorderMode: root.musicVisual === "border" || root.musicVisual === "outer"
  readonly property bool musicBorder: root.musicBorderMode && root.showMusic && root.reveal < 0.4
  readonly property bool musicBorderOuter: root.musicVisual === "outer" && root.musicBorder
  readonly property int wing: Config.value(root.cfg, "wing", 46)
  readonly property int openDuration: Config.value(root.cfg, "openDuration", 300)
  readonly property int closeDuration: Config.value(root.cfg, "closeDuration", 220)
  readonly property int pageAnimDuration: 220
  readonly property int badgeDuration: Config.value(root.cfg, "badgeDuration", 12000)
  readonly property string badgeMode: Config.value(root.cfg, "badges", "finished")
  readonly property string badgeStyle: String(Config.value(root.cfg, "badgeStyle", "multi"))
  readonly property bool musicWings: Config.value(root.cfg, "musicWings", true)
  readonly property bool notifyFinish: Config.value(root.cfg, "notifyFinish", true)
  readonly property bool notifyAttention: Config.value(root.cfg, "notifyAttention", true)
  readonly property int pagePad: 16
  readonly property int headerTop: 12
  readonly property int headerHeight: 42
  readonly property int pageTop: 66
  readonly property int bottomPad: 14
  readonly property int chromeHeight: root.pageTop + root.bottomPad
  readonly property int notifPanelHeight: 88
  readonly property int cardHeight: Config.value(root.cfg, "cardHeight", 78)
  readonly property int cardGap: 8
  readonly property int emptyHeight: 108

  readonly property var targetScreen: root.screen || (QsWindow.window ? QsWindow.window.screen : null)
  readonly property real screenWidth: root.targetScreen && root.targetScreen.width ? root.targetScreen.width : 1920
  readonly property real screenHeight: root.targetScreen && root.targetScreen.height ? root.targetScreen.height : 1080
  readonly property int panelWidth: Math.max(320, Math.min(Config.value(root.cfg, "width", 540), root.screenWidth - 24))
  readonly property int maxPanelHeight: Math.max(160, Math.min(Config.value(root.cfg, "maxHeight", 640), root.screenHeight - 48))
  readonly property int cornerRadius: Config.value(root.cfg, "cornerRadius", 24)
  readonly property bool sideButtons: Config.value(root.cfg, "sideButtons", true)
  readonly property bool musicButton: Config.value(root.cfg, "musicButton", true)
  readonly property bool translucent: Config.value(root.cfg, "translucent", true)
  readonly property bool showOutline: Config.value(root.cfg, "showOutline", true)
  readonly property bool attachTop: Config.value(root.cfg, "attachTop", true)
  readonly property string openMode: String(Config.value(root.cfg, "openMode", "hover"))
  readonly property var viewButtons: Modules.activeButtons || ({})
  readonly property string leftTopTarget: String(root.viewButtons.leftTop || "home")
  readonly property string leftBottomTarget: String(root.viewButtons.leftBottom || "toggles")
  readonly property string rightTopTarget: String(root.viewButtons.rightTop || "settingsWindow")
  readonly property string rightBottomTarget: String(root.viewButtons.rightBottom || "mixer")
  readonly property string bottomTarget: String(root.viewButtons.bottom || "music")
  readonly property int tileColumns: Config.value(root.cfg, "tileColumns", 5)
  readonly property var favorites: Array.isArray(root.cfg.favorites) ? root.cfg.favorites : []
  readonly property bool tileListMode: String(Config.value(root.cfg, "tileLayout", "grid")) === "list"
  readonly property bool pinned: root.ui ? root.ui.islandPinned : false
  readonly property bool sideHovered: leftTopBtn.hovered || leftBottomBtn.hovered
    || rightTopBtn.hovered || rightBottomBtn.hovered || bottomMusicBtn.hovered
  readonly property var islandWidgets: {
    var tick = Modules.revision
    return Modules.activeWidgets
  }
  readonly property var gallerySections: {
    var rev = Features.revision
    var mrev = Modules.revision
    var list = Modules.enabledModules()
    var order = ["content", "tools", "widgets", "extensions"]
    var out = []
    for (var oi = 0; oi < order.length; oi++) {
      var cat = order[oi]
      var tiles = []
      for (var i = 0; i < list.length; i++) {
        var m = list[i]
        if (String(m.category || "") !== cat) continue
        tiles.push({
          id: String(m.instanceId || m.id),
          moduleId: String(m.id),
          title: String(m.title || m.id),
          glyph: String(m.glyph || "◆"),
          page: m.page,
          window: m.window,
          ext: m.ext,
          module: m.module,
          color: m.color,
          config: m.instanceConfig || ({}),
          category: cat
        })
      }
      if (tiles.length > 0) out.push({ label: cat === "content" || cat === "tools" ? "" : Modules.categoryTitle(cat), tiles: tiles })
    }
    return out.length > 0 ? out : [{ label: "", tiles: [] }]
  }
  readonly property var activeModuleData: {
    var inst = Modules.instance(root.activeModule)
    if (inst) return Modules.module(inst.module)
    return Modules.module(root.activeModule)
  }
  readonly property var activeModuleConfig: {
    var inst = Modules.instance(root.activeModule)
    return inst && inst.config ? inst.config : ({})
  }
  readonly property string sectionTitle: {
    if (root.extension !== "") return Meta.titleFor(root.extension)
    if (root.page === "module" && root.activeModuleData) return String(root.activeModuleData.title || "Module")
    switch (root.page) {
    case "module": return "Module"
    case "agents": return "AI Agents"
    case "music": return "Now Playing"
    case "timer": return "Timer"
    case "notifications": return "Notifications"
    case "calendar": return "Calendar"
    case "mixer": return "Volume Mixer"
    case "tools": return "Tools"
    case "toggles": return "Quick Toggles"
    case "settings": return "Island Layout"
    }
    return "Auspex"
  }

  // ----- Agents ---------------------------------------------------------------
  readonly property var liveAgents: root.agents.filter(function(a) {
    return a && (a.status === "working" || a.status === "running" || a.status === "attention")
  })
  readonly property bool hasLive: root.liveAgents.length > 0
  readonly property var badgeAgents: root.collectBadges()
  readonly property int badgeSlots: 5
  readonly property var shownBadges: root.badgeAgents.slice(0, root.badgeSlots)
  readonly property int extraBadges: Math.max(0, root.badgeAgents.length - root.badgeSlots)
  readonly property bool hasBadges: root.badgeAgents.length > 0
  readonly property var badgeColors: {
    var out = []
    var seen = {}
    for (var i = 0; i < root.badgeAgents.length; i++) {
      var value = String(root.badgeAgents[i].color || "").toLowerCase()
      if (value === "" || seen[value]) continue
      seen[value] = true
      out.push(value)
    }
    if (out.length === 0) out.push(String(Config.color("accent", "#f04a32")))
    return out
  }
  readonly property bool badgeBreathing: {
    for (var i = 0; i < root.badgeAgents.length; i++) {
      var s = root.badgeAgents[i].status
      if (s === "working" || s === "running") return true
    }
    return false
  }
  readonly property bool badgeAttention: {
    for (var j = 0; j < root.badgeAgents.length; j++) {
      if (root.badgeAgents[j].status === "attention") return true
    }
    return false
  }

  // ----- Music ----------------------------------------------------------------
  readonly property var mprisPlayers: Mpris.players && Mpris.players.values ? Mpris.players.values : []
  readonly property var activePlayer: root.pickPlayer()
  readonly property bool nowPlaying: root.activePlayer !== null && root.activePlayer.isPlaying
  readonly property bool showMusic: root.musicWings && root.nowPlaying
  readonly property string nowArt: root.activePlayer && root.activePlayer.trackArtUrl ? root.activePlayer.trackArtUrl : ""
  onNowArtChanged: CoverPalette.use(root.nowArt)
  readonly property string trackTitle: root.activePlayer && root.activePlayer.trackTitle ? root.activePlayer.trackTitle : "now playing"
  readonly property string musicStyle: Config.value(root.cfg, "musicStyle", "art")

  // ----- Pages ----------------------------------------------------------------
  readonly property int agentsHeight: root.agents.length === 0
    ? root.emptyHeight
    : root.agents.length * root.cardHeight + (root.agents.length - 1) * root.cardGap
  readonly property int musicHeight: root.activePlayer ? 160 : 96
  readonly property int pageTarget: root.extension !== ""
    ? extensionPage.contentHeight
    : root.contentHeightFor(root.page)

  function contentHeightFor(id) {
    switch (id) {
    case "home": return gallery.contentHeight
    case "music": return root.musicHeight
    case "settings": return settingsPage.contentHeight
    case "tools": return toolsPage.contentHeight
    case "timer": return timerLoader.item ? timerLoader.item.contentHeight : 0
    case "notifications": return notificationsLoader.item ? notificationsLoader.item.contentHeight : 0
    case "calendar": return calendarLoader.item ? calendarLoader.item.contentHeight : 0
    case "mixer": return mixerLoader.item ? mixerLoader.item.contentHeight : 0
    case "module": return moduleLoader.item ? moduleLoader.item.contentHeight : 0
    case "toggles": return togglesLoader.item ? togglesLoader.item.contentHeight : 0
    case "agents": return agentsLoader.item ? agentsLoader.item.contentHeight : root.agentsHeight
    }
    return root.agentsHeight
  }
  readonly property int pageHeight: Math.min(root.pageTarget, Math.max(48, root.maxPanelHeight - root.chromeHeight))

  // Smooth height for page switches and when sessions appear/disappear. The
  // extra room keeps the header menu from being clipped on short pages.
  property real panelTarget: root.notifMode ? root.notifPanelHeight : root.chromeHeight + root.pageHeight
  property real panelHeight: root.panelTarget
  Behavior on panelHeight {
    NumberAnimation { duration: root.pageAnimDuration; easing.type: Easing.OutCubic }
  }

  // ----- Morph ----------------------------------------------------------------
  property real reveal: root.open || root.notifMode ? 1 : 0
  Behavior on reveal {
    NumberAnimation {
      duration: root.open || root.notifMode ? root.openDuration : root.closeDuration
      easing.type: root.open || root.notifMode ? Easing.OutQuint : Easing.InOutCubic
    }
  }

  readonly property real clockZone: Math.ceil(clockText.implicitWidth) + 24
  readonly property real badgesWidth: {
    if (!root.hasBadges) return 0
    if (root.badgeStyle === "gradient") return 12
    return root.shownBadges.length * 10
      + Math.max(0, root.shownBadges.length - 1) * 2
      + (root.extraBadges > 0 ? (root.shownBadges.length > 0 ? 2 : 0) + 12 : 0)
  }
  readonly property bool showTimer: Features.isInstalled("notchTimer") && Timers.running
  readonly property string timerText: Timers.display
  readonly property real timerWidth: root.showTimer ? Math.ceil(timerMetrics.advanceWidth) + 2 : 0
  readonly property bool showMascot: Features.isInstalled("notchMascot") && !root.titleMode
  readonly property bool watchAlert: Features.isInstalled("notchWatch") && Watch.geometry !== "" && (Watch.changed || Watch.matched)
  readonly property real watchWidth: root.watchAlert ? 10 : 0
  readonly property bool micMuted: Features.isInstalled("micMute") && Sound.micMuted && Sound.micIndicator
  readonly property real micWidth: root.micMuted ? Math.ceil(micMetrics.advanceWidth) + 2 : 0
  readonly property bool monitorAlert: MonitorAlerts.alerts.length > 0
  readonly property bool monitorReadout: MonitorAlerts.readoutText !== ""
  readonly property real iconChipWidth: 10
  readonly property real rightContentWidth: {
    var content = 0
    if (root.hasBadges) content += root.badgesWidth
    if (root.showMusic) content += (content > 0 ? 5 : 0) + 21
    if (root.showTimer) content += (content > 0 ? 5 : 0) + root.timerWidth
    if (root.watchAlert) content += (content > 0 ? 5 : 0) + root.watchWidth
    if (root.micMuted) content += (content > 0 ? 5 : 0) + root.micWidth
    if (root.monitorAlert) content += (content > 0 ? 5 : 0) + root.iconChipWidth
    if (root.monitorReadout) content += (content > 0 ? 5 : 0) + Math.ceil(readoutMetrics.advanceWidth) + 2
    return content
  }
  readonly property bool titleMode: root.showMusic && root.musicStyle === "title"
  readonly property real leftWingWidth: (root.showMusic || root.showMascot) && !root.titleMode ? 34 : 0
  readonly property real rightWingWidth: !root.titleMode && (root.hasBadges || root.showMusic || root.showTimer || root.watchAlert || root.micMuted || root.monitorAlert || root.monitorReadout) ? 9 + root.rightContentWidth + 3 : 0
  readonly property real titleMaxWidth: Config.value(root.cfg, "titleWidth", 180)
  readonly property real titleTextWidth: Math.max(24, Math.min(Math.ceil(titleMetrics.advanceWidth), root.titleMaxWidth))
  readonly property real titleClockWidth: Math.max(28, Math.ceil(titleClock.implicitWidth))
  readonly property real titleContentWidth: 10 + 5 + root.titleTextWidth + 5 + root.titleClockWidth
    + (root.hasBadges ? 5 + root.badgesWidth : 0)
    + (root.showTimer ? 5 + root.timerWidth : 0)
    + (root.watchAlert ? 5 + root.watchWidth : 0)
    + (root.micMuted ? 5 + root.micWidth : 0)
    + (root.monitorAlert ? 5 + root.iconChipWidth : 0) + 5 + 10
  readonly property real compactTarget: root.titleMode
    ? 28 + root.titleContentWidth
    : root.leftWingWidth + root.clockZone + root.rightWingWidth
  property real compactWidth: root.compactTarget
  Behavior on compactWidth {
    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
  }
  readonly property real canvasWidth: overlay.width > 0 ? overlay.width : root.screenWidth
  readonly property real compactX: (root.titleMode
    ? Math.round((root.canvasWidth - root.compactWidth) / 2)
    : Math.round(root.canvasWidth / 2 - root.leftWingWidth - root.clockZone / 2)) - root.shoulderCorner
  readonly property real expandedX: Math.round((root.canvasWidth - root.panelWidth) / 2)

  function mix(a, b) { return a + (b - a) * root.reveal }
  function parseHexColor(value, fallback) {
    var text = String(value || "").replace("#", "")
    if (text.length === 6) text = "ff" + text
    if (text.length !== 8 || !/^[0-9a-fA-F]{8}$/.test(text)) return fallback
    return {
      a: parseInt(text.substr(0, 2), 16) / 255,
      r: parseInt(text.substr(2, 2), 16) / 255,
      g: parseInt(text.substr(4, 2), 16) / 255,
      b: parseInt(text.substr(6, 2), 16) / 255
    }
  }
  function mixColor(a, b, t) {
    return Qt.rgba(
      a.r + (b.r - a.r) * t,
      a.g + (b.g - a.g) * t,
      a.b + (b.b - a.b) * t,
      a.a + (b.a - a.a) * t
    )
  }
  // The notch shoulders sit outside the body, so the compact surface grows by
  // both of them and the content stays inside the body.
  readonly property real islandWidth: root.mix(root.compactWidth + 2 * root.shoulderCorner, root.panelWidth)
  readonly property real islandHeight: root.mix(root.compactHeight, root.panelHeight)
  readonly property real islandY: root.mix(root.compactY, root.attachTop ? 0 : 10)
  // Compact shapes: pill, notch or rect. Open it is attached to the top
  // edge like a notch, or a floating rounded card when attachTop is off.
  readonly property real topCorner: root.mix(root.compactTopCorner, root.attachTop ? 0 : root.cornerRadius)
  readonly property real bottomCorner: root.mix(root.compactBottomCorner, root.cornerRadius)
  readonly property var islandColor: root.parseHexColor(Config.color("islandBackground", "#101010"), { a: 1, r: 0.063, g: 0.063, b: 0.063 })
  readonly property var barColor: root.parseHexColor(Config.color("barBackground", "#191919"), { a: 1, r: 0.098, g: 0.098, b: 0.098 })
  readonly property color shapeFill: {
    var base = root.mixColor(root.islandColor, root.barColor, root.reveal)
    var alpha = root.mix(1, root.translucent ? 0.88 : 1, root.reveal)
    return Qt.rgba(base.r, base.g, base.b, alpha)
  }
  readonly property color shapeStroke: root.showOutline ? Config.color("border", "#2c2c2e") : "transparent"
  readonly property real compactOpacity: Math.max(0, 1 - root.reveal * 2.4)
  readonly property real expandedOpacity: Math.max(0, Math.min(1, (root.reveal - 0.3) / 0.5))

  implicitWidth: 0
  implicitHeight: 0

  onRevealChanged: if (maskArea) maskArea.changed()
  onPanelHeightChanged: if (maskArea) maskArea.changed()
  onPanelWidthChanged: if (maskArea) maskArea.changed()

  Component.onCompleted: {
    if (root.ui) root.ui.island = root
    CoverPalette.use(root.nowArt)
    root.lastNotifCount = root.notifCount
    notifReadyTimer.restart()
  }
  // WidgetHost assigns `ui` after the item is created, so Component.onCompleted
  // may run before it exists: keep the IPC handler's island pointer in sync.
  onUiChanged: if (root.ui) root.ui.island = root

  function collectBadges() {
    var out = []
    var seen = ({})
    function push(agent, status) {
      var id = String(agent.id || "")
      var key = String(agent.key || root.agentKey(agent))
      if (seen[key]) return
      seen[key] = true
      out.push({ id: id, name: agent.name || "", status: status,
                 color: String(agent.color || ""), key: key })
    }
    if (root.badgeMode === "off") return out
    if (root.badgeMode === "running") {
      for (var r = 0; r < root.liveAgents.length; r++) {
        push(root.liveAgents[r], root.liveAgents[r].status)
      }
      return out
    }
    // Default "finished": badges only when an agent needs input or has just finished.
    if (root.notifyAttention) {
      for (var i = 0; i < root.agents.length; i++) {
        if (root.agents[i] && root.agents[i].status === "attention") {
          push(root.agents[i], "attention")
        }
      }
    }
    if (root.notifyFinish) {
      for (var j = 0; j < root.finishedBadges.length; j++) {
        var badge = root.finishedBadges[j]
        push({ id: badge.id, name: badge.name, color: badge.color, key: badge.key }, "finished")
      }
    }
    return out
  }

  function pickPlayer() {
    var list = root.mprisPlayers
    if (!list || !list.length) return null
    var best = null
    var score = -1
    for (var i = 0; i < list.length; i++) {
      var p = list[i]
      if (!p) continue
      var s = (p.isPlaying ? 4 : 0) + ((p.trackTitle || "") !== "" ? 2 : 0) + (p.canControl ? 1 : 0)
      if (s > score) { score = s; best = p }
    }
    return best
  }

  // ----- Agent events -> compact finished badges ------------------------------
  function agentKey(a) { return String(a.id || "") + ":" + String(a.pid || a.started || "") }
  function isActiveStatus(s) { return s === "working" || s === "running" || s === "attention" }
  function isFinishedStatus(s) { return s === "done" || s === "idle" }

  function addFinishedBadge(agent) {
    Companion.react("happy", "an agent finished")
    if (!root.notifyFinish || root.badgeMode === "off") return
    var key = root.agentKey(agent)
    var kept = []
    for (var i = 0; i < root.finishedBadges.length; i++) {
      if (root.finishedBadges[i].key !== key) kept.push(root.finishedBadges[i])
    }
    kept.push({ id: String(agent.id || ""), name: agent.name || "",
                color: String(agent.color || ""), key: key, at: Date.now() })
    root.finishedBadges = kept
  }

  function detectEvents(prev, next) {
    if (prev === null) return
    var oldByKey = {}
    for (var i = 0; i < prev.length; i++) oldByKey[root.agentKey(prev[i])] = prev[i]
    var seen = {}
    for (var j = 0; j < next.length; j++) {
      var fresh = next[j]
      var key = root.agentKey(fresh)
      seen[key] = true
      var old = oldByKey[key]
      if (old && root.isFinishedStatus(fresh.status) && root.isActiveStatus(old.status)) {
        root.addFinishedBadge(fresh)
      }
    }
    for (var k = 0; k < prev.length; k++) {
      var gone = prev[k]
      if (!seen[root.agentKey(gone)] && root.isActiveStatus(gone.status)) {
        root.addFinishedBadge(gone)
      }
    }
  }

  function resolveTarget(id) {
    var target = String(id || "")
    var inst = Modules.instance(target)
    if (inst) return { module: Modules.module(inst.module), instance: inst }
    var mod = Modules.module(target)
    if (mod) {
      var found = Modules.instanceForModule(target)
      return { module: mod, instance: found || null }
    }
    return { module: null, instance: null }
  }

  function targetGlyph(id) {
    var target = String(id || "")
    if (target === "settingsWindow") return "⚙"
    var resolved = root.resolveTarget(target)
    if (resolved.module && resolved.module.glyph) return String(resolved.module.glyph)
    if (target === "toggles") return "⏻"
    return "▦"
  }

  function openTarget(id) {
    root.moreOpen = false
    root.searchOpen = false
    root.searchText = ""
    islandRoot.forceActiveFocus()
    var target = String(id || "home")
    if (target === "settingsWindow") {
      root.close()
      if (root.ui) root.ui.settingsOpen = true
      return
    }
    if (target === "" || target === "home") {
      root.extension = ""
      root.activeModule = ""
      root.page = "home"
      return
    }
    var resolved = root.resolveTarget(target)
    var mod = resolved.module
    var inst = resolved.instance
    if (mod) {
      if (mod.module) {
        root.extension = ""
        root.activeModule = inst ? String(inst.id) : String(mod.id)
        root.page = "module"
        return
      }
      if (mod.ext) {
        root.activeModule = ""
        root.extension = String(mod.ext)
        return
      }
      if (mod.window) {
        root.activeModule = ""
        root.extension = ""
        if (root.ui) root.ui[mod.window] = true
        root.close()
        return
      }
      if (mod.page) {
        root.activeModule = ""
        root.extension = ""
        root.page = String(mod.page)
        return
      }
    }
    root.activeModule = ""
    root.extension = ""
    root.page = target
  }

  function openTile(id) {
    root.openTarget(String(id))
  }

  function goBack() {
    root.moreOpen = false
    if (root.extension !== "") root.extension = ""
    else if (root.page === "module") {
      root.activeModule = ""
      root.page = "home"
    } else if (root.page !== "home") root.page = "home"
  }

  function runCapture(id) {
    root.captureAction = id
    root.close()
    root.page = "home"
    captureTimer.restart()
  }

  function setNightLight(value) {
    root.nightLightTemperature = Math.max(2000, Math.min(6500, value))
    if (root.nightLight) nightLightDebounce.restart()
  }

  function applyNightLight() {
    nightLightWrite.command = root.nightLight
      ? [Config.platformDir + "/night-light", "set", String(root.nightLightTemperature)]
      : [Config.platformDir + "/night-light", "off"]
    if (!nightLightWrite.running) nightLightWrite.running = true
  }

  function togglePin() {
    root.dismissed = false
    if (root.ui) root.ui.toggleIsland()
    else root.open = !root.open
  }

  function close() {
    openTimer.stop()
    closeTimer.stop()
    notifPopupTimer.stop()
    root.notifMode = false
    root.notifData = null
    root.open = false
    root.extension = ""
    root.activeModule = ""
    root.moreOpen = false
    root.searchOpen = false
    root.searchText = ""
    root.dismissed = true
    if (root.ui) root.ui.islandPinned = false
  }

  function showNotif(item) {
    if (!item || !Features.isInstalled("notchNotifications")) return
    root.notifData = {
      appName: String(item.appName || "Notification"),
      summary: String(item.summary || ""),
      body: String(item.body || "")
    }
    root.moreOpen = false
    openTimer.stop()
    closeTimer.stop()
    root.open = true
    root.notifMode = true
    notifPopupTimer.restart()
  }

  function hideNotifPopup(keepOpen) {
    if (!root.notifMode) return
    notifPopupTimer.stop()
    root.notifMode = false
    root.notifData = null
    if (!keepOpen && !root.pinned && !root.hovered && !root.sideHovered) root.open = false
  }

  function openNotificationsFromToast() {
    root.hideNotifPopup(true)
    root.page = "notifications"
    root.open = true
    root.dismissed = false
  }

  function focusAgent(agent) {
    if (!agent || !agent.windowPid || agent.windowPid <= 0) return
    Quickshell.execDetached([Config.platformDir + "/focus-window", String(agent.windowPid)])
    root.close()
  }

  function replyAgent(agent, text) {
    var body = String(text || "").trim()
    if (!agent || body === "") return
    if (!AgentSources.reply(agent, body)) return
    root.close()
  }

  function interruptAgent(agent) {
    if (!agent) return
    if (!AgentSources.interrupt(agent)) return
    root.close()
  }

  function setHovered(value) {
    root.hovered = value
    if (value) {
      root.dismissed = false
      closeTimer.stop()
      if (root.openMode === "hover" && !root.open && !root.pinned) openTimer.restart()
    } else {
      openTimer.stop()
      root.dismissed = false
      if (root.openMode === "hover" && root.open && !root.pinned && !root.sideHovered && root.extension === "" && !root.notifMode) closeTimer.restart()
    }
  }

  onSideHoveredChanged: {
    if (root.sideHovered) {
      closeTimer.stop()
      openTimer.stop()
      root.dismissed = false
    } else if (root.openMode === "hover" && root.open && !root.pinned && !root.hovered && root.extension === "" && !root.notifMode) {
      closeTimer.restart()
    }
  }

  onPinnedChanged: {
    if (root.pinned) {
      root.dismissed = false
      openTimer.stop()
      closeTimer.stop()
      root.open = true
      root.nowMs = Date.now()
    } else if (root.openMode === "hover" && !root.hovered && !root.sideHovered && root.extension === "" && !root.notifMode) {
      root.open = false
    }
  }

  onOpenChanged: {
    root.nowMs = Date.now()
    root.popupAtOpen = root.ui ? root.ui.popup : ""
    if (!root.open) {
      root.extension = ""
      root.moreOpen = false
      root.searchOpen = false
      root.searchText = ""
    } else {
      AgentSources.refresh()
      if (root.page === "nightlight" && !nightLightRead.running) nightLightRead.running = true
    }
  }

  onPageChanged: if (root.open && root.page === "nightlight" && !nightLightRead.running) {
    nightLightRead.running = true
  }

  // If a popup opens while the Island is expanded (for example from a bar
  // widget), fold the Island away so the popup is not covered by the panel.
  Timer {
    interval: 120
    repeat: true
    running: root.open && !!root.ui
    onTriggered: {
      var current = root.ui ? root.ui.popup : ""
      if (current !== "" && current !== root.popupAtOpen) root.close()
    }
  }

  Timer {
    id: openTimer
    interval: Config.value(root.cfg, "openDelay", 120)
    onTriggered: if (!root.dismissed) root.open = true
  }

  Timer {
    id: closeTimer
    interval: Config.value(root.cfg, "closeDelay", 180)
    onTriggered: if (!root.pinned && !root.hovered && !root.sideHovered && root.extension === "" && !root.notifMode) root.open = false
  }

  Timer {
    id: notifPopupTimer
    interval: Config.value(root.cfg, "notifyPopupDuration", 5000)
    onTriggered: root.hideNotifPopup(false)
  }

  // Caffeine: inhibit idle on the always-alive Island surface, so it keeps
  // working after the Island collapses.
  IdleInhibitor {
    enabled: root.caffeine
    window: overlay
  }

  Process {
    id: nightLightRead
    command: [Config.platformDir + "/night-light"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          root.nightLightAvailable = !!data.available
          root.nightLight = !!data.enabled
          root.nightLightTemperature = Number(data.temperature) || 4000
        } catch (e) {}
      }
    }
  }

  Process {
    id: nightLightWrite
    command: []
  }

  Timer {
    id: nightLightDebounce
    interval: 120
    onTriggered: root.applyNightLight()
  }

  Timer {
    id: captureTimer
    interval: 300
    onTriggered: if (root.captureAction !== "") {
      Quickshell.execDetached([Config.platformDir + "/action", "run", root.captureAction])
    }
  }

  Timer {
    interval: 500
    repeat: true
    running: root.finishedBadges.length > 0
    onTriggered: {
      var cutoff = Date.now() - root.badgeDuration
      var kept = root.finishedBadges.filter(function(b) { return b.at >= cutoff })
      if (kept.length !== root.finishedBadges.length) root.finishedBadges = kept
    }
  }

  readonly property int notifCount: root.notifier ? (root.notifier.count || 0) : 0
  onNotifCountChanged: {
    var incoming = root.notifCount > root.lastNotifCount
    root.lastNotifCount = root.notifCount
    if (!root.notifReady || !incoming || !Features.isInstalled("notchNotifications")) return
    if (root.notifier && root.notifier.dnd) return
    var items = root.notifier && root.notifier.items ? root.notifier.items : []
    if (items.length > 0) root.showNotif(items[0])
  }

  Timer {
    id: notifReadyTimer
    interval: 700
    onTriggered: {
      root.lastNotifCount = root.notifCount
      root.notifReady = true
    }
  }

  TextMetrics {
    id: titleMetrics
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 10
    text: root.trackTitle
  }

  TextMetrics {
    id: timerMetrics
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 10
    text: root.timerText
  }

  TextMetrics {
    id: readoutMetrics
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 10
    text: MonitorAlerts.readoutText
  }

  TextMetrics {
    id: micMetrics
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 10
    text: "mic off"
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Connections {
    target: AgentSources
    function onAgentsChanged() {
      root.detectEvents(root.lastAgents, AgentSources.agents)
      root.lastAgents = AgentSources.agents
      root.nowMs = Date.now()
    }
  }

  Timer {
    id: tickTimer
    interval: 1000
    repeat: true
    running: root.open || root.hasLive
    onTriggered: root.nowMs = Date.now()
  }

  PanelWindow {
    id: overlay
    screen: root.targetScreen
    anchors.top: true
    anchors.left: true
    anchors.right: true
    implicitHeight: root.maxPanelHeight + 120
    color: "transparent"
    focusable: root.open && root.pinned
    exclusionMode: ExclusionMode.Ignore
    // Same layer as the bar: the expanded panel is part of the bar, below
    // popups, menus and notifications instead of floating over everything.
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: root.open && root.pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
      id: maskArea
      readonly property bool expanded: root.reveal > 0.45
      x: expanded ? Math.round((overlay.width - root.panelWidth) / 2) - 64 : Math.round(islandRoot.x)
      y: expanded ? (root.attachTop ? 0 : 4) : Math.round(islandRoot.y)
      width: expanded ? root.panelWidth + 128 : Math.round(islandRoot.width)
      height: expanded ? Math.round(root.panelHeight) + (root.attachTop ? 68 : 64) : Math.round(islandRoot.height)
      radius: expanded ? (root.attachTop ? 0 : root.cornerRadius) : root.pillRadius
    }

    component SideCircle: Rectangle {
      id: sc
      property string glyph: ""
      signal triggered()
      readonly property bool hovered: scMouse.containsMouse
      width: 38
      height: 38
      radius: 19
      color: sc.hovered ? Config.color("surface", "#2c2c2e") : Config.color("islandBackground", "#0d0d0f")
      border.width: 1
      border.color: sc.hovered ? Config.color("islandHairlineStrong", "#33ffffff") : Config.color("border", "#2c2c2e")
      Behavior on color { ColorAnimation { duration: 120 } }

      Glyph {
        anchors.centerIn: parent
        text: sc.glyph
        color: sc.hovered ? Config.color("foreground", "#f5f5f7") : Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 16
      }

      MouseArea {
        id: scMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sc.triggered()
      }
    }

    SideCircle {
      id: leftTopBtn
      x: Math.round((overlay.width - root.panelWidth) / 2 - width - 12)
      y: (root.attachTop ? 6 : 10) + Math.max(10, Math.round(root.panelHeight * 0.22))
      visible: root.reveal > 0.55 && root.open && root.sideButtons && !root.notifMode
      opacity: Math.max(0, Math.min(1, (root.reveal - 0.55) / 0.35))
      glyph: root.targetGlyph(root.leftTopTarget)
      onTriggered: root.openTarget(root.leftTopTarget)
    }

    SideCircle {
      id: leftBottomBtn
      x: leftTopBtn.x
      y: leftTopBtn.y + leftTopBtn.height + 8
      visible: leftTopBtn.visible
      opacity: leftTopBtn.opacity
      glyph: root.targetGlyph(root.leftBottomTarget)
      onTriggered: root.openTarget(root.leftBottomTarget)
    }

    SideCircle {
      id: rightTopBtn
      x: Math.round((overlay.width + root.panelWidth) / 2 + 12)
      y: leftTopBtn.y
      visible: leftTopBtn.visible
      opacity: leftTopBtn.opacity
      glyph: root.targetGlyph(root.rightTopTarget)
      onTriggered: root.openTarget(root.rightTopTarget)
    }

    SideCircle {
      id: rightBottomBtn
      x: rightTopBtn.x
      y: leftTopBtn.y + leftTopBtn.height + 8
      visible: leftTopBtn.visible
      opacity: leftTopBtn.opacity
      glyph: root.targetGlyph(root.rightBottomTarget)
      onTriggered: root.openTarget(root.rightBottomTarget)
    }

    SideCircle {
      id: bottomMusicBtn
      x: Math.round((overlay.width - width) / 2)
      y: (root.attachTop ? 0 : 10) + root.panelHeight + 10
      visible: leftTopBtn.visible && root.musicButton
      opacity: leftTopBtn.opacity
      glyph: root.targetGlyph(root.bottomTarget)
      onTriggered: root.openTarget(root.bottomTarget)
    }

    Item {
      id: islandRoot
      x: Math.round(root.mix(root.compactX, root.expandedX, root.reveal))
      y: root.islandY
      width: root.islandWidth
      height: root.islandHeight
      // The outward spectrum lives outside the silhouette, so let it breathe
      // while compact; the open panel keeps its own clipping.
      clip: !root.musicBorderOuter
      focus: root.open && root.pinned

      Component.onCompleted: maskArea.changed()
      onXChanged: maskArea.changed()
      onYChanged: maskArea.changed()
      onWidthChanged: maskArea.changed()
      onHeightChanged: maskArea.changed()

      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          if (root.moreOpen) root.moreOpen = false
          else if (root.extension !== "" || root.page !== "home") root.goBack()
          else root.close()
          event.accepted = true
          return
        }
        if (!root.home) return
        switch (event.key) {
        case Qt.Key_Left: gallery.move(-1, 0); event.accepted = true; break
        case Qt.Key_Right: gallery.move(1, 0); event.accepted = true; break
        case Qt.Key_Up: gallery.move(0, -1); event.accepted = true; break
        case Qt.Key_Down: gallery.move(0, 1); event.accepted = true; break
        case Qt.Key_Return:
        case Qt.Key_Enter: gallery.openSelected(); event.accepted = true; break
        }
      }

      HoverHandler {
        id: hover
        onHoveredChanged: root.setHovered(hover.hovered)
      }

      WheelHandler {
        id: pillWheel
        enabled: Features.isInstalled("notchGestures") && !root.open
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        acceptedModifiers: Qt.NoModifier
        onWheel: function(event) {
          if (Math.abs(event.angleDelta.x) > Math.abs(event.angleDelta.y)) {
            if (root.activePlayer) {
              if (event.angleDelta.x > 0 && root.activePlayer.canGoPrevious) root.activePlayer.previous()
              else if (event.angleDelta.x < 0 && root.activePlayer.canGoNext) root.activePlayer.next()
            }
          } else {
            root.dismissed = false
            root.open = true
            root.nowMs = Date.now()
          }
          event.accepted = true
        }
      }

      NotchShape {
        anchors.fill: parent
        fill: root.shapeFill
        topRadius: root.topCorner
        bottomRadius: root.bottomCorner
        shoulderRadius: root.shoulderCorner
        stroke: root.shapeStroke
        Behavior on stroke { ColorAnimation { duration: 160 } }
      }

      NotchBorder {
        anchors.fill: parent
        visible: root.musicBorder
        tint: root.musicAccent
        levels: AudioLevel.levels
        outer: root.musicVisual === "outer"
        topRadius: root.compactTopCorner
        bottomRadius: root.compactBottomCorner
        shoulder: root.compactShoulder
        flush: root.compactY === 0
        headroom: root.islandY
      }

      MouseArea {
        id: backgroundClick
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: root.open ? Qt.ArrowCursor : Qt.PointingHandCursor
        onClicked: {
          if (root.moreOpen) root.moreOpen = false
          else if (!root.open) root.togglePin()
        }
      }

      // ----- Compact pill: clock in the middle, music or badges in the wings -----
      Item {
        id: compactContent
        x: root.shoulderCorner
        y: 0
        width: parent.width - 2 * root.shoulderCorner
        height: root.compactHeight
        opacity: root.compactOpacity
        visible: opacity > 0.01

        // Art-cover / plain-badge layout: clock stays centered.
        Row {
          visible: !root.titleMode
          anchors.fill: parent
          spacing: 0

          // Left wing: album artwork while music plays.
          Item {
            width: root.leftWingWidth
            height: parent.height
            clip: true

            Rectangle {
              visible: root.showMusic && !root.titleMode
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              width: 18
              height: 18
              radius: 6
              color: Config.color("islandTile", "#0dffffff")
              border.width: 1
              border.color: Config.color("islandHairlineStrong", "#33ffffff")
              clip: true

              SequentialAnimation on scale {
                running: root.showMusic && !root.titleMode && root.reveal < 0.4
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 1.04; duration: 1100; easing.type: Easing.InOutSine }
                NumberAnimation { from: 1.04; to: 1.0; duration: 1100; easing.type: Easing.InOutSine }
              }

              Glyph {
                anchors.centerIn: parent
                visible: !compactArt.status || compactArt.status !== Image.Ready
                text: "♪"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
              }

              Image {
                id: compactArt
                anchors.fill: parent
                source: root.showMusic && !root.titleMode ? root.nowArt : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize.width: 36
                sourceSize.height: 36
              }
            }

            Mascot {
              visible: root.showMascot && !root.showMusic
              anchors.left: parent.left
              anchors.leftMargin: 11
              anchors.verticalCenter: parent.verticalCenter
              size: 18
            }
          }

          Item {
            width: root.clockZone
            height: parent.height

            Text {
              id: clockText
              anchors.centerIn: parent
              text: Qt.formatDateTime(clock.date, Config.value(root.cfg, "format", "HH:mm"))
              color: Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 12)
            }
          }

          // Right wing: all badges + equalizer bars while playing.
          Item {
            width: root.rightWingWidth
            height: parent.height
            clip: true

            Row {
              visible: root.hasBadges || root.showMusic || root.showTimer || root.watchAlert || root.micMuted
                || root.monitorAlert || root.monitorReadout
              anchors.right: parent.right
              anchors.rightMargin: 9
              anchors.verticalCenter: parent.verticalCenter
              spacing: 5

              Text {
                visible: root.monitorReadout
                anchors.verticalCenter: parent.verticalCenter
                text: MonitorAlerts.readoutText
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Text {
                visible: root.showTimer
                anchors.verticalCenter: parent.verticalCenter
                text: root.timerText
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Glyph {
                visible: root.watchAlert
                anchors.verticalCenter: parent.verticalCenter
                text: "◉"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Text {
                visible: root.micMuted
                anchors.verticalCenter: parent.verticalCenter
                text: "mic off"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Glyph {
                visible: root.monitorAlert
                anchors.verticalCenter: parent.verticalCenter
                text: "▲"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Row {
                visible: root.hasBadges
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                AgentGradientBadge {
                  visible: root.badgeStyle === "gradient"
                  colors: root.badgeColors
                  size: 12
                  breathing: root.badgeBreathing
                  attention: root.badgeAttention
                }

                Repeater {
                  model: root.badgeStyle === "multi" ? root.shownBadges : []

                  AgentBadge {
                    required property var modelData
                    required property int index
                    agentId: modelData.id
                    agentName: modelData.name
                    colorHex: modelData.color || ""
                    size: 10
                    breathing: modelData.status === "working" || modelData.status === "running"
                    attention: modelData.status === "attention"
                    juggling: root.badgeStyle === "multi" && root.badgeAgents.length > 1
                    juggleIndex: index
                  }
                }

                Text {
                  visible: root.badgeStyle === "multi" && root.extraBadges > 0
                  anchors.verticalCenter: parent.verticalCenter
                  text: "+" + root.extraBadges
                  color: Config.color("muted", "#9a9a9a")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                }
              }

              EqBars {
                visible: root.showMusic && !root.musicBorderMode
                anchors.verticalCenter: parent.verticalCenter
                style: root.musicVisual
                level: AudioLevel.level
                levels: AudioLevel.levels
                wave: AudioLevel.wave
                tint: root.musicAccent
                tint2: root.musicAccent2
              }
            }
          }
        }

        // Song-name layout: a balanced, centered media pill with a static
        // ellipsized title and a left-to-right accent shine sweep while playing.
        Row {
          visible: root.titleMode
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          spacing: 5

          Item {
            width: 10
            height: parent.height

            Glyph {
              anchors.centerIn: parent
              text: "♪"
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 11

              SequentialAnimation on opacity {
                running: root.titleMode && root.nowPlaying
                loops: Animation.Infinite
                NumberAnimation { from: 1.0; to: 0.45; duration: 750; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.45; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
              }
            }
          }

          Item {
            id: titleBox
            width: root.titleTextWidth
            height: parent.height
            clip: true

            Text {
              id: titleBase
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width
              text: root.trackTitle
              elide: Text.ElideRight
              color: Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
            }

            Rectangle {
              id: shineClip
              x: -28
              y: 0
              width: 28
              height: parent.height
              color: "transparent"
              clip: true
              visible: root.nowPlaying

              Text {
                x: -shineClip.x
                anchors.verticalCenter: parent.verticalCenter
                width: titleBox.width
                text: root.trackTitle
                elide: Text.ElideRight
                color: root.musicAccent
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              SequentialAnimation on x {
                running: root.nowPlaying
                loops: Animation.Infinite
                NumberAnimation {
                  from: -shineClip.width
                  to: titleBox.width
                  duration: Math.max(1500, titleBox.width * 14)
                  easing.type: Easing.InOutSine
                }
                PauseAnimation { duration: 550 }
              }
            }
          }

          Text {
            id: titleClock
            width: root.titleClockWidth
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDateTime(clock.date, Config.value(root.cfg, "format", "HH:mm"))
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            anchors.verticalCenter: parent.verticalCenter
          }

          Text {
            visible: root.showTimer
            anchors.verticalCenter: parent.verticalCenter
            text: root.timerText
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }

          Glyph {
            visible: root.watchAlert
            anchors.verticalCenter: parent.verticalCenter
            text: "◉"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }

          Text {
            visible: root.micMuted
            anchors.verticalCenter: parent.verticalCenter
            text: "mic off"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }

          Glyph {
            visible: root.monitorAlert
            anchors.verticalCenter: parent.verticalCenter
            text: "▲"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }

          Row {
            visible: root.hasBadges
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            AgentGradientBadge {
              visible: root.badgeStyle === "gradient"
              colors: root.badgeColors
              size: 12
              breathing: root.badgeBreathing
              attention: root.badgeAttention
            }

            Repeater {
              model: root.badgeStyle === "multi" ? root.shownBadges : []

              AgentBadge {
                required property var modelData
                required property int index
                agentId: modelData.id
                agentName: modelData.name
                colorHex: modelData.color || ""
                size: 10
                breathing: modelData.status === "working" || modelData.status === "running"
                attention: modelData.status === "attention"
                juggling: root.badgeStyle === "multi" && root.badgeAgents.length > 1
                juggleIndex: index
              }
            }

            Text {
              visible: root.badgeStyle === "multi" && root.extraBadges > 0
              anchors.verticalCenter: parent.verticalCenter
              text: "+" + root.extraBadges
              color: Config.color("muted", "#9a9a9a")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }
          }

          EqBars {
            visible: root.showMusic && !root.musicBorderMode
            anchors.verticalCenter: parent.verticalCenter
            style: root.musicVisual
            level: AudioLevel.level
            levels: AudioLevel.levels
            wave: AudioLevel.wave
            tint: root.musicAccent
            tint2: root.musicAccent2
          }
        }
      }

      // ----- Expanded panel: tabs, page body -----
      Item {
        id: expandedContent
        x: (parent.width - root.panelWidth) / 2
        y: 0
        width: root.panelWidth
        height: root.islandHeight
        opacity: root.expandedOpacity
        visible: opacity > 0.01 && !root.notifMode

        Item {
          id: header
          z: 1
          x: root.pagePad
          y: root.headerTop
          width: root.panelWidth - root.pagePad * 2
          height: root.headerHeight

          WheelHandler {
            enabled: Features.isInstalled("notchGestures") && root.open
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            acceptedModifiers: Qt.NoModifier
            onWheel: function(event) {
              if (event.angleDelta.y > 0) {
                if (root.pinned) root.togglePin()
                else root.close()
                event.accepted = true
              }
            }
          }

          RowLayout {
            anchors.fill: parent
            spacing: 6

            Rectangle {
              id: backButton
              Layout.preferredWidth: 28
              Layout.preferredHeight: 28
              visible: !root.home
              radius: 14
              color: backMouse.containsMouse
                ? Config.color("buttonHover", "#48484a")
                : Config.color("surface", "#1c1c1e")
              Behavior on color { ColorAnimation { duration: 120 } }

              Glyph {
                anchors.centerIn: parent
                text: "‹"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 18
              }

              MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.goBack()
              }
            }

            // Search: an icon that grows into a field on the gallery.
            Rectangle {
              id: searchBox
              visible: root.home
              Layout.preferredWidth: root.searchOpen ? 190 : 28
              Layout.preferredHeight: 28
              radius: 14
              color: root.searchOpen
                ? Config.color("surface", "#2c2c2e")
                : (searchMouse.containsMouse ? Config.color("buttonHover", "#48484a") : "transparent")
              border.width: root.searchOpen ? 1 : 0
              border.color: Config.color("border", "#3a3a3c")
              Behavior on color { ColorAnimation { duration: 140 } }
              Behavior on Layout.preferredWidth { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

              Glyph {
                visible: !root.searchOpen
                anchors.centerIn: parent
                text: "󰍉"
                color: searchMouse.containsMouse
                  ? Config.color("foreground", "#f5f5f7")
                  : Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 14
              }

              TextInput {
                id: searchField
                visible: root.searchOpen
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: Config.color("foreground", "#f5f5f7")
                selectionColor: Config.color("accent", "#4c8dff")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 11
                clip: true
                onTextChanged: root.searchText = text
                Keys.onReturnPressed: gallery.openSelected()
                Keys.onEscapePressed: {
                  root.searchOpen = false
                  root.searchText = ""
                  root.forceActiveFocus()
                }
              }

              MouseArea {
                id: searchMouse
                anchors.fill: parent
                enabled: !root.searchOpen
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  root.searchOpen = true
                  searchField.forceActiveFocus()
                }
              }
            }

            Text {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              visible: !root.home
              text: root.sectionTitle
              elide: Text.ElideRight
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 15
              font.weight: Font.DemiBold
            }

            Item { Layout.fillWidth: true; visible: root.home }

            Rectangle {
              id: pinButton
              readonly property color pinAccentColor: Config.color("accent", "#4c8dff")
              Layout.preferredWidth: pinLabel.implicitWidth + 16
              Layout.preferredHeight: 26
              visible: root.pinned
              radius: 13
              color: Qt.rgba(pinAccentColor.r, pinAccentColor.g, pinAccentColor.b, 0.18)
              Behavior on color { ColorAnimation { duration: 140 } }

              Text {
                id: pinLabel
                anchors.centerIn: parent
                text: "Pinned"
                color: Config.color("accent", "#4c8dff")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              MouseArea {
                id: pinMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.togglePin()
              }
            }

            Rectangle {
              id: moreButton
              Layout.preferredWidth: 28
              Layout.preferredHeight: 28
              radius: 14
              color: root.moreOpen || moreMouse.containsMouse
                ? Config.color("buttonHover", "#48484a")
                : "transparent"
              Behavior on color { ColorAnimation { duration: 140 } }

              Glyph {
                anchors.centerIn: parent
                text: "⋯"
                color: root.moreOpen || moreMouse.containsMouse
                  ? Config.color("foreground", "#f5f5f7")
                  : Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 16
              }

              MouseArea {
                id: moreMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.moreOpen = !root.moreOpen
              }
            }
          }
        }

        Item {
          id: body
          x: root.pagePad
          y: root.pageTop
          width: root.panelWidth - root.pagePad * 2
          height: root.pageHeight

          // ----- Gallery: module tiles, the expanded Island's home -----
          Gallery {
            id: gallery
            anchors.fill: parent
            visible: root.home
            sections: root.gallerySections
            columns: root.tileColumns
            favorites: root.favorites
            listMode: root.tileListMode
            query: root.searchText
            onOpen: function(id) { root.openTile(id) }
          }

          // ----- Agents (only loads while its Feature is installed) -----
          Loader {
            id: agentsLoader
            anchors.fill: parent
            active: Features.isInstalled("notchAgents")
            visible: active && root.extension === "" && root.page === "agents"
            sourceComponent: agentsComponent
          }

          // ----- Music -----
          MusicPage {
            anchors.fill: parent
            visible: root.extension === "" && root.page === "music"
            player: root.activePlayer
          }

          // ----- Timer -----
          Loader {
            id: timerLoader
            anchors.fill: parent
            active: Features.isInstalled("notchTimer")
            visible: active && root.extension === "" && root.page === "timer"
            sourceComponent: timerComponent
          }

          // ----- Notifications -----
          Loader {
            id: notificationsLoader
            anchors.fill: parent
            active: Features.isInstalled("notchNotifications")
            visible: active && root.extension === "" && root.page === "notifications"
            sourceComponent: notificationsComponent
          }

          // ----- Calendar -----
          Loader {
            id: calendarLoader
            anchors.fill: parent
            active: Features.isInstalled("notchCalendar")
            visible: active && root.extension === "" && root.page === "calendar"
            sourceComponent: calendarComponent
          }

          // ----- Sound (mixer, outputs, microphone) -----
          Loader {
            id: mixerLoader
            anchors.fill: parent
            active: Features.isInstalled("mixer") || Features.isInstalled("soundOutputSwitcher")
              || Features.isInstalled("audioPriority") || Features.isInstalled("micMute")
            visible: active && root.extension === "" && root.page === "mixer"
            sourceComponent: mixerComponent
          }

          // ----- Toggles -----
          Loader {
            id: togglesLoader
            anchors.fill: parent
            active: Features.isInstalled("quickToggles")
            visible: active && root.extension === "" && root.page === "toggles"
            sourceComponent: togglesComponent
          }

          // ----- Tools: live widgets hosted by the Island -----
          ToolsPage {
            id: toolsPage
            anchors.fill: parent
            visible: root.extension === "" && root.page === "tools"
            active: root.open && root.extension === "" && root.page === "tools"
            widgets: root.islandWidgets
            ui: root.ui
            notifier: root.notifier
            onOpenWidget: function(id) { root.extension = id }
          }

          // ----- Island settings (badges, alerts, widgets shown in island) -----
          SettingsPage {
            id: settingsPage
            anchors.fill: parent
            visible: root.extension === "" && root.page === "settings"
            widgets: root.islandWidgets
            ui: root.ui
            notifier: root.notifier
          }

          // ----- Third-party / user module page -----
          Loader {
            id: moduleLoader
            anchors.fill: parent
            active: root.extension === "" && root.page === "module" && root.activeModule !== ""
            visible: active
            sourceComponent: moduleComponent
          }

          // ----- Embedded widget content (former popup) as an Island page -----
          ExtensionPage {
            id: extensionPage
            anchors.fill: parent
            visible: root.extension !== ""
            widgetId: root.extension
            availableHeight: Math.max(140, root.maxPanelHeight - root.chromeHeight)
            ui: root.ui
            notifier: root.notifier
            onPanelClosed: {
              root.goBack()
              if (!root.pinned && !root.hovered) root.close()
            }
          }

          Component {
            id: moduleComponent
            ModulePage {
              anchors.fill: parent
              moduleId: root.activeModuleData ? String(root.activeModuleData.id || "") : root.activeModule
              entry: root.activeModuleData ? String(root.activeModuleData.module || "") : ""
              moduleConfig: root.activeModuleConfig
              ui: root.ui
              notifier: root.notifier
              availableHeight: Math.max(140, root.maxPanelHeight - root.chromeHeight)
            }
          }

          Component {
            id: agentsComponent
            AgentsPage {
              anchors.fill: parent
              agents: root.agents
              nowMs: root.nowMs
              cardHeight: root.cardHeight
              cardGap: root.cardGap
              emptyHeight: root.emptyHeight
              onActivated: function(agent) { root.focusAgent(agent) }
              onReplyRequested: function(agent, text) { root.replyAgent(agent, text) }
              onInterruptRequested: function(agent) { root.interruptAgent(agent) }
              onPinRequested: {
                if (root.ui) root.ui.islandPinned = true
                else root.open = true
              }
            }
          }

          Component {
            id: timerComponent
            TimerPage {
              anchors.fill: parent
            }
          }

          Component {
            id: notificationsComponent
            NotificationsPage {
              anchors.fill: parent
              notifier: root.notifier
            }
          }

          Component {
            id: calendarComponent
            CalendarPage {
              anchors.fill: parent
            }
          }

          Component {
            id: mixerComponent
            MixerPage {
              anchors.fill: parent
            }
          }

          Component {
            id: togglesComponent
            TogglesPage {
              anchors.fill: parent
            }
          }

        }
      }

      NotificationToast {
        z: 5
        visible: root.notifMode
        x: (parent.width - root.panelWidth) / 2
        y: 0
        width: root.panelWidth
        height: root.notifPanelHeight
        notification: root.notifData || ({})
        onOpened: root.openNotificationsFromToast()
        onDismissed: root.hideNotifPopup(false)
      }

      // Header menu: pin, settings and close without crowding the header.
      Rectangle {
        id: moreMenu
        visible: root.moreOpen
        z: 20
        x: islandRoot.width - root.pagePad - width
        y: root.headerTop + root.headerHeight + 6
        width: 150
        height: moreColumn.implicitHeight + 10
        radius: 12
        color: Config.color("islandBackground", "#101010")
        border.width: 1
        border.color: Config.color("islandHairlineStrong", "#40ffffff")

        Column {
          id: moreColumn
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 5
          spacing: 1

          Repeater {
            model: [
              { label: root.pinned ? "unpin" : "pin", action: "pin" },
              { label: "features", action: "features" },
              { label: "settings", action: "settings" },
              { label: "close", action: "close" }
            ]

            Rectangle {
              required property var modelData
              width: moreColumn.width
              height: 26
              radius: 7
              color: rowMouse.containsMouse
                ? Config.color("islandSurfaceHover", "#1affffff")
                : "transparent"
              Behavior on color { ColorAnimation { duration: 120 } }

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: parent.modelData.label
                color: Config.color("foreground", "#ffffff")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  var action = rowMouse.parent.modelData.action
                  root.moreOpen = false
                  if (action === "pin") root.togglePin()
                  else if (action === "features") {
                    if (root.ui) root.ui.settingsOpen = true
                  }
                  else if (action === "settings") root.page = "settings"
                  else root.close()
                }
              }
            }
          }
        }
      }
    }
  }
}
