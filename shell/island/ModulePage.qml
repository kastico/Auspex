import QtQuick

// Hosts a third-party or user island module from ~/.config/auspex/extensions.
// The module QML receives `ui`, `notifier`, `moduleId`, `moduleConfig` and a
// `requestClose()` function, and is sized to the panel width.
Item {
  id: page

  property string moduleId: ""
  property string entry: ""
  property var ui
  property var notifier
  property var moduleConfig: ({})
  property real availableHeight: 320
  readonly property var contentItem: loader.status === Loader.Ready ? loader.item : null
  readonly property real contentHeight: Math.min(availableHeight,
    Math.max(60, contentItem ? (contentItem.implicitHeight > 0 ? contentItem.implicitHeight : (contentItem.height > 0 ? contentItem.height : 120)) : 120) + 4)

  function close() {
    if (page.ui && page.ui.island) {
      page.ui.island.extension = ""
      page.ui.island.page = "home"
    }
  }

  Loader {
    id: loader
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: Math.max(60, page.contentItem ? (page.contentItem.implicitHeight > 0 ? page.contentItem.implicitHeight : (page.contentItem.height > 0 ? page.contentItem.height : 120)) : 120)
    active: page.entry !== ""
    source: page.entry !== "" ? "file://" + page.entry : ""

    onLoaded: {
      if (!item) return
      item.width = Qt.binding(function() { return loader.width })
      if ("ui" in item) item.ui = page.ui
      if ("notifier" in item) item.notifier = page.notifier
      if ("moduleId" in item) item.moduleId = page.moduleId
      if ("moduleConfig" in item) item.moduleConfig = page.moduleConfig
      if ("requestClose" in item) item.requestClose = page.close
    }
    onStatusChanged: if (status === Loader.Error) console.warn("Auspex: cannot load module " + page.moduleId + " at " + page.entry)
  }
}
