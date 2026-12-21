import QtQuick
import Quickshell
import Quickshell.Networking
import ".."

BarButton {
  id: root

  readonly property var devices: Networking.devices && Networking.devices.values ? Networking.devices.values : []
  readonly property bool wired: root.devices.some(function(d) { return d && d.type === DeviceType.Wired && d.connected })
  readonly property var wifiDevice: {
    var list = root.devices
    for (var i = 0; i < list.length; i++)
      if (list[i] && list[i].type === DeviceType.Wifi) return list[i]
    return null
  }
  readonly property bool wifiConnected: {
    if (!root.wifiDevice || !root.wifiDevice.networks || !root.wifiDevice.networks.values) return false
    var nets = root.wifiDevice.networks.values
    for (var j = 0; j < nets.length; j++)
      if (nets[j] && nets[j].connected) return true
    return false
  }
  readonly property bool online: root.wired || root.wifiConnected

  glyph: root.wired ? "󰈀" : (root.online || Networking.wifiEnabled ? "󰖟" : "󰖪")
  active: root.ui && root.ui.popup === "network"
  textColor: root.online ? Config.color("foreground", "#ffffff") : Config.color("muted", "#9a9a9a")
  onClicked: root.togglePopup("network")
}
