import QtQuick
import Quickshell
import Quickshell.Bluetooth
import ".."

BarButton {
  id: root

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property var devices: Bluetooth.devices && Bluetooth.devices.values ? Bluetooth.devices.values : []
  readonly property bool powered: root.adapter !== null && root.adapter.enabled
  readonly property bool connected: root.devices.some(function(d) { return d && d.connected })

  visible: root.adapter !== null

  glyph: !root.powered ? "󰂲" : (root.connected ? "󰂱" : "󰂯")
  active: root.ui && root.ui.popup === "bluetooth"
  textColor: !root.powered
    ? Config.color("muted", "#9a9a9a")
    : root.connected ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
  onClicked: root.togglePopup("bluetooth")
}
