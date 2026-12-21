import QtQuick
import Quickshell
import "."

// Lightweight `bar` host given to adapted extensions. It provides Auspex's
// palette and geometry, plus the small subset of host calls plugins use.
QtObject {
  readonly property color foreground: Config.color("foreground", "#e6dfd1")
  readonly property color background: Config.color("barBackground", "#0e1114")
  readonly property color barForeground: foreground
  readonly property color accent: Config.color("accent", "#f04a32")
  readonly property color urgent: Config.color("urgent", "#e05a3a")
  readonly property string fontFamily: Config.value(Config.font, "family", "monospace")
  readonly property bool vertical: false
  readonly property int barSize: Config.value(Config.bar, "height", 31)
  readonly property string position: "top"
  readonly property int iconSlot: 27
  readonly property int iconFont: 13
  readonly property int iconSize: 13
  readonly property int statusSlot: 21
  property QtObject shell: null

  function run(command) { Quickshell.execDetached(["sh", "-c", String(command)]) }
  function showTooltip() {}
  function hideTooltip() {}
  function switchPanelFrom() { return false }
}
