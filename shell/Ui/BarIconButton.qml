import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var bar: null
  property string text: ""
  property string tooltipText: ""
  property bool active: false
  property bool dimmed: false
  property real slotSize: 0
  property Component iconComponent: null
  property color foreground: bar && bar.foreground !== undefined ? bar.foreground : Commons.Color.foreground
  property color activeColor: bar && bar.urgent !== undefined ? bar.urgent : Commons.Color.urgent
  property string fontFamily: bar && bar.fontFamily ? bar.fontFamily : Style.font.family
  property real fontSize: Style.font.body
  readonly property real iconSize: Style.bar.iconSize
  readonly property bool containsMouse: mouseArea.containsMouse
  readonly property bool tooltipHovered: root.containsMouse && root.tooltipText !== ""

  signal pressed(int button)

  implicitWidth: slotSize > 0 ? slotSize : Math.max(18, Math.max(label.implicitWidth, 16) + 10)
  implicitHeight: bar && bar.barSize ? bar.barSize : 31

  Rectangle {
    anchors.fill: parent
    anchors.margins: 2
    radius: 4
    color: root.active ? Util.alpha(root.activeColor, 0.18)
      : (mouseArea.containsMouse ? Util.alpha(root.foreground, 0.10) : "transparent")
  }

  Text {
    id: label
    visible: root.iconComponent === null
    anchors.centerIn: parent
    text: root.text
    color: root.active ? root.activeColor : root.foreground
    font.family: root.fontFamily
    font.pixelSize: root.fontSize
    opacity: root.dimmed ? 0.45 : 1
  }

  Item {
    id: iconHost
    anchors.fill: parent
    visible: root.iconComponent !== null
    Loader {
      anchors.fill: parent
      active: root.iconComponent !== null
      sourceComponent: root.iconComponent
      onLoaded: if (item) {
        item.width = Qt.binding(function() { return iconHost.width })
        item.height = Qt.binding(function() { return iconHost.height })
      }
    }
  }

  MouseArea {
    id: mouseArea
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onEntered: if (root.bar && root.bar.showTooltip && root.tooltipText !== "") root.bar.showTooltip(root, root.tooltipText)
    onExited: if (root.bar && root.bar.hideTooltip) root.bar.hideTooltip(root)
    onClicked: function(mouse) { root.pressed(mouse.button) }
  }
}
