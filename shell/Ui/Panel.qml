import QtQuick
import qs.Commons
import qs.Commons as Commons

// Base for legacy popup panels. The panel item itself lives in the bar slot;
// KeyboardPanel in the same file draws the floating card when opened.
Item {
  id: root

  property var bar: null
  property string moduleName: ""
  property var settings: ({})
  property string ipcTarget: ""
  property bool manageIpc: true
  property bool popoutSwitchClosing: false
  property bool openedFromHotkey: false
  property alias controller: panelController

  readonly property bool opened: panelController.open
  readonly property color barForeground: bar && bar.barForeground !== undefined
    ? bar.barForeground
    : (bar && bar.foreground !== undefined ? bar.foreground : Commons.Color.foreground)

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }
  function open() { panelController.show() }
  function openFromHotkey() { openedFromHotkey = true; panelController.show() }
  function close() { panelController.hide() }
  function toggle() { if (opened) close(); else open() }
  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }
  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root, direction)
    return false
  }

  PanelController { id: panelController }
}
