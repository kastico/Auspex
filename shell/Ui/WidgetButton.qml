import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var bar: null
  property string text: ""
  property string tooltipText: ""
  property real fixedWidth: -1
  property real fixedHeight: -1
  property real fontSize: Style.font.body
  property string fontFamily: bar && bar.fontFamily ? bar.fontFamily : Style.font.family
  property color foreground: bar && bar.foreground !== undefined ? bar.foreground : Commons.Color.foreground
  property color activeColor: bar && bar.urgent !== undefined ? bar.urgent : Commons.Color.urgent
  property bool active: false
  property bool dimmed: false
  property bool labelVisible: true
  property real pressScale: 1

  signal pressed(int button)

  visible: text !== ""
  opacity: dimmed ? 0.45 : 1
  implicitWidth: fixedWidth > 0 ? fixedWidth
    : Math.max(16, label.implicitWidth + 18)
  implicitHeight: fixedHeight > 0 ? fixedHeight
    : (bar && bar.barSize ? bar.barSize : 31)

  Text {
    id: label
    visible: root.labelVisible
    anchors.centerIn: parent
    text: root.text
    color: root.active ? root.activeColor : root.foreground
    font.family: root.fontFamily
    font.pixelSize: root.fontSize
    renderType: Text.NativeRendering
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onEntered: if (root.bar && root.bar.showTooltip && root.tooltipText !== "") root.bar.showTooltip(root, root.tooltipText)
    onExited: if (root.bar && root.bar.hideTooltip) root.bar.hideTooltip(root)
    onClicked: function(mouse) { root.pressed(mouse.button) }
  }
}
