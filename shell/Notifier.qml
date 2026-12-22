import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Owns org.freedesktop.Notifications and keeps the current notification list.
// When another process owns the bus, platform/notify-watch mirrors Notify
// calls into the same list so the Island still sees arriving notifications.
Item {
  id: root

  property var realItems: []
  property var fakeItems: []
  property var items: []
  property bool dnd: false

  readonly property int count: root.items.length

  function rebuild() {
    root.items = root.fakeItems.concat(root.realItems).slice(0, 50)
  }

  function add(notification) {
    notification.tracked = true
    root.realItems = [notification].concat(root.realItems).slice(0, 50)
    root.rebuild()
    if (!root.dnd) Companion.react("curious", "a notification arrived")
  }

  function addFake(data) {
    var item = {
      synthetic: true,
      appName: String(data.appName || "Notification"),
      summary: String(data.summary || ""),
      body: String(data.body || ""),
      tracked: true,
      at: Date.now()
    }
    root.fakeItems = [item].concat(root.fakeItems).slice(0, 50)
    root.rebuild()
    if (!root.dnd) Companion.react("curious", "a notification arrived")
  }

  function remove(notification) {
    root.realItems = root.realItems.filter(function(item) { return item !== notification })
    root.rebuild()
  }

  function dismiss(notification) {
    if (notification && notification.synthetic) {
      root.fakeItems = root.fakeItems.filter(function(item) { return item !== notification })
      root.rebuild()
      return
    }
    try { notification.dismiss() } catch (e) {}
    root.remove(notification)
  }

  function clear() {
    var list = root.realItems
    root.realItems = []
    root.fakeItems = []
    root.rebuild()
    for (var i = 0; i < list.length; i++) {
      try { list[i].dismiss() } catch (e) {}
    }
  }

  property Process fallbackProc: Process {
    command: [Config.platformDir + "/notify-watch"]
    stdout: SplitParser {
      onRead: function(data) {
        try {
          var parsed = JSON.parse(String(data || "").trim())
          if (parsed && typeof parsed === "object") root.addFake(parsed)
        } catch (e) {}
      }
    }
    onRunningChanged: if (!running) fallbackAlive.restart()
  }

  property Timer fallbackAlive: Timer {
    interval: 6000
    repeat: false
    onTriggered: if (!fallbackProc.running) fallbackProc.running = true
  }

  property FileView dndFile: FileView {
    path: Config.userDir + "/dnd.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      try { root.dnd = !!JSON.parse(text() || "{}").on } catch (e) { root.dnd = false }
    }
    onFileChanged: reload()
    onLoadFailed: root.dnd = false
  }

  Component.onCompleted: {
    if (!fallbackProc.running) fallbackProc.running = true
    dndFile.reload()
  }

  NotificationServer {
    id: server
    keepOnReload: true
    imageSupported: true
    bodyMarkupSupported: true
    actionsSupported: false
    persistenceSupported: false

    onNotification: function(notification) {
      root.add(notification)
      notification.closed.connect(function() { root.remove(notification) })
    }
  }
}
