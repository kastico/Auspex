pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Dominant album artwork colors for the Now Playing visuals. Falls back to
// neutral theme tones for black/neutral or unreadable artwork.
QtObject {
  id: root

  property string source: ""
  property color primary: Config.color("foreground", "#e6dfd1")
  property color secondary: Config.color("muted", "#8b918f")
  property bool ready: false
  property string queued: ""
  property string runningUrl: ""

  function reset() {
    root.primary = Config.color("foreground", "#e6dfd1")
    root.secondary = Config.color("muted", "#8b918f")
    root.ready = false
  }

  function use(url) {
    var value = String(url || "")
    if (value === root.source) return
    root.source = value
    root.queued = ""
    root.reset()
    if (value === "") return
    root.queued = value
    if (!proc.running) root.start()
  }

  function start() {
    if (root.queued === "") return
    var nextUrl = root.queued
    root.queued = ""
    root.runningUrl = nextUrl
    proc.command = [Config.platformDir + "/cover-colors", nextUrl]
    proc.running = true
  }

  property Process proc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.runningUrl !== root.source) return
        try {
          var data = JSON.parse(text)
          if (data && data.ok && data.primary && data.secondary) {
            root.primary = String(data.primary)
            root.secondary = String(data.secondary)
            root.ready = true
          }
        } catch (e) {}
      }
    }
    onRunningChanged: if (!running) root.start()
  }
}
