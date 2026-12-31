pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Agenda state shared by the Calendar page and the reminder timer.
// Base events come from platform/calendar (local events + iCalendar files);
// calendar extensions contribute extra events through entryPoints.calendar.
Item {
  id: root

  visible: false
  width: 0
  height: 0

  property var baseEvents: []
  property var sourceEvents: ({})
  property int sourceRevision: 0
  property var queue: []

  readonly property bool enabled: Features.isInstalled("notchCalendar")
  readonly property var sources: {
    var tick = Modules.revision
    var out = []
    for (var i = 0; i < Modules.modules.length; i++) {
      var m = Modules.modules[i]
      if (m && m.kind === "extension" && m.calendar) out.push(m)
    }
    return out
  }
  readonly property var events: {
    var rev = root.sourceRevision
    var out = []
    var i
    for (i = 0; i < root.baseEvents.length; i++) out.push(root.baseEvents[i])
    for (var key in root.sourceEvents) {
      var list = root.sourceEvents[key]
      if (!Array.isArray(list)) continue
      for (i = 0; i < list.length; i++) {
        var raw = list[i]
        if (!raw || typeof raw !== "object") continue
        var start = Number(raw.start)
        if (!isFinite(start)) continue
        var end = Number(raw.end !== undefined && raw.end !== null ? raw.end : start + 3600)
        if (!isFinite(end) || end <= start) end = start + 3600
        out.push({
          id: String(raw.id || (key + ":" + start + ":" + String(raw.summary || ""))),
          summary: String(raw.summary || "Untitled"),
          start: start,
          end: end,
          allday: !!raw.allday,
          description: String(raw.description || ""),
          location: String(raw.location || ""),
          reminder: raw.reminder !== undefined && raw.reminder !== null ? Number(raw.reminder) : null,
          source: String(raw.source || key),
          extension: true,
          calendar: key
        })
      }
    }
    out.sort(function(a, b) { return Number(a.start) - Number(b.start) })
    return out
  }

  function refresh() {
    if (!root.enabled) {
      root.baseEvents = []
      return
    }
    if (!listProc.running) listProc.running = true
  }

  function addEvent(event) {
    root.run(["add", JSON.stringify(event || {})])
  }

  function removeEvent(id) {
    root.run(["remove", String(id)])
  }

  function run(args) {
    root.queue.push(args)
    if (!writeProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) return
    writeProc.command = [Config.platformDir + "/calendar"].concat(root.queue.shift())
    writeProc.running = true
  }

  function setSource(id, list) {
    if (id === "") return
    var map = {}
    for (var key in root.sourceEvents) if (key !== id) map[key] = root.sourceEvents[key]
    map[id] = Array.isArray(list) ? list.slice() : []
    root.sourceEvents = map
    root.sourceRevision++
  }

  function clearSource(id) {
    if (!(id in root.sourceEvents)) return
    var map = {}
    for (var key in root.sourceEvents) if (key !== id) map[key] = root.sourceEvents[key]
    root.sourceEvents = map
    root.sourceRevision++
  }

  function notifyDue(data) {
    try {
      var parsed = JSON.parse(String(data || "{}"))
      var due = parsed && Array.isArray(parsed.due) ? parsed.due : []
      for (var i = 0; i < due.length; i++) {
        var item = due[i]
        if (!item) continue
        var when = ""
        if (!item.allday && item.start) {
          var d = new Date(Number(item.start) * 1000)
          var hh = d.getHours()
          var mm = d.getMinutes()
          when = " · " + (hh < 10 ? "0" : "") + hh + ":" + (mm < 10 ? "0" : "") + mm
        }
        var body = String(item.summary || "Event") + when
        if (item.location) body += " · " + String(item.location)
        Quickshell.execDetached(["notify-send", "-a", "Auspex", "Calendar", body])
      }
    } catch (e) {}
  }

  function checkDue() {
    if (!root.enabled || dueProc.running) return
    dueProc.running = true
  }

  onEnabledChanged: {
    if (root.enabled) {
      root.refresh()
      root.checkDue()
    } else {
      root.baseEvents = []
    }
  }

  Component.onCompleted: {
    root.refresh()
    root.checkDue()
  }

  property Process listProc: Process {
    command: [Config.platformDir + "/calendar"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          root.baseEvents = data && Array.isArray(data.events) ? data.events : []
        } catch (e) {
          root.baseEvents = []
        }
      }
    }
  }

  property Process writeProc: Process {
    command: []
    onRunningChanged: {
      if (!running) {
        root.refresh()
        root.next()
      }
    }
  }

  property Process dueProc: Process {
    command: [Config.platformDir + "/calendar", "due"]
    stdout: StdioCollector {
      onStreamFinished: root.notifyDue(text)
    }
  }

  property Timer poll: Timer {
    interval: 60000
    repeat: true
    running: root.enabled
    onTriggered: root.refresh()
  }

  property Timer reminders: Timer {
    interval: 30000
    repeat: true
    triggeredOnStart: true
    running: root.enabled
    onTriggered: root.checkDue()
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
          ? "file://" + String(sourceSlot.modelData.calendar || "")
          : ""

        onLoaded: {
          if (!item) return
          if ("moduleId" in item) item.moduleId = sourceSlot.sourceId
          if ("extensionDir" in item) item.extensionDir = Config.userDir + "/extensions/" + sourceSlot.sourceId
          if ("platformDir" in item) item.platformDir = Config.platformDir
          if (typeof item.refresh === "function") item.refresh()
          root.setSource(sourceSlot.sourceId, item.events || [])
        }
        onActiveChanged: if (!active) root.clearSource(sourceSlot.sourceId)
        onStatusChanged: if (status === Loader.Error)
          console.warn("Auspex: cannot load calendar extension " + sourceSlot.sourceId)
      }

      Connections {
        target: sourceLoader.item
        function onEventsChanged() {
          if (sourceLoader.item)
            root.setSource(sourceSlot.sourceId, sourceLoader.item.events || [])
        }
      }
    }
  }
}
