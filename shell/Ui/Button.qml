import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root

  property var bar: null
  property string text: ""
  property string iconText: ""
  property string tooltipText: ""
  property real iconSize: Style.font.icon
  property real fontSize: Style.font.body
  property string fontFamily: Style.font.family
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color background: "transparent"
  property color hoverColor: Util.alpha(foreground, 0.10)
  property real horizontalPadding: Style.spacing.controlPaddingX
  property real verticalPadding: Style.spacing.controlPaddingY
  property real radius: Style.cornerRadius
  property bool bordered: false
  property bool selected: false
  property bool active: false
  property bool hasCursor: false
  property bool focusable: false
  property bool leftAlign: false
  property bool iconSpinning: false
  property bool outlined: false

  signal clicked()
  signal hovered(bool hovered)

  readonly property bool containsMouse: mouse.containsMouse
  readonly property bool hot: containsMouse || hasCursor || activeFocus
  readonly property bool _hot: root.hot

  enabled: true
  activeFocusOnTab: focusable
  opacity: enabled ? 1 : 0.4

  implicitWidth: Math.max(24, row.implicitWidth + horizontalPadding * 2 + (bordered || outlined ? 2 : 0))
  implicitHeight: Math.max(Style.spacing.controlHeight, row.implicitHeight + verticalPadding * 2 + (bordered || outlined ? 2 : 0))

  Rectangle {
    id: bg
    anchors.fill: parent
    radius: root.radius
    color: root.background.a > 0
      ? root.background
      : (root.selected ? Util.alpha(root.accent, 0.18)
        : (root.hot ? root.hoverColor : "transparent"))
    border.width: (root.bordered || root.outlined || root.activeFocus) ? 1 : 0
    border.color: root.activeFocus || root.selected || root.hasCursor
      ? root.accent
      : Util.alpha(root.foreground, root.bordered ? 0.24 : 0.38)
  }

  Row {
    id: row
    x: root.leftAlign ? root.horizontalPadding : Math.round((root.width - row.implicitWidth) / 2)
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    Text {
      visible: root.iconText !== ""
      anchors.verticalCenter: parent.verticalCenter
      text: root.iconText
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: root.iconSize
      opacity: root.enabled ? 1 : 0.45
    }
    Text {
      id: label
      visible: root.text !== ""
      anchors.verticalCenter: parent.verticalCenter
      text: root.text
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: root.fontSize
      elide: Text.ElideRight
    }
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
