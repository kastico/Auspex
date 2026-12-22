pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Three-layer module model:
//   catalog - what exists (built-ins, extensions, widgets; manifests only)
//   views   - what is shown (built-in default views + user views/overrides)
//   active  - active view instances, per-instance config and button targets
// State lives in ~/.config/auspex/views.json through platform/modules.
Item {
  id: root

  property var state: ({ "catalog": [], "views": [], "activeView": "", "active": ({ "modules": [], "buttons": {} }) })
  property int revision: 0
  property var queue: []
  property bool busy: false

  readonly property var modules: root.state.catalog || []
  readonly property var views: root.state.views || []
  readonly property string activeView: String(root.state.activeView || "")
  readonly property var active: root.state.active || ({ "id": "", "name": "", "modules": [], "buttons": {} })
  readonly property var activeInstances: root.active.modules || []
  readonly property var activeButtons: root.active.buttons || ({})
  readonly property string activeViewName: String(root.active.name || "Simple")
  readonly property var activeWidgets: {
    var out = []
    for (var i = 0; i < root.activeInstances.length; i++) {
      var m = root.module(root.activeInstances[i].module)
      if (m && m.kind === "widget" && m.widget) out.push(String(m.widget))
    }
    return out
  }

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function applyText(text) {
    try {
      var data = JSON.parse(String(text || ""))
      if (!data || !Array.isArray(data.catalog)) return
      root.state = data
      root.revision++
    } catch (e) {
      console.warn("Auspex: invalid modules state: " + e)
    }
  }

  function module(id) {
    for (var i = 0; i < root.modules.length; i++) {
      if (String(root.modules[i].id) === String(id)) return root.modules[i]
    }
    return null
  }

  function instance(id) {
    for (var i = 0; i < root.activeInstances.length; i++) {
      if (String(root.activeInstances[i].id) === String(id)) return root.activeInstances[i]
    }
    return null
  }

  function instanceForModule(moduleId) {
    for (var i = 0; i < root.activeInstances.length; i++) {
      if (String(root.activeInstances[i].module) === String(moduleId)) return root.activeInstances[i]
    }
    return null
  }

  function isActiveModule(moduleId) {
    return root.instanceForModule(moduleId) !== null
  }

  function isEnabled(moduleId) {
    return root.isActiveModule(moduleId)
  }

  function isAvailable(item) {
    if (!item) return false
    if (item.compositor === "hyprland" && !Config.hyprland) return false
    var tick = Features.revision
    var needs = Array.isArray(item.requires) ? item.requires : []
    for (var i = 0; i < needs.length; i++) {
      if (!Features.isInstalled(needs[i])) return false
    }
    var any = Array.isArray(item.requiresAny) ? item.requiresAny : []
    if (any.length > 0) {
      var ok = false
      for (var j = 0; j < any.length; j++) if (Features.isInstalled(any[j])) ok = true
      if (!ok) return false
    }
    return true
  }

  // Active view instances joined with catalog metadata, in view order,
  // filtered to available modules.
  function activeModules() {
    var out = []
    for (var i = 0; i < root.activeInstances.length; i++) {
      var inst = root.activeInstances[i]
      var m = root.module(inst.module)
      if (!m || !root.isAvailable(m)) continue
      var item = {}
      for (var key in m) item[key] = m[key]
      item.instanceId = String(inst.id)
      item.instanceConfig = inst.config || ({})
      out.push(item)
    }
    return out
  }

  function enabledModules() {
    return root.activeModules()
  }

  function categoryTitle(category) {
    switch (String(category || "")) {
    case "content": return "Content"
    case "tools": return "Tools"
    case "widgets": return "Widgets"
    case "extensions": return "Extensions"
    }
    return String(category || "Modules")
  }

  function run(args) {
    root.queue.push(args)
    if (!writeProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) {
      root.busy = false
      return
    }
    root.busy = true
    writeProc.command = [Config.platformDir + "/modules"].concat(root.queue.shift())
    writeProc.running = true
  }

  function add(moduleId) { root.run(["add", String(moduleId)]) }
  function remove(instanceId) { root.run(["remove", String(instanceId)]) }
  function toggle(moduleId) { root.run(["toggle", String(moduleId)]) }
  function move(instanceId, direction) { root.run(["move", String(instanceId), String(direction)]) }
  function configure(instanceId, config) { root.run(["configure", String(instanceId), JSON.stringify(config || ({}))]) }
  function setButton(slot, target) { root.run(["button", String(slot), String(target)]) }
  function selectView(id) { root.run(["view", "select", String(id)]) }
  function applyPreset(id) { root.selectView(id) }
  function createView(id, name) { root.run(["view", "create", String(id), String(name)]) }
  function renameView(id, name) { root.run(["view", "rename", String(id), String(name)]) }
  function deleteView(id) { root.run(["view", "delete", String(id)]) }
  function resetView(id) { root.run(["view", "reset", String(id)]) }

  function instanceIdForButton(target) {
    var inst = root.instanceForModule(String(target || ""))
    return inst ? String(inst.id) : String(target || "")
  }

  Component.onCompleted: root.refresh()

  property Process listProc: Process {
    command: [Config.platformDir + "/modules", "list"]
    stdout: StdioCollector {
      onStreamFinished: root.applyText(text)
    }
  }

  property Process writeProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: root.applyText(text)
    }
    onRunningChanged: if (!running) root.next()
  }
}
