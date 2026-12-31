import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

// AI agent sessions as cards: project, action, model, status and elapsed time.
// The model keeps delegate identity stable while polling updates arrive, so a
// reply field never loses focus; layouts: list, grid (2 columns) and compact.
Item {
  id: page

  property var agents: []
  property double nowMs: 0
  property int cardHeight: 78
  property int cardGap: 8
  property int emptyHeight: 108
  property string expandedKey: ""
  property var colorEdits: ({})
  property var colorQueue: []
  property int agentsRevision: 0
  signal activated(var agent)
  signal replyRequested(var agent, string text)
  signal pinRequested()

  readonly property string layout: String(Config.value(Config.tokens.island || ({}), "agentsLayout", "list"))
  readonly property int gridColumns: page.layout === "grid" ? 2 : 1
  readonly property bool compact: page.layout === "compact"

  ListModel { id: agentModel }

  readonly property int contentHeight: page.agents.length === 0
    ? page.emptyHeight
    : agentGrid.implicitHeight
  implicitHeight: page.contentHeight

  function keyOf(agent) {
    if (!agent) return ""
    return String(agent.key || (String(agent.id || "") + ":" + String(agent.pid || "")))
  }

  function agentByKey(key) {
    var list = page.agents || []
    var wanted = String(key)
    for (var i = 0; i < list.length; i++) {
      if (page.keyOf(list[i]) === wanted) return list[i]
    }
    return ({})
  }

  function colorOf(agent) {
    var key = page.keyOf(agent)
    if (Object.prototype.hasOwnProperty.call(page.colorEdits, key)) {
      var edit = page.colorEdits[key]
      if (edit !== null) return String(edit)
    }
    return String((agent && agent.color) || "")
  }

  function isAuto(agent) {
    var key = page.keyOf(agent)
    if (Object.prototype.hasOwnProperty.call(page.colorEdits, key)) return page.colorEdits[key] === null
    return !(agent && agent.colorOverride)
  }

  function toggleExpanded(agent) {
    var key = page.keyOf(agent)
    page.expandedKey = page.expandedKey === key ? "" : key
  }

  function pickColor(agent, color) {
    var key = page.keyOf(agent)
    var value = (color === "" || color === null) ? null : String(color)
    var next = {}
    for (var k in page.colorEdits) next[k] = page.colorEdits[k]
    next[key] = value
    page.colorEdits = next
    page.colorQueue = page.colorQueue.concat([
      [Config.platformDir + "/agents", "color", key, value === null ? "auto" : value]
    ])
    if (!colorProc.running) page.runColor()
  }

  function runColor() {
    if (page.colorQueue.length === 0) return
    colorProc.command = page.colorQueue[0]
    page.colorQueue = page.colorQueue.slice(1)
    colorProc.running = true
  }

  function syncModel() {
    var list = page.agents || []
    var keys = []
    var present = {}
    for (var i = 0; i < list.length; i++) {
      var key = page.keyOf(list[i])
      if (!key || present[key]) continue
      present[key] = true
      keys.push(key)
    }
    for (var row = agentModel.count - 1; row >= 0; row--) {
      if (!present[agentModel.get(row).agentKey]) agentModel.remove(row)
    }
    var known = {}
    for (var r = 0; r < agentModel.count; r++) known[agentModel.get(r).agentKey] = true
    for (var j = 0; j < keys.length; j++) {
      if (!known[keys[j]]) agentModel.append({ agentKey: keys[j] })
    }
    if (page.expandedKey !== "" && !present[page.expandedKey]) page.expandedKey = ""
    if (page.expandedKey === "" && agentModel.count === keys.length) {
      for (var target = 0; target < keys.length; target++) {
        if (agentModel.get(target).agentKey !== keys[target]) {
          for (var src = target + 1; src < agentModel.count; src++) {
            if (agentModel.get(src).agentKey === keys[target]) {
              agentModel.move(src, target, 1)
              break
            }
          }
        }
      }
    }
    page.agentsRevision++
  }

  onAgentsChanged: page.syncModel()
  Component.onCompleted: page.syncModel()

  Process {
    id: colorProc
    command: []
    onRunningChanged: {
      if (!running) {
        Services.refreshAgents()
        page.runColor()
      }
    }
  }

  RowLayout {
    visible: page.agents.length === 0
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: Math.min(page.emptyHeight, parent.height)
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Glyph {
        anchors.centerIn: parent
        text: "✧"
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
        text: "no agents working"
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        text: "running pi, opencode, claude and codex sessions show up here"
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  Flickable {
    id: agentFlick
    visible: page.agents.length > 0
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: agentGrid.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Grid {
      id: agentGrid
      width: agentFlick.width - 8
      columns: page.gridColumns
      columnSpacing: page.cardGap
      rowSpacing: page.cardGap

      Repeater {
        model: agentModel

        AgentCard {
          id: cardItem
          required property string agentKey
          width: page.gridColumns > 1
            ? Math.max(120, (agentGrid.width - page.cardGap * (page.gridColumns - 1)) / page.gridColumns)
            : agentGrid.width
          height: cardItem.implicitHeight
          agent: {
            var rev = page.agentsRevision
            return page.agentByKey(cardItem.agentKey)
          }
          nowMs: page.nowMs
          compact: page.compact
          collapsedHeight: page.compact ? 60 : page.cardHeight
          expanded: page.expandedKey !== "" && page.expandedKey === cardItem.agentKey
          tintHex: {
            var edits = page.colorEdits
            return page.colorOf(cardItem.agent)
          }
          tintAuto: {
            var edits = page.colorEdits
            return page.isAuto(cardItem.agent)
          }
          onActivated: page.activated(cardItem.agent)
          onReplyRequested: function(text) { page.replyRequested(cardItem.agent, text) }
          onColorPicked: function(color) { page.pickColor(cardItem.agent, color) }
          onPinRequested: page.pinRequested()
          onToggled: page.toggleExpanded(cardItem.agent)
        }
      }
    }

    Rectangle {
      visible: agentFlick.contentHeight > agentFlick.height
      width: 3
      height: Math.max(18, agentFlick.height * agentFlick.height / agentFlick.contentHeight)
      radius: 1.5
      color: Config.color("islandScroll", "#33ffffff")
      x: agentFlick.width - 3
      y: agentFlick.contentHeight > agentFlick.height
        ? agentFlick.contentY / (agentFlick.contentHeight - agentFlick.height) * (agentFlick.height - height)
        : 0
    }
  }
}
