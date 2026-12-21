import QtQuick
import ".."

BarButton {
  id: root

  readonly property var stats: Services.stats

  function pct(value) {
    return Math.round(value || 0) + "%"
  }

  readonly property string gpuText: root.stats.gpu && root.stats.gpu.percent !== null
    ? "  GPU " + root.pct(root.stats.gpu.percent)
    : ""

  glyph: "CPU " + root.pct(root.stats.cpu)
    + "  RAM " + root.pct(root.stats.ram ? root.stats.ram.percent : 0)
    + root.gpuText

  active: root.ui && root.ui.popup === "system"
  onClicked: root.togglePopup("system")
}
