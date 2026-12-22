import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "pages.js" as Pages

// The Command Bar: one field that finds installed Island pages, shell commands
// and desktop applications. Enter runs the selected result, Esc closes.
PanelWindow {
  id: window

  property var ui
  property string query: ""
  property int selected: 0
  property var results: []
  property var fileResults: []
  property var windowResults: []
  property var scriptResults: []
  property var snippetEntries: []
  property var fxResult: null
  property string fxQuery: ""

  readonly property var pages: Pages.list
  readonly property var emojis: [
    { keys: "fire hot", char: "🔥" }, { keys: "smile happy", char: "😄" },
    { keys: "heart love", char: "❤️" }, { keys: "thumbsup yes ok", char: "👍" },
    { keys: "thumbsdown no", char: "👎" }, { keys: "check done", char: "✅" },
    { keys: "cross wrong", char: "❌" }, { keys: "warning alert", char: "⚠️" },
    { keys: "star favourite", char: "⭐" }, { keys: "rocket launch", char: "🚀" },
    { keys: "party celebrate", char: "🎉" }, { keys: "idea bulb", char: "💡" },
    { keys: "coffee break", char: "☕" }, { keys: "music note", char: "🎵" },
    { keys: "note write", char: "📝" }, { keys: "folder dir", char: "📁" },
    { keys: "file doc", char: "📄" }, { keys: "lock secure", char: "🔒" },
    { keys: "key secret", char: "🔑" }, { keys: "search find", char: "🔍" },
    { keys: "clock time", char: "⏰" }, { keys: "sun day", char: "☀️" },
    { keys: "moon night", char: "🌙" }, { keys: "cloud sky", char: "☁️" },
    { keys: "rain wet", char: "🌧️" }, { keys: "snow cold", char: "❄️" },
    { keys: "wave hello", char: "👋" }, { keys: "eyes look", char: "👀" },
    { keys: "brain think", char: "🧠" }, { keys: "robot bot", char: "🤖" },
    { keys: "cat kitten", char: "🐱" }, { keys: "dog puppy", char: "🐶" },
    { keys: "pizza food", char: "🍕" }, { keys: "beer drink", char: "🍺" },
    { keys: "guitar music", char: "🎸" }, { keys: "code dev", char: "💻" },
    { keys: "bug error", char: "🐛" }, { keys: "sparkles magic", char: "✨" },
    { keys: "shrug maybe", char: "🤷" }
  ]

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(620, (window.targetScreen ? window.targetScreen.width : 1920) - 80)
  readonly property int boxH: Math.min(440, (window.targetScreen ? window.targetScreen.height : 1080) - 110)
  screen: window.targetScreen
  anchors.top: true
  anchors.left: true
  margins.top: Math.max(24, Math.round(((window.targetScreen ? window.targetScreen.height : 1080) - window.boxH) * 0.22))
  margins.left: Math.max(20, Math.round(((window.targetScreen ? window.targetScreen.width : 1920) - window.boxW) / 2))
  implicitWidth: window.boxW
  implicitHeight: window.boxH
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.commandOpen : false

  onVisibleChanged: {
    if (window.visible) {
      window.query = ""
      window.selected = 0
      window.fileResults = []
      window.windowResults = []
      window.fxResult = null
      window.fxQuery = ""
      field.text = ""
      snippetsFile.reload()
      if (!scriptsProc.running) scriptsProc.running = true
      window.rebuild()
      field.forceActiveFocus()
    } else if (window.ui) {
      window.ui.commandOpen = false
    }
  }

  onFileResultsChanged: window.rebuild()
  onWindowResultsChanged: window.rebuild()
  onSnippetEntriesChanged: window.rebuild()
  onScriptResultsChanged: window.rebuild()

  function closeWindow() {
    if (window.ui) window.ui.commandOpen = false
  }

  function pageAvailable(page) {
    for (var i = 0; i < page.features.length; i++) {
      if (Features.isInstalled(page.features[i])) return true
    }
    return false
  }

  function calc(input) {
    var tokens = String(input).match(/\d+(?:\.\d+)?|[()+\-*/%]/g)
    if (!tokens) return null
    var pos = 0
    function peek() { return tokens[pos] }
    function next() { return tokens[pos++] }
    function parseExpr() {
      var value = parseTerm()
      while (peek() === "+" || peek() === "-") {
        var op = next()
        var right = parseTerm()
        value = op === "+" ? value + right : value - right
      }
      return value
    }
    function parseTerm() {
      var value = parseFactor()
      while (peek() === "*" || peek() === "/" || peek() === "%") {
        var op = next()
        var right = parseFactor()
        if (op === "*") value *= right
        else if (op === "/") value /= right
        else value %= right
      }
      return value
    }
    function parseFactor() {
      var token = peek()
      if (token === "-") { next(); return -parseFactor() }
      if (token === "+") { next(); return parseFactor() }
      if (token === "(") {
        next()
        var value = parseExpr()
        if (next() !== ")") throw new Error("paren")
        return value
      }
      var number = parseFloat(next())
      if (isNaN(number)) throw new Error("number")
      return number
    }
    try {
      var result = parseExpr()
      if (pos !== tokens.length || !isFinite(result)) return null
      return result
    } catch (e) {
      return null
    }
  }

  function fuzzyScore(text, q) {
    var value = String(text || "").toLowerCase()
    if (q === "") return 0
    if (value === q) return 120
    if (value.indexOf(q) === 0) return 100
    var at = value.indexOf(q)
    if (at >= 0) return 80 - Math.min(40, at)
    var pos = 0
    var gaps = 0
    for (var i = 0; i < q.length; i++) {
      var found = value.indexOf(q[i], pos)
      if (found < 0) return 0
      gaps += found - pos
      pos = found + 1
    }
    return 40 - Math.min(30, gaps)
  }

  function convertUnits(input) {
    var match = /^(-?\d+(?:\.\d+)?)\s*([a-z°]+)\s*(?:to|in|->|→)\s*([a-z°]+)$/i.exec(String(input || "").trim())
    if (!match) return null
    var amount = parseFloat(match[1])
    var from = match[2].toLowerCase().replace("°", "")
    var to = match[3].toLowerCase().replace("°", "")
    var temp = {
      c: "c", celsius: "c", f: "f", fahrenheit: "f", k: "k", kelvin: "k"
    }
    if (temp[from] && temp[to]) {
      var a = temp[from], b = temp[to]
      var celsius = a === "c" ? amount : (a === "f" ? (amount - 32) * 5 / 9 : amount - 273.15)
      var out = b === "c" ? celsius : (b === "f" ? celsius * 9 / 5 + 32 : celsius + 273.15)
      var label = b === "c" ? "°C" : (b === "f" ? "°F" : "K")
      var text = String(Math.round(out * 100) / 100) + " " + label
      return { title: "= " + text, detail: "temperature conversion · copy to clipboard", value: text }
    }
    var groups = [
      { mm: 0.001, cm: 0.01, m: 1, km: 1000, in: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344 },
      { g: 1, kg: 1000, lb: 453.592, oz: 28.3495, t: 1000000 },
      { b: 1, byte: 1, kb: 1000, mb: 1000000, gb: 1000000000, tb: 1000000000000 },
      { s: 1, sec: 1, ms: 0.001, min: 60, h: 3600, hour: 3600, day: 86400, week: 604800 },
      { ml: 1, l: 1000, cup: 236.588, gal: 3785.41, pt: 473.176 }
    ]
    for (var g = 0; g < groups.length; g++) {
      var map = groups[g]
      if (map[from] !== undefined && map[to] !== undefined) {
        var value = amount * map[from] / map[to]
        var rounded = Math.round(value * 10000) / 10000
        var converted = String(rounded) + " " + match[3]
        return { title: "= " + converted, detail: "unit conversion · copy to clipboard", value: converted }
      }
    }
    return null
  }

  function triggerSearch(raw) {
    var q = String(raw || "").trim()
    if (q.length < 2) {
      window.fileResults = []
      window.windowResults = []
      window.fxResult = null
      return
    }
    if (!filesProc.running) {
      filesProc.command = [Config.platformDir + "/search", "files", q]
      filesProc.running = true
    }
    if (!windowsProc.running && (Features.isInstalled("switcher") || Features.isInstalled("quitApps")
        || Features.isInstalled("windowLayout") || Features.isInstalled("windowMaximizer"))) {
      windowsProc.command = [Config.platformDir + "/search", "windows", q]
      windowsProc.running = true
    }
    var fxMatch = /^(\d+(?:\.\d+)?)\s*([a-z]{3})\s+(?:to|in)\s+([a-z]{3})$/i.exec(q)
    if (fxMatch && !fxProc.running) {
      window.fxResult = null
      window.fxQuery = q.toLowerCase()
      fxProc.command = [Config.platformDir + "/fx", fxMatch[2].toLowerCase(), fxMatch[3].toLowerCase()]
      fxProc.running = true
    }
  }

  function runSearch(raw) { window.triggerSearch(raw) }

  property FileView snippetsFile: FileView {
    path: Config.userDir + "/snippets.json"
    watchChanges: true
    printErrors: false
    onLoaded: window.parseSnippets(text)
    onFileChanged: reload()
    onLoadFailed: window.snippetEntries = []
  }

  function parseSnippets(text) {
    try {
      var data = JSON.parse(text || "{}")
      var triggers = data && data.triggers && typeof data.triggers === "object" ? data.triggers : {}
      var out = []
      for (var key in triggers) out.push({ trigger: String(key), text: String(triggers[key]) })
      window.snippetEntries = out
    } catch (e) {
      window.snippetEntries = []
    }
  }

  property Process filesProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.fileResults = Array.isArray(data.results) ? data.results : []
        } catch (e) { window.fileResults = [] }
      }
    }
  }

  property Process windowsProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.windowResults = Array.isArray(data.results) ? data.results : []
        } catch (e) { window.windowResults = [] }
      }
    }
  }

  property Process scriptsProc: Process {
    command: [Config.platformDir + "/scripts", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.scriptResults = Array.isArray(data.scripts) ? data.scripts : []
        } catch (e) { window.scriptResults = [] }
      }
    }
  }

  property Process fxProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.fxResult = data && data.ok ? data : null
        } catch (e) { window.fxResult = null }
        window.rebuild()
      }
    }
  }

  property Timer searchTimer: Timer {
    interval: 160
    onTriggered: window.triggerSearch(window.query)
  }

  function rebuild() {
    var q = String(window.query || "").trim().toLowerCase()
    var out = []
    function add(item) { if (out.length < 18) out.push(item) }
    function matches(text) { return q === "" || String(text).toLowerCase().indexOf(q) >= 0 }

    if (q !== "" && /^[0-9+\-*/(). %]+$/.test(q) && /[+\-*/%]/.test(q)) {
      var value = window.calc(q)
      if (value !== null) {
        var rounded = Math.round(value * 1e10) / 1e10
        add({ kind: "command", id: "calc", title: "= " + String(rounded), detail: "copy result to clipboard", value: String(rounded) })
      }
    }

    var conversion = window.convertUnits(q)
    if (conversion !== null) {
      add({ kind: "calc", id: "unit", title: conversion.title, detail: conversion.detail,
            value: conversion.value })
    }
    if (window.fxResult && window.fxResult.ok && window.fxQuery === q) {
      var fxAmount = parseFloat(q)
      var fxValue = Math.round(fxAmount * Number(window.fxResult.rate) * 100) / 100
      var fxText = String(fxValue) + " " + String(window.fxResult.to).toUpperCase()
      add({ kind: "fx", id: "fx", title: "= " + fxText,
            detail: "currency · 1 " + String(window.fxResult.from).toUpperCase()
              + " = " + window.fxResult.rate + " " + String(window.fxResult.to).toUpperCase(),
            value: fxText })
    }

    if (matches("feature hub") || matches("settings")) {
      add({ kind: "command", id: "hub", title: "Feature hub", detail: "install and remove Features" })
    }
    if (matches("toggle island") || matches("island")) {
      add({ kind: "command", id: "island", title: "Toggle Island", detail: "open or close the panel" })
    }
    if (Features.isInstalled("cleaningMode") && matches("cleaning mode")) {
      add({ kind: "command", id: "cleaning", title: "Cleaning mode", detail: "lock keyboard and screen" })
    }
    if (Features.isInstalled("scratchpad") && matches("scratchpad")) {
      add({ kind: "command", id: "scratchpad", title: "Scratchpad", detail: "quick notes window" })
    }
    if (Features.isInstalled("quickLauncher") && matches("quick launcher")) {
      add({ kind: "command", id: "quick", title: "Quick launcher", detail: "floating palette" })
    }
    if (Features.isInstalled("radialMenu") && matches("radial menu")) {
      add({ kind: "command", id: "radial", title: "Radial menu", detail: "wheel around the pointer" })
    }
    if (Features.isInstalled("switcher") && Config.hyprland && matches("switch windows")) {
      add({ kind: "command", id: "switcher", title: "Switch windows", detail: "searchable window list" })
    }
    if (Features.isInstalled("windowMaximizer") && Config.hyprland && matches("maximize")) {
      add({ kind: "command", id: "maximize", title: "Maximize window", detail: "maximize or restore the active window" })
    }
    for (var i = 0; i < window.pages.length; i++) {
      var page = window.pages[i]
      if (page.id === "layout" && !Config.hyprland) continue
      if (!window.pageAvailable(page)) continue
      if (!matches(page.title) && !matches("page " + page.id)) continue
      add({ kind: "command", id: "page:" + page.id, title: page.title, detail: "island page" })
    }

    if (q.length >= 2) {
      for (var si = 0; si < window.snippetEntries.length; si++) {
        var snippet = window.snippetEntries[si]
        if (String(snippet.trigger).toLowerCase().indexOf(q) >= 0) {
          add({ kind: "clipboard", id: "snippet:" + snippet.trigger,
                title: snippet.trigger + " → " + String(snippet.text).replace(/\n/g, " ").slice(0, 50),
                detail: "snippet · copy replacement", value: snippet.text })
        }
      }
    }

    if (q.charAt(0) === ":") {
      var needle = q.slice(1)
      for (var ei = 0; ei < window.emojis.length; ei++) {
        var emoji = window.emojis[ei]
        if (needle === "" || emoji.keys.indexOf(needle) >= 0 || emoji.keys.split(" ").some(function(key) {
            return key.indexOf(needle) === 0
          })) {
          add({ kind: "clipboard", id: "emoji:" + emoji.keys, title: emoji.char + " :" + emoji.keys.split(" ")[0],
                detail: "emoji · " + emoji.keys, value: emoji.char })
        }
        if (out.length >= 18) break
      }
    }

    for (var fi = 0; fi < window.fileResults.length && fi < 4; fi++) {
      var file = window.fileResults[fi]
      add({ kind: "file", id: "file:" + file.path, title: String(file.name || file.path),
            detail: "file · " + String(file.path).replace(/^.*\/([^/]+\/[^/]+)$/, "…/$1"), value: file.path })
    }
    for (var wi = 0; wi < window.windowResults.length && wi < 4; wi++) {
      var win = window.windowResults[wi]
      add({ kind: "window", id: "win:" + win.address, title: String(win.title || win.class),
            detail: "window · " + String(win.class) + " · ws " + win.workspace, value: win.address })
    }
    for (var ri = 0; ri < window.scriptResults.length; ri++) {
      var script = window.scriptResults[ri]
      if (!matches(script.name)) continue
      add({ kind: "script", id: "script:" + script.name, title: String(script.name),
            detail: "saved script · run", value: script.name })
    }

    if (q.length >= 2 && Features.isInstalled("clipboardHistory")) {
      var entries = Clipboard.entries || []
      var found = 0
      for (var ci = 0; ci < entries.length && found < 3; ci++) {
        var text = String(entries[ci].text || "")
        if (text.toLowerCase().indexOf(q) >= 0) {
          add({ kind: "clipboard", id: "clip:" + String(entries[ci].id),
                title: text.replace(/\n/g, " ").slice(0, 80), detail: "clipboard", value: text })
          found += 1
        }
      }
    }

    var apps = DesktopEntries.applications && DesktopEntries.applications.values
      ? DesktopEntries.applications.values : []
    if (q !== "") {
      var ranked = []
      for (var j = 0; j < apps.length; j++) {
        var app = apps[j]
        if (!app || !app.name) continue
        var name = String(app.name)
        var score = Math.max(window.fuzzyScore(name, q), window.fuzzyScore(app.id || "", q) - 8)
        if (score > 0) ranked.push({ app: app, name: name, score: score })
      }
      ranked.sort(function(a, b) { return b.score - a.score })
      for (var k = 0; k < ranked.length && k < 8 && out.length < 18; k++) {
        var item = ranked[k]
        add({ kind: "app", id: "app:" + String(item.app.id || item.name), title: item.name,
              detail: "application", command: item.app.command || [], appId: String(item.app.id || "") })
      }
    }
    window.results = out
    window.selected = 0
  }

  function runResult(item) {
    if (!item) return
    if (item.kind === "file") {
      window.closeWindow()
      Quickshell.execDetached(["xdg-open", String(item.value || "")])
      return
    }
    if (item.kind === "window") {
      window.closeWindow()
      Quickshell.execDetached([Config.platformDir + "/windows", "focus", String(item.value || "")])
      return
    }
    if (item.kind === "fx") {
      window.closeWindow()
      Quickshell.clipboardText = String(item.value || "")
      return
    }
    if (item.kind === "script") {
      window.closeWindow()
      Quickshell.execDetached([Config.platformDir + "/scripts", "run", String(item.value || "")])
      return
    }
    if (item.kind === "clipboard") {
      window.closeWindow()
      Quickshell.clipboardText = String(item.value || "")
      return
    }
    if (item.kind === "app") {
      window.closeWindow()
      var command = Config.cleanCommand(item.command || [])
      if (command.length > 0) Quickshell.execDetached(command)
      else if (item.appId !== "") Quickshell.execDetached(["gtk-launch", item.appId])
      return
    }
    window.closeWindow()
    if (item.id === "calc") {
      Quickshell.clipboardText = String(item.value || "")
      return
    }
    if (item.id === "scratchpad") { Config.ipc("auspex", "scratchpad"); return }
    if (item.id === "quick") { Config.ipc("auspex", "quick"); return }
    if (item.id === "radial") { Config.ipc("auspex", "radial"); return }
    if (item.id === "hub") Config.ipc("auspex", "settings")
    else if (item.id === "island") Config.ipc("auspex", "toggle")
    else if (item.id === "cleaning") Config.ipc("auspex", "cleaning")
    else if (item.id === "switcher") Config.ipc("auspex", "switcher")
    else if (item.id === "maximize") Config.ipc("auspex", "maximize")
    else if (String(item.id).indexOf("page:") === 0) Config.ipc("auspex", "page", String(item.id).slice(5))
  }

  function runSelected() {
    if (window.selected >= 0 && window.selected < window.results.length) {
      window.runResult(window.results[window.selected])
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
      height: 38
      radius: 10
      color: Config.color("surface", "#171d21")
      border.width: 1
      border.color: Config.color("border", "#2a3035")

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: "󰍉"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 13
      }

      TextInput {
        id: field
        anchors.left: parent.left
        anchors.leftMargin: 34
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        color: Config.color("foreground", "#e6dfd1")
        selectionColor: Config.color("accent", "#f04a32")
        selectedTextColor: Config.color("ink", "#0e1114")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
        clip: true
        onTextEdited: {
          window.query = field.text
          window.rebuild()
          window.searchTimer.restart()
        }
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Down) {
            window.selected = Math.min(Math.max(0, window.results.length - 1), window.selected + 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            window.selected = Math.max(0, window.selected - 1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            window.runSelected()
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            window.closeWindow()
            event.accepted = true
          }
        }

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          visible: field.text === ""
          text: "find apps, pages and commands"
          color: Config.color("muted", "#8b918f")
          opacity: 0.7
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
        }
      }
    }

    Flickable {
      x: 8
      y: 62
      width: parent.width - 16
      height: parent.height - 72
      clip: true
      contentWidth: width
      contentHeight: resultColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: resultColumn
        width: parent.width
        spacing: 2

        Repeater {
          model: window.results

          Rectangle {
            id: resultRow
            required property var modelData
            required property int index
            readonly property bool current: resultRow.index === window.selected
            width: resultColumn.width
            height: 40
            radius: 8
            color: resultRow.current
              ? Config.color("selectedFill", "#26f04a32")
              : (resultMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.right: detailText.left
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              elide: Text.ElideRight
              text: (resultRow.modelData.kind === "app" ? "  " : "› ") + resultRow.modelData.title
              color: resultRow.current
                ? Config.color("accent", "#f04a32")
                : Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 11
              font.bold: resultRow.current
            }

            Text {
              id: detailText
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: resultRow.modelData.detail || ""
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            MouseArea {
              id: resultMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: window.selected = resultRow.index
              onClicked: {
                window.selected = resultRow.index
                window.runSelected()
              }
            }
          }
        }
      }
    }

    Text {
      visible: window.results.length === 0
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 30
      text: "nothing matches"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 10
    }
  }
}
