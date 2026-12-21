import QtQuick
import "."

// Shared chamfered surface for every lens and Workbench. Spacing tokens here
// keep paddings, icon boxes and text baselines identical across all of them.
ChamferPanel {
  readonly property int contentPadding: Config.value(Config.window, "padding", 14)
  readonly property int rowPadding: Config.value(Config.window, "rowPadding", 8)
  readonly property int iconSize: Config.value(Config.window, "iconSize", 18)
  readonly property int iconGap: Config.value(Config.window, "iconGap", 10)
  readonly property int rowHeight: Config.value(Config.window, "rowHeight", 30)
  readonly property int textInset: rowPadding + iconSize + iconGap

  chamfer: Config.value(Config.window, "chamfer", 4)
  fill: Config.color("cardBackground", "#f514191d")
  stroke: Config.color("cardBorder", "#40f04a32")
  strokeWidth: 1
}
