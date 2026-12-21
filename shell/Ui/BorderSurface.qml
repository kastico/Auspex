import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: root
  property var borderSpec: null
  property color foreground: Commons.Color.foreground
  property real padding: 0
  property real leftPadding: padding
  property real rightPadding: padding
  property real topPadding: padding
  property real bottomPadding: padding
  readonly property real contentLeftInset: leftPadding
  readonly property real contentRightInset: rightPadding
  readonly property real contentTopInset: topPadding
  readonly property real contentBottomInset: bottomPadding

  radius: Style.cornerRadius

  function applyBorder() {
    var spec = root.borderSpec
    if (!spec || typeof spec !== "object") {
      border.width = 0
      return
    }
    border.width = Math.max(spec.width !== undefined ? Number(spec.width) : 1, 0)
    border.color = spec.color !== undefined ? spec.color : Util.alpha(root.foreground, 0.18)
  }
  onBorderSpecChanged: applyBorder()
  Component.onCompleted: applyBorder()
}
