import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// Floating surface for adapted legacy panels. The plugin supplies its content
// item through `content:`; Auspex reparents it into its own ink card and shows
// it in a full-screen layer overlay anchored under the bar widget.
Item {
  id: root

  property Item anchorItem: null
  property var owner: null
  property var bar: null
  property bool open: false
  property Item focusTarget: null
  property Item content: null
  // Set while the island hosts this panel: the card then follows that item's
  // screen rectangle and draws no background of its own, so the panel looks
  // like an island page instead of a floating popup.
  property Item embeddedHost: null
  readonly property bool embedded: root.embeddedHost !== null
  readonly property rect embeddedRect: {
    if (!root.embeddedHost) return Qt.rect(0, 0, 0, 0)
    var point = root.embeddedHost.mapToItem(null, 0, 0)
    return Qt.rect(Math.round(point.x), Math.round(point.y),
                   Math.round(root.embeddedHost.width), Math.round(root.embeddedHost.height))
  }
  property real contentWidth: 380
  property real contentHeight: 320
  property bool centerOnBar: true
  property real padding: 12
  property real verticalContentInset: 12
  property var borderSpec: null

  readonly property Item loadedContent: root.content
  readonly property real loadedContentHeight: root.content ? Math.max(0, root.content.implicitHeight) : 0
  readonly property real barHeight: bar && bar.barSize ? bar.barSize : 31
  readonly property var targetWindow: {
    try {
      if (root.anchorItem && root.anchorItem.QsWindow && root.anchorItem.QsWindow.window)
        return root.anchorItem.QsWindow.window
    } catch (e) {}
    return null
  }
  readonly property var targetScreen: root.targetWindow && root.targetWindow.screen
    ? root.targetWindow.screen
    : (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
  readonly property real screenWidth: root.targetScreen ? root.targetScreen.width : 1920
  readonly property real screenHeight: root.targetScreen ? root.targetScreen.height : 1080
  readonly property real availableCardWidth: Math.max(240, root.screenWidth - 24)
  readonly property real availableCardHeight: Math.max(180, root.screenHeight - root.barHeight - 24)
  readonly property real cardWidth: root.embedded
    ? Math.max(1, root.embeddedRect.width)
    : Math.min(Math.max(200, root.contentWidth + root.padding * 2), root.screenWidth - 16)
  readonly property real cardHeight: root.embedded
    ? Math.max(1, root.embeddedRect.height)
    : Math.min(Math.max(96, root.contentHeight + root.padding * 2), root.screenHeight - root.barHeight - 16)

  readonly property point anchorPoint: {
    if (!root.centerOnBar && root.anchorItem) {
      var p = root.anchorItem.mapToItem(null, root.anchorItem.width / 2, root.anchorItem.height)
      return Qt.point(p.x, p.y)
    }
    return Qt.point(root.screenWidth / 2, root.barHeight)
  }
  readonly property real cardX: root.embedded
    ? root.embeddedRect.x
    : Math.max(8, Math.min(root.screenWidth - root.cardWidth - 8,
      Math.round(root.centerOnBar ? (root.screenWidth - root.cardWidth) / 2 : root.anchorPoint.x - root.cardWidth / 2)))
  readonly property real cardY: root.embedded
    ? root.embeddedRect.y
    : Math.max(root.barHeight + 4, Math.min(root.screenHeight - root.cardHeight - 8,
      Math.round(root.anchorPoint.y + 6)))

  visible: false

  function fittedContentWidth(value) {
    var cap = Math.max(180, root.screenWidth - root.padding * 2 - 24)
    return Math.max(140, Math.min(Number(value) || 360, cap))
  }
  function fittedContentHeight(value, maximum) {
    var cap = maximum !== undefined && maximum !== null ? Number(maximum) : 560
    cap = Math.min(cap, root.screenHeight - root.barHeight - root.padding * 2 - 24)
    return Math.max(72, Math.min(Number(value) || 0, cap))
  }
  function adoptChildContent() {
    if (root.content) return
    var list = root.children
    // Plugins may place helper-only items (shortcuts) before the real content.
    for (var i = list.length - 1; i >= 0; i--) {
      var child = list[i]
      if (child && child !== win) {
        root.content = child
        break
      }
    }
  }
  function attachContent() {
    if (!root.content) return
    try {
      root.content.parent = body
      root.content.anchors.fill = body
      root.content.visible = true
    } catch (e) {
      console.warn("Auspex: extension panel content failed to attach: " + e)
    }
  }
  function ensureContent() {
    root.adoptChildContent()
    root.attachContent()
  }
  function activateFocus() {
    var target = root.focusTarget || root.loadedContent
    if (target && typeof target.forceActiveFocus === "function") target.forceActiveFocus()
  }
  function dismiss() {
    if (root.owner && typeof root.owner.close === "function") root.owner.close()
    else if (root.owner && root.owner.controller) root.owner.controller.hide()
    else root.open = false
  }

  onOpenChanged: {
    if (root.open) {
      root.attachContent()
      Qt.callLater(function() { root.attachContent(); root.activateFocus() })
    }
  }
  onContentChanged: {
    root.attachContent()
    if (root.open) Qt.callLater(function() { root.activateFocus() })
  }
  Component.onCompleted: {
    root.adoptChildContent()
    root.attachContent()
  }

  PanelWindow {
    id: win
    visible: root.open
    screen: root.targetScreen
    color: "transparent"
    anchors { top: true; left: true; right: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    Rectangle {
      id: card
      x: root.cardX
      y: root.cardY
      width: root.cardWidth
      height: root.cardHeight
      z: 1
      radius: root.embedded ? 0 : Style.cornerRadius + 4
      color: root.embedded ? "transparent" : Commons.Color.popups.background
      border.width: root.embedded ? 0 : 1
      border.color: Util.alpha(Commons.Color.accent, 0.55)
      clip: true
      opacity: root.open ? 1 : 0

      MouseArea {
        anchors.fill: parent
        onClicked: {}
      }

      Item {
        id: body
        anchors.fill: parent
        anchors.margins: root.embedded ? 0 : root.padding
      }
    }
  }

  Keys.onEscapePressed: root.dismiss()
}
