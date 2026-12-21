import QtQuick
import Quickshell.Services.Notifications

// Owns org.freedesktop.Notifications and keeps the current notification list.
Item {
  id: root

  property var items: []
  readonly property int count: root.items.length

  function add(notification) {
    notification.tracked = true
    root.items = [notification].concat(root.items).slice(0, 50)
    Companion.react("curious", "a notification arrived")
  }

  function remove(notification) {
    root.items = root.items.filter(function(item) { return item !== notification })
  }

  function dismiss(notification) {
    try { notification.dismiss() } catch (e) {}
    root.remove(notification)
  }

  function clear() {
    var list = root.items
    root.items = []
    for (var i = 0; i < list.length; i++) {
      try { list[i].dismiss() } catch (e) {}
    }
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
