pragma Singleton
import QtQuick
import Quickshell
import "."
import "island/agents.js" as AgentMeta

// Merged AI agent sessions: base sessions polled by Services from
// platform/agents, plus extension sources in entryPoints.agents (the same
// contract as calendar sources). Reply and interrupt are routed to the owning
// source, with base sessions falling back to platform/agents.
Item {
  id: root

  visible: false
  width: 0
  height: 0

  property var sourceAgents: ({})
  property int sourceRevision: 0
  property var sourceItems: ({})
  property int agentsRevision: 0
  property int itemRevision: 0

  readonly property bool enabled: Features.isInstalled("notchAgents")
  readonly property var baseAgents: Services.agents
  readonly property var sources: {
    var tick = Modules.revision
    var out = []
    for (var i = 0; i < Modules.modules.length; i++) {
      var m = Modules.modules[i]
      if (m && m.kind === "extension" && m.agents) out.push(m)
    }
    return out
  }

  readonly property var agents: {
    var rev = root.sourceRevision
    var baseRev = root.agentsRevision
    var out = []
    var list = root.baseAgents || []
    var i
    for (i = 0; i < list.length; i++) {
      var item = list[i]
      if (!item || typeof item !== "object") continue
      var entry = {}
      for (var k in item) entry[k] = item[k]
      entry.source = String(item.source || "")
      out.push(entry)
    }
    var index = 0
    for (var key in root.sourceAgents) {
      var list2 = root.sourceAgents[key]
      if (!Array.isArray(list2)) continue
      for (i = 0; i < list2.length; i++) {
        var normalized = root.normalizeAgent(list2[i], key, index++)
        if (normalized) out.push(normalized)
      }
    }
    out.sort(function(a, b) {
      var ra = root.rank(a.status)
      var rb = root.rank(b.status)
      if (ra !== rb) return ra - rb
      return Number(a.started || 0) - Number(b.started || 0)
    })
    return out
  }

  function rank(status) {
    switch (String(status || "")) {
    case "attention": return 0
    case "working": return 1
    case "running": return 2
    case "waiting": return 3
    case "idle": return 4
    case "done": return 5
    }
    return 9
  }

  function paletteColor(index, key) {
    var colors = AgentMeta.palette || ["#4c8dff"]
    var hash = 0
    var text = String(key || "")
    for (var i = 0; i < text.length; i++) hash = (hash * 31 + text.charCodeAt(i)) % 9973
    return colors[(index + hash) % colors.length]
  }

  function normalizeAgent(raw, sourceId, index) {
    if (!raw || typeof raw !== "object") return null
    var id = String(raw.id || sourceId)
    var started = Number(raw.started !== undefined ? raw.started : (Date.now() / 1000 - Number(raw.elapsed || 0)))
    var key = String(raw.key || (sourceId + ":" + (raw.pid || raw.session || (id + ":" + index))))
    return {
      id: id,
      name: String(raw.name || id),
      pid: Number(raw.pid || 0),
      state: String(raw.state || "running"),
      status: String(raw.status || "idle"),
      elapsed: Math.max(0, Math.floor(Number(raw.elapsed) || (Date.now() / 1000 - started))),
      started: started,
      project: String(raw.project || ""),
      cwd: String(raw.cwd || ""),
      sandbox: String(raw.sandbox || ""),
      title: String(raw.title || ""),
      prompt: String(raw.prompt || ""),
      action: String(raw.action || ""),
      model: String(raw.model || ""),
      windowPid: Number(raw.windowPid || 0),
      tokensOut: Number(raw.tokensOut || raw.tokens_out || 0),
      cost: Number(raw.cost || 0),
      activity: Array.isArray(raw.activity) ? raw.activity.slice(0, 8) : [],
      summary: String(raw.summary || ""),
      files: Array.isArray(raw.files) ? raw.files.slice(0, 8) : [],
      color: String(raw.color || root.paletteColor(index, key)),
      source: sourceId,
      extension: true,
      key: key
    }
  }

  function setSource(id, list) {
    if (id === "") return
    var map = {}
    for (var key in root.sourceAgents) if (key !== id) map[key] = root.sourceAgents[key]
    map[id] = Array.isArray(list) ? list.slice() : []
    root.sourceAgents = map
    root.sourceRevision++
    root.agentsRevision++
  }

  function clearSource(id) {
    if (!(id in root.sourceAgents)) return
    var map = {}
    for (var key in root.sourceAgents) if (key !== id) map[key] = root.sourceAgents[key]
    root.sourceAgents = map
    root.sourceRevision++
    root.agentsRevision++
  }

  function registerItem(id, item) {
    if (id === "") return
    var map = {}
    for (var key in root.sourceItems) if (key !== id) map[key] = root.sourceItems[key]
    map[id] = item
    root.sourceItems = map
    root.itemRevision++
  }

  function unregisterItem(id) {
    if (!(id in root.sourceItems)) return
    var map = {}
    for (var key in root.sourceItems) if (key !== id) map[key] = root.sourceItems[key]
    root.sourceItems = map
    root.itemRevision++
  }

  function refresh() {
    Services.refreshAgents()
    for (var key in root.sourceItems) {
      var item = root.sourceItems[key]
      if (item && typeof item.refresh === "function") item.refresh()
    }
  }

  function sourceItem(agent) {
    var source = String(agent && agent.source || "")
    if (source === "") return null
    return root.sourceItems[source] || null
  }

  function canReply(agent) {
    if (!agent) return false
    var item = root.sourceItem(agent)
    if (item && typeof item.reply === "function") return true
    return !!(agent.pid && Number(agent.windowPid || 0))
  }

  function canInterrupt(agent) {
    if (!agent) return false
    var item = root.sourceItem(agent)
    if (item && typeof item.interrupt === "function") return true
    return !!(agent.pid && Number(agent.windowPid || 0))
  }

  function reply(agent, text) {
    if (!agent) return false
    var item = root.sourceItem(agent)
    if (item && typeof item.reply === "function") {
      item.reply(String(agent.key || agent.id || ""), String(text || ""))
      return true
    }
    if (!agent.pid || !Number(agent.windowPid || 0) || String(text || "").trim() === "") return false
    Quickshell.execDetached([Config.platformDir + "/agents", "reply", String(agent.pid), String(text)])
    return true
  }

  function interrupt(agent) {
    if (!agent) return false
    var item = root.sourceItem(agent)
    if (item && typeof item.interrupt === "function") {
      item.interrupt(String(agent.key || agent.id || ""))
      return true
    }
    if (!agent.pid || !Number(agent.windowPid || 0)) return false
    Quickshell.execDetached([Config.platformDir + "/agents", "interrupt", String(agent.pid)])
    return true
  }

  Repeater {
    model: root.sources

    delegate: Item {
      id: sourceSlot

      required property var modelData
      readonly property string sourceId: String(modelData.source || "")

      visible: false
      width: 0
      height: 0

      Loader {
        id: sourceLoader
        active: root.enabled && sourceSlot.sourceId !== ""
        source: sourceLoader.active
          ? "file://" + String(sourceSlot.modelData.agents || "")
          : ""

        onLoaded: {
          if (!item) return
          if ("moduleId" in item) item.moduleId = sourceSlot.sourceId
          if ("extensionDir" in item) item.extensionDir = Config.userDir + "/extensions/" + sourceSlot.sourceId
          if ("platformDir" in item) item.platformDir = Config.platformDir
          if (typeof item.refresh === "function") item.refresh()
          root.registerItem(sourceSlot.sourceId, item)
          root.setSource(sourceSlot.sourceId, item.agents || [])
        }
        onActiveChanged: if (!active) {
          root.unregisterItem(sourceSlot.sourceId)
          root.clearSource(sourceSlot.sourceId)
        }
        onStatusChanged: if (status === Loader.Error)
          console.warn("Auspex: cannot load agent extension " + sourceSlot.sourceId)
      }

      Connections {
        target: sourceLoader.item
        function onAgentsChanged() {
          if (sourceLoader.item)
            root.setSource(sourceSlot.sourceId, sourceLoader.item.agents || [])
        }
      }
    }
  }
}
