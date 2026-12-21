pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Shelf: parked files, links and text kept between sessions in
// ~/.config/auspex/shelf.json through platform/shelf.
QtObject {
  id: root

  property var items: []
  property var queue: []

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function run(args) {
    root.queue.push(args)
    if (!actionProc.running) root.next()
  }

  function next() {
    if (!root.queue.length) return
    actionProc.command = [Config.platformDir + "/shelf"].concat(root.queue.shift())
    actionProc.running = true
  }

  function applyResult(data) {
    try {
      var parsed = JSON.parse(data)
      if (parsed && Array.isArray(parsed.items)) root.items = parsed.items
    } catch (e) {}
  }

  function add(value) {
    var text = String(value || "").trim()
    if (text !== "") root.run(["add", text])
  }

  function parkClipboard() { root.run(["park-clipboard"]) }
  function remove(id) { root.run(["remove", String(id)]) }
  function clear() { root.run(["clear"]) }
  function copy(value) { Quickshell.clipboardText = String(value) }
  function open(value) { Quickshell.execDetached(["xdg-open", String(value)]) }

  property Process listProc: Process {
    command: [Config.platformDir + "/shelf", "list"]
    stdout: StdioCollector { onStreamFinished: root.applyResult(text) }
  }

  property Process actionProc: Process {
    command: []
    stdout: StdioCollector { onStreamFinished: root.applyResult(text) }
    onRunningChanged: {
      if (!running) {
        if (root.queue.length) root.next()
        else root.refresh()
      }
    }
  }

  Component.onCompleted: root.refresh()
}
