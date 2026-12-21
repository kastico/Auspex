import QtQuick
import Quickshell
import "pages.js" as Pages

// The Command Bar: one field that finds installed Island pages, shell commands
// and desktop applications. Enter runs the selected result, Esc closes.
FloatingWindow {
  id: window

  property var ui
  property string query: ""
  property int selected: 0
  property var results: []

  readonly property var pages: Pages.list

  visible: window.ui ? window.ui.commandOpen : false
  title: "Auspex Command"
  implicitWidth: 560
  implicitHeight: 400
  minimumSize: Qt.size(420, 300)
  color: Config.color("background", "#0e1114")

  onVisibleChanged: {
    if (window.visible) {
      window.query = ""
      window.selected = 0
      field.text = ""
      window.rebuild()
      field.forceActiveFocus()
    } else if (window.ui) {
      window.ui.commandOpen = false
    }
  }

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

  function rebuild() {
    var q = String(window.query || "").trim().toLowerCase()
    var out = []
    function add(item) { if (out.length < 14) out.push(item) }
    function matches(text) { return q === "" || String(text).toLowerCase().indexOf(q) >= 0 }

    if (q !== "" && /^[0-9+\-*/(). %]+$/.test(q) && /[+\-*/%]/.test(q)) {
      var value = window.calc(q)
      if (value !== null) {
        var rounded = Math.round(value * 1e10) / 1e10
        add({ kind: "command", id: "calc", title: "= " + String(rounded), detail: "copy result to clipboard", value: String(rounded) })
      }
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
    for (var j = 0; j < apps.length && out.length < 16; j++) {
      var app = apps[j]
      if (!app || !app.name || q === "") continue
      var name = String(app.name)
      if (!matches(name) && !matches(app.id || "")) continue
      add({ kind: "app", id: "app:" + String(app.id || name), title: name, detail: "application",
            command: app.command || [], appId: String(app.id || "") })
    }
    window.results = out
    window.selected = 0
  }

  function runResult(item) {
    if (!item) return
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
    color: Config.color("background", "#0e1114")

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
