import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import ".."

// AI agent sessions. The list keeps delegate identity stable while polling, so
// a reply field never loses focus; clicking a card opens a full-width detail
// view with Work/Activity tabs, colour, quick replies and the reply composer.
Item {
  id: page

  property var agents: []
  property double nowMs: 0
  property int cardHeight: 78
  property int cardGap: 8
  property int emptyHeight: 108
  property string expandedKey: ""
  property string filter: "all"
  property int visibleCount: 0
  property var colorEdits: ({})
  property var colorQueue: []
  property int agentsRevision: 0
  signal activated(var agent)
  signal replyRequested(var agent, string text)
  signal interruptRequested(var agent)
  signal pinRequested()

  readonly property string layout: String(Config.value(Config.tokens.island || ({}), "agentsLayout", "list"))
  readonly property int gridColumns: page.layout === "grid" ? 2 : 1
  readonly property bool compact: page.layout === "compact"

  readonly property var activeAgent: {
    var rev = page.agentsRevision
    if (page.expandedKey === "") return null
    var found = page.agentByKey(page.expandedKey)
    return found && found.id ? found : null
  }

  readonly property int contentHeight: page.agents.length === 0
    ? page.emptyHeight
    : (page.activeAgent ? detailBody.implicitHeight : listBody.implicitHeight)
  implicitHeight: page.contentHeight

  readonly property var filterOptions: [
    { id: "all", label: "All " + (page.agents || []).length },
    { id: "working", label: "Working " + page.statusCount("working") },
    { id: "waiting", label: "Waiting " + page.statusCount("waiting") },
    { id: "idle", label: "Idle " + page.statusCount("idle") }
  ]

  ListModel { id: agentModel }

  function statusCount(kind) {
    var list = page.agents || []
    var n = 0
    for (var i = 0; i < list.length; i++) {
      var status = String(list[i] && list[i].status || "")
      if (kind === "working" && (status === "working" || status === "running")) n++
      else if (kind === "waiting" && status === "attention") n++
      else if (kind === "idle" && (status === "idle" || status === "done")) n++
    }
    return n
  }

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

  function matchesFilter(agent) {
    var status = String(agent && agent.status || "")
    if (page.filter === "working") return status === "working" || status === "running"
    if (page.filter === "waiting") return status === "attention"
    if (page.filter === "idle") return status === "idle" || status === "done"
    return true
  }

  function listAgents() {
    var out = []
    var list = page.agents || []
    for (var i = 0; i < list.length; i++) {
      if (page.matchesFilter(list[i])) out.push(list[i])
    }
    return out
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
    var list = page.listAgents()
    page.visibleCount = list.length
    var keys = []
    var present = {}
    for (var i = 0; i < list.length; i++) {
      var key = page.keyOf(list[i])
      if (!key || present[key]) continue
      present[key] = true
      keys.push(key)
    }
    var allPresent = {}
    var all = page.agents || []
    for (var a = 0; a < all.length; a++) {
      var allKey = page.keyOf(all[a])
      if (allKey) allPresent[allKey] = true
    }
    for (var row = agentModel.count - 1; row >= 0; row--) {
      if (!present[agentModel.get(row).agentKey]) agentModel.remove(row)
    }
    var known = {}
    for (var r = 0; r < agentModel.count; r++) known[agentModel.get(r).agentKey] = true
    for (var j = 0; j < keys.length; j++) {
      if (!known[keys[j]]) agentModel.append({ agentKey: keys[j] })
    }
    if (page.expandedKey !== "" && !allPresent[page.expandedKey]) page.expandedKey = ""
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
  onFilterChanged: page.syncModel()
  Component.onCompleted: page.syncModel()

  Process {
    id: colorProc
    command: []
    onRunningChanged: {
      if (!running) {
        AgentSources.refresh()
        page.runColor()
      }
    }
  }

  // ----- Empty state -----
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
        text: "No agents working"
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        text: "Running pi, opencode, claude and codex sessions show up here"
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // ----- List view -----
  Flickable {
    id: listFlick
    visible: page.agents.length > 0 && page.activeAgent === null
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: listBody.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: listBody
      width: listFlick.width - 8
      spacing: 10

      IslandSegmented {
        width: parent.width
        height: 30
        options: page.filterOptions
        current: page.filter
        onPicked: function(id) { page.filter = id }
      }

      Text {
        visible: page.visibleCount === 0
        width: parent.width
        height: 36
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
        text: "No agents in this view"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Grid {
        id: agentGrid
        width: parent.width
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
            expanded: false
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
            onInterruptRequested: page.interruptRequested(cardItem.agent)
            onColorPicked: function(color) { page.pickColor(cardItem.agent, color) }
            onPinRequested: page.pinRequested()
            onToggled: page.toggleExpanded(cardItem.agent)
          }
        }
      }
    }

    Rectangle {
      visible: listFlick.contentHeight > listFlick.height
      width: 3
      height: Math.max(18, listFlick.height * listFlick.height / listFlick.contentHeight)
      radius: 1.5
      color: Config.color("islandScroll", "#33ffffff")
      x: listFlick.width - 3
      y: listFlick.contentHeight > listFlick.height
        ? listFlick.contentY / (listFlick.contentHeight - listFlick.height) * (listFlick.height - height)
        : 0
    }
  }

  // ----- Detail view -----
  Flickable {
    id: detailFlick
    visible: page.activeAgent !== null
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: detailBody.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: detailBody
      width: detailFlick.width - 8
      spacing: 10

      RowLayout {
        width: parent.width
        height: 28

        HubButton {
          implicitHeight: 28
          label: "‹ All Agents"
          onClicked: page.expandedKey = ""
        }

        Item { Layout.fillWidth: true }
      }

      AgentCard {
        id: detailCard
        width: parent.width
        height: implicitHeight
        agent: {
          var rev = page.agentsRevision
          return page.activeAgent || ({})
        }
        nowMs: page.nowMs
        expanded: true
        compact: false
        tintHex: {
          var edits = page.colorEdits
          return page.colorOf(page.activeAgent)
        }
        tintAuto: {
          var edits = page.colorEdits
          return page.isAuto(page.activeAgent)
        }
        onActivated: page.activated(detailCard.agent)
        onReplyRequested: function(text) { page.replyRequested(detailCard.agent, text) }
        onInterruptRequested: page.interruptRequested(detailCard.agent)
        onColorPicked: function(color) { page.pickColor(detailCard.agent, color) }
        onPinRequested: page.pinRequested()
        onToggled: page.expandedKey = ""
      }
    }

    Rectangle {
      visible: detailFlick.contentHeight > detailFlick.height
      width: 3
      height: Math.max(18, detailFlick.height * detailFlick.height / detailFlick.contentHeight)
      radius: 1.5
      color: Config.color("islandScroll", "#33ffffff")
      x: detailFlick.width - 3
      y: detailFlick.contentHeight > detailFlick.height
        ? detailFlick.contentY / (detailFlick.contentHeight - detailFlick.height) * (detailFlick.height - height)
        : 0
    }
  }
}
