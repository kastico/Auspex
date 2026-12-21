import QtQuick
import qs.Commons
import qs.Commons as Commons

// Reusable row surface: paints cursor/hover fill and outline behind children.
Item {
  id: root
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property bool hasCursor: false
  property bool fill: false
  property bool current: false
  property color currentFill: Commons.Color.accent
  property bool outline: false
  property real radius: Style.cornerRadius

  Rectangle {
    anchors.fill: parent
    radius: root.radius
    color: root.current
      ? root.currentFill
      : (root.hasCursor ? Util.alpha(root.accent, 0.12)
        : (root.fill ? Util.alpha(root.foreground, 0.06) : "transparent"))
    border.width: root.hasCursor || root.outline ? 1 : 0
    border.color: root.hasCursor ? Util.alpha(root.accent, 0.75) : Util.alpha(root.foreground, 0.2)
  }
}
