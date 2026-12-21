pragma Singleton
import QtQuick

// Auspex's own subset of the legacy design-token surface used by extensions.
QtObject {
  id: root

  property int fontBaseSize: 12
  property bool reduceMotion: false
  readonly property int cornerRadius: 6
  readonly property int normalBorderWidth: 1

  readonly property QtObject font: QtObject {
    readonly property string family: "monospace"
    readonly property int baseSize: root.fontBaseSize
    readonly property int caption: Math.max(9, Math.round(root.fontBaseSize * 0.84))
    readonly property int bodySmall: Math.max(9, Math.round(root.fontBaseSize * 0.92))
    readonly property int body: root.fontBaseSize
    readonly property int subtitle: root.fontBaseSize + 1
    readonly property int title: root.fontBaseSize + 2
    readonly property int heading: root.fontBaseSize + 4
    readonly property int display: root.fontBaseSize + 12
    readonly property int icon: root.fontBaseSize + 2
  }

  readonly property QtObject spacing: QtObject {
    readonly property int hairline: 1
    readonly property int xxs: 2
    readonly property int xs: 4
    readonly property int sm: 6
    readonly property int md: 8
    readonly property int lg: 12
    readonly property int xl: 16
    readonly property int controlPaddingX: 8
    readonly property int controlPaddingY: 5
    readonly property int controlGap: 6
    readonly property int controlHeight: 26
    readonly property int rowPaddingX: 8
    readonly property int labelGap: 8
    readonly property int popupRowHeight: 28
    readonly property int panelGap: 14
    readonly property int numberFieldWidth: 104
    readonly property int inputPaddingY: 6
    readonly property int dropdownWidth: 160
  }

  readonly property QtObject bar: QtObject {
    readonly property int iconSlot: 27
    readonly property int iconFont: 13
    readonly property int iconSize: 13
    readonly property int statusSlot: 21
  }

  function space(px) { return Number(px) || 0 }
  function spaceReal(px) { return Number(px) || 0 }
  function duration(ms) { return root.reduceMotion ? 0 : (Number(ms) || 0) }

  function tint(c, a) {
    var r = c && c.r !== undefined ? c.r : 1
    var g = c && c.g !== undefined ? c.g : 1
    var b = c && c.b !== undefined ? c.b : 1
    return Qt.rgba(r, g, b, Math.max(0, Math.min(1, Number(a) || 0)))
  }
  function selectedFillFor(fg, accent) { return tint(accent || "#f04a32", 0.18) }
  function hoverFillFor(fg, accent) { return tint(fg || "#e6dfd1", 0.08) }
  function controlFill(focused, hot, fg, accent) {
    if (focused) return tint(accent || "#f04a32", 0.16)
    if (hot) return tint(fg || "#e6dfd1", 0.10)
    return "transparent"
  }
  function selectedStateColor(fg, accent) { return accent || "#f04a32" }
  function hoverStateColor(fg, accent) { return fg || "#e6dfd1" }
  function selectionFillFor(fg, accent) { return tint(accent || "#f04a32", 0.30) }
}
