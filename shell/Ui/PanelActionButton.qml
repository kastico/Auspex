import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root

  property var bar: null
  property string iconText: ""
  property string tooltipText: ""
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body
  property bool focusable: false
  property real size: Style.space(24)
  property real radius: Style.cornerRadius
  property color hoverColor: Util.alpha(foreground, 0.12)
  property color color: "transparent"
  property color background: "transparent"
  property bool outlined: false
  property bool bordered: false
  property var borderSpec: null
  property bool hasCursor: false

  signal clicked()
  signal hovered(bool hovered)

  readonly property bool containsMouse: mouse.containsMouse
  readonly property bool hot: containsMouse || hasCursor || activeFocus
  readonly property bool _hot: root.hot

  enabled: true
  opacity: enabled ? 1 : 0.4
  activeFocusOnTab: focusable
  implicitWidth: size
  implicitHeight: size

  Rectangle {
    anchors.fill: parent
    radius: root.radius
    color: root.color !== "transparent" ? root.color : (root.hot ? root.hoverColor : "transparent")
    border.width: (root.outlined || root.bordered || root.hot) ? 1 : 0
    border.color: root.activeFocus || root.hasCursor ? root.accent : Util.alpha(root.foreground, 0.25)
  }

  Text {
    anchors.centerIn: parent
    text: root.iconText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: root.fontSize
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled
    cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onEntered: { root.hovered(true); if (root.bar && root.bar.showTooltip && root.tooltipText !== "") root.bar.showTooltip(root, root.tooltipText) }
    onExited: { root.hovered(false); if (root.bar && root.bar.hideTooltip) root.bar.hideTooltip(root) }
    onClicked: { if (root.focusable) root.forceActiveFocus(); root.clicked() }
  }

  Keys.onReturnPressed: if (root.enabled) root.clicked()
  Keys.onEnterPressed: if (root.enabled) root.clicked()
  Keys.onSpacePressed: if (root.enabled) root.clicked()
}
