pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// One poller for the Sound Features: outputs, inputs and per-app streams from
// platform/audio. Also drives the output switcher's volume lowering when an
// output disappears and the audio priority auto-selection.
QtObject {
  id: root

  property var sinks: []
  property var sources: []
  property var streams: []
  property var pinned: []
  property var priority: []
  property bool micMuted: false
  property bool micIndicator: true
  property int dropVolume: 30
  property bool loaded: false
  property var queue: []
  property var lastSinkNames: []
  property string lastDefaultSink: ""

  readonly property bool needed: Features.isInstalled("mixer")
    || Features.isInstalled("soundOutputSwitcher")
    || Features.isInstalled("audioPriority")
    || Features.isInstalled("micMute")

  function refresh() {
    if (stateProc.running) return
    stateProc.running = true
  }

  function run(args) {
    root.queue.push(args)
    if (!actionProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) return
    actionProc.command = [Config.platformDir + "/audio"].concat(root.queue.shift())
    actionProc.running = true
  }

  function setStreamVolume(index, percent) {
    root.run(["stream", String(index), "volume", String(Math.max(0, Math.min(150, Math.round(percent))))])
  }

  function toggleStreamMute(stream) {
    root.run(["stream", String(stream.index), "mute", stream.muted ? "off" : "on"])
  }

  function cycleStreamSink(stream) {
    root.run(["stream", String(stream.index), "sink", "next"])
  }

  function setStreamSink(index, sinkIndex) {
    root.run(["stream", String(index), "sink", String(sinkIndex)])
  }

  function setSinkVolume(index, percent) {
    root.run(["sink", String(index), "volume", String(Math.max(0, Math.min(150, Math.round(percent))))])
  }

  function toggleSinkMute(sink) {
    root.run(["sink", String(sink.index), "mute", sink.muted ? "off" : "on"])
  }

  function setDefaultSink(sink) {
    root.run(["default-sink", String(sink.index)])
  }

  function cycleSink() {
    root.run(["cycle-sink"])
  }

  function togglePin(app) {
    root.run(["pin", String(app)])
  }

  function togglePrefer(name) {
    root.run(["prefer", String(name)])
  }

  function setSourceVolume(index, percent) {
    root.run(["source", String(index), "volume", String(Math.max(0, Math.min(150, Math.round(percent))))])
  }

  function toggleSourceMute(source) {
    root.run(["source", String(source.index), "mute", source.muted ? "off" : "on"])
  }

  function toggleMicMute() {
    root.run(["mic-mute", root.micMuted ? "off" : "on"])
  }

  function setDefaultSource(index) {
    root.run(["default-source", String(index)])
  }

  function setDropVolume(percent) {
    root.run(["drop-volume", String(percent)])
  }

  function toggleMicIndicator() {
    root.run(["mic-indicator", root.micIndicator ? "off" : "on"])
  }

  function movePin(app, direction) {
    root.run(["pin-move", String(app), String(direction)])
  }

  function movePrefer(name, direction) {
    root.run(["prefer-move", String(name), String(direction)])
  }

  function isPreferred(name) {
    return root.priority.indexOf(String(name)) >= 0
  }

  function isPinned(app) {
    return root.pinned.indexOf(String(app)) >= 0
  }

  function handleState(data) {
    if (!data || typeof data !== "object") return
    root.sinks = Array.isArray(data.sinks) ? data.sinks : []
    root.sources = Array.isArray(data.sources) ? data.sources : []
    root.streams = Array.isArray(data.streams) ? data.streams : []
    root.pinned = Array.isArray(data.pinned) ? data.pinned : []
    root.priority = Array.isArray(data.priority) ? data.priority : []
    root.micMuted = !!data.micMuted
    root.micIndicator = data.micIndicator !== false
    root.dropVolume = Number(data.dropVolume !== undefined ? data.dropVolume : 30)
    root.loaded = true

    // Sound output switcher: the previous default output vanished (unplugged).
    // Lower the new default so audio does not blast.
    if (Features.isInstalled("soundOutputSwitcher") && root.lastDefaultSink !== "") {
      var names = root.sinks.map(function(sink) { return String(sink.name) })
      if (root.lastSinkNames.indexOf(root.lastDefaultSink) >= 0 && names.indexOf(root.lastDefaultSink) < 0) {
        var current = root.sinks.filter(function(sink) { return sink.default })[0]
        if (current && root.dropVolume > 0 && Number(current.volume) > root.dropVolume) {
          root.setSinkVolume(current.index, root.dropVolume)
        }
      }
    }
    root.lastSinkNames = root.sinks.map(function(sink) { return String(sink.name) })
    var def = root.sinks.filter(function(sink) { return sink.default })[0]
    root.lastDefaultSink = def ? String(def.name) : ""

    // Audio priority: prefer the first available preferred output when the
    // current default is not one of them.
    if (Features.isInstalled("audioPriority") && root.priority.length > 0 && def) {
      var available = root.priority.filter(function(name) {
        return root.sinks.some(function(sink) { return String(sink.name) === String(name) })
      })
      if (available.length > 0 && root.priority.indexOf(String(def.name)) < 0
          && String(available[0]) !== String(def.name)) {
        root.run(["priority-sync"])
      }
    }
  }

  property Process stateProc: Process {
    id: stateProc
    command: [Config.platformDir + "/audio", "state"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.handleState(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  property Process actionProc: Process {
    id: actionProc
    command: []
    onRunningChanged: {
      if (!running) {
        if (root.queue.length) root.next()
        else root.refresh()
      }
    }
  }

  property Timer poll: Timer {
    interval: 3000
    repeat: true
    running: root.needed
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  onNeededChanged: if (!root.needed) root.queue = []
}
