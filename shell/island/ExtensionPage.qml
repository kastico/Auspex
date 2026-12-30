import QtQuick
import QtQuick.Layouts
import ".."
import "widgetMeta.js" as Meta

// The content of a widget's popup, embedded inside the Island as a page.
// Built-in widgets load their popup QML with the card background removed.
// Extensions load their own Panel.qml: the panel's floating card is
// re-anchored over this page and made transparent, so its content appears
// inside the Island while the panel stays the same instance the extension
// already knows how to drive.
Item {
  id: page

  property string widgetId: ""
  property var ui
  property var notifier
  property Item panel: null
  property bool releasing: false
  property int availableHeight: 340
  signal panelClosed()

  readonly property string popupFile: page.popupFor(page.widgetId)
  readonly property bool nativePopup: page.popupFile !== ""
  // shortcut: extension panels are only embedded from Auspex's own
  // ~/.config/auspex/extensions; an extension from another project is not embedded: it loads as a widget but
  // opens inline instead of its Panel. Add a probe when that matters.
  readonly property string extensionDir: {
    var id = String(page.widgetId || "")
    if (id === "" || id.indexOf("/") >= 0 || id.indexOf(":") >= 0 || id.indexOf(".") < 0) return ""
    return Config.userDir + "/extensions/" + id
  }
  readonly property string panelFile: page.extensionDir !== "" ? page.extensionDir + "/Panel.qml" : ""
  readonly property bool hasPanel: page.panelFile !== "" && !page.nativePopup
  readonly property real contentHeight: {
    if (page.nativePopup) return Math.max(88, surface.height + 4)
    if (page.panel) return Math.min(Math.max(240, page.panel.loadedContentHeight + 8), page.availableHeight)
    return 108
  }

  function popupFor(id) {
    switch (String(id || "")) {
    case "Audio": return "AudioPopup.qml"
    case "Network": return "NetworkPopup.qml"
    case "Bluetooth": return "BluetoothPopup.qml"
    case "Display": return "DisplayPopup.qml"
    case "System": return "SystemPopup.qml"
    case "AiUsage": return "AiUsagePopup.qml"
    case "Notifications": return "NotificationsPopup.qml"
    case "Sandboxes": return "SandboxesPopup.qml"
    default: return ""
    }
  }

  // The KeyboardPanel is the item that owns loadedContent and the
  // embeddedHost hook; find it without knowing the extension's layout.
  function findPanel(item) {
    if (!item) return null
    if (item.embeddedHost !== undefined && item.loadedContent !== undefined
        && typeof item.dismiss === "function") return item
    var kids = item.children || []
    for (var i = 0; i < kids.length; i++) {
      var found = page.findPanel(kids[i])
      if (found) return found
    }
    return null
  }

  function releaseEmbed() {
    if (!page.panel) return
    page.releasing = true
    if (typeof page.panel.dismiss === "function") page.panel.dismiss()
    page.panel.embeddedHost = null
    page.panel = null
    page.releasing = false
  }

  onWidgetIdChanged: page.releaseEmbed()
  onVisibleChanged: if (!page.visible) page.releaseEmbed()

  // The embedded panel closed itself (outside click, its own close button):
  // leave the extension page instead of staying on an empty one.
  Connections {
    target: page.panel
    function onOpenChanged() {
      if (!page.releasing && page.panel && !page.panel.open) page.panelClosed()
    }
  }

  // Native popup content, card chrome removed.
  Flickable {
    id: flick
    visible: page.nativePopup
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: surface.height
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Rectangle {
      id: surface
      width: flick.width - 8
      height: loader.status === Loader.Ready && loader.item ? loader.item.height : 88
      radius: 16
      color: Config.color("islandSurface", "#12ffffff")
      border.width: 1
      border.color: Config.color("islandHairline", "#1fffffff")
      clip: true

      Loader {
        id: loader
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        source: page.nativePopup ? Qt.resolvedUrl("../" + page.popupFile) : ""
        onLoaded: {
          if (!item) return
          item.width = Qt.binding(function() { return surface.width })
          if ("color" in item) item.color = "transparent"
          if ("border" in item) {
            item.border.width = 0
            item.border.color = "transparent"
          }
          if ("notifier" in item) item.notifier = page.notifier
          if ("ui" in item) item.ui = page.ui
        }
      }
    }
  }

  Rectangle {
    visible: flick.contentHeight > flick.height
    width: 3
    height: Math.max(18, flick.height * flick.height / Math.max(1, flick.contentHeight))
    radius: 1.5
    color: Config.color("islandScroll", "#33ffffff")
    x: flick.width - 3
    y: flick.contentHeight > flick.height
      ? flick.contentY / (flick.contentHeight - flick.height) * (flick.height - height)
      : 0
  }

  // Where an extension panel draws once it is re-anchored over the Island.
  Item {
    id: embedHost
    visible: page.hasPanel
    anchors.fill: parent
  }

  ExtensionHostBar { id: embeddedBar }

  Loader {
    id: panelLoader
    active: page.hasPanel && page.visible
    source: page.hasPanel ? "file://" + page.panelFile : ""
    onLoaded: {
      if (!item) return
      if ("bar" in item) item.bar = embeddedBar
      if ("anchorItem" in item) item.anchorItem = embedHost
      if ("settings" in item) item.settings = ({})
      // The bar's own panel instance owns the extension's IPC target.
      if ("manageIpc" in item) item.manageIpc = false
      page.panel = page.findPanel(item)
      if (page.panel) {
        page.panel.embeddedHost = embedHost
        if (typeof item.open === "function") item.open()
      }
    }
    onActiveChanged: if (!active) page.panel = null
  }

  // Fallback for widgets that expose no panel: the live bar widget.
  Rectangle {
    visible: !page.nativePopup && page.panel === null
    anchors.fill: parent
    radius: 16
    color: Config.color("islandSurface", "#12ffffff")
    border.width: 1
    border.color: Config.color("islandHairline", "#1fffffff")

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      spacing: 12

      WidgetHost {
        modelData: page.widgetId
        ui: page.ui
        notifier: page.notifier
      }

      Text {
        Layout.fillWidth: true
        text: Meta.titleFor(page.widgetId)
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
        font.bold: true
      }
    }
  }
}
