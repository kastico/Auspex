import QtQuick
import Quickshell
import Quickshell.Io

// Calendar source extension contract:
//   property var events      new array of {id, summary, start, end, allday, ...}
//   property string moduleId
//   property string extensionDir
//   property string platformDir
// This example fetches one ICS feed configured in config.json as
// {"url": "https://..."} and parses it with platform/calendar.
Item {
  id: root

  property string moduleId: ""
  property string extensionDir: ""
  property string platformDir: ""
  property var events: []
  property string feedUrl: ""

  readonly property string cacheDir: extensionDir + "/cache"

  function refresh() {
    if (feedUrl === "" || extensionDir === "") return
    if (!fetchProc.running) fetchProc.running = true
  }

  function loadConfig(data) {
    try {
      var parsed = JSON.parse(data || "{}")
      root.feedUrl = parsed && typeof parsed.url === "string" ? parsed.url.trim() : ""
    } catch (e) {
      root.feedUrl = ""
    }
    root.refresh()
  }

  Component.onCompleted: root.refresh()

  FileView {
    path: root.extensionDir !== "" ? root.extensionDir + "/config.json" : ""
    watchChanges: true
    printErrors: false
    onLoaded: root.loadConfig(text())
    onFileChanged: reload()
    onLoadFailed: root.loadConfig("")
  }

  Timer {
    interval: 15 * 60 * 1000
    repeat: true
    running: root.extensionDir !== ""
    onTriggered: root.refresh()
  }

  Process {
    id: fetchProc
    running: false
    command: [
      "sh", "-c",
      "mkdir -p \"$1\" && curl -fsSL -o \"$1/feed.ics\" \"$2\"",
      "sh", root.cacheDir, root.feedUrl
    ]
    onRunningChanged: if (!running && root.feedUrl !== "") parseProc.running = true
  }

  Process {
    id: parseProc
    running: false
    command: [root.platformDir + "/calendar", "parse", root.cacheDir]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && Array.isArray(data.events)) root.events = data.events
        } catch (e) {}
      }
    }
  }
}
