import QtQuick
import Quickshell.Services.UPower
import ".."

Text {
  id: root

  readonly property var device: UPower.displayDevice
  readonly property bool present: root.device !== null && root.device.isPresent
  readonly property real level: root.present ? root.device.percentage : 0
  readonly property bool charging: root.present && root.device.state === UPowerDeviceState.Charging
  readonly property bool low: root.present && !root.charging && root.level <= 0.2

  visible: root.present
  text: !root.present ? ""
    : root.charging ? "󰂄"
    : root.level > 0.8 ? "󰁹"
    : root.level > 0.6 ? "󰁾"
    : root.level > 0.4 ? "󰁻"
    : root.level > 0.2 ? "󰁺"
    : "󰂃"
  color: root.low ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
  font.family: Config.value(Config.font, "family", "monospace")
  font.pixelSize: Config.value(Config.font, "size", 12)
  verticalAlignment: Text.AlignVCenter
}
