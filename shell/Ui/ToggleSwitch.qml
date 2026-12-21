import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property bool checked: false
  property bool hasCursor: false
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property real trackHeight: 20
  property bool busy: false
  property bool interactive: true
  readonly property bool containsMouse: mouse.containsMouse
  readonly property bool hovered: mouse.containsMouse
  signal toggled()
  signal hovered(bool hovered)

  enabled: true
  opacity: enabled ? 1 : 0.45
  implicitWidth: Math.max(34, trackHeight * 1.9)
  implicitHeight: trackHeight + 4
  activeFocusOnTab: true

  Rectangle {
    id: track
    anchors.centerIn: parent
    width: parent.width
    height: root.trackHeight
    radius: height / 2
    color: root.checked ? Util.alpha(root.accent, 0.28) : Util.alpha(root.foreground, 0.10)
    border.width: 1
    border.color: root.hasCursor || mouse.containsMouse || root.activeFocus
      ? root.accent
      : (root.checked ? root.accent : Util.alpha(root.foreground, 0.28))
  }
  Rectangle {
    width: Math.max(8, root.trackHeight - 8)
    height: width
    radius: width / 2
    anchors.verticalCenter: track.verticalCenter
    x: root.checked ? track.width - width - 4 : 4
    color: root.checked ? root.accent : root.foreground
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled && root.interactive
    cursorShape: Qt.PointingHandCursor
    onEntered: root.hovered(true)
    onExited: root.hovered(false)
    onClicked: {
      root.forceActiveFocus()
      root.toggled()
    }
  }
  Keys.onLeftPressed: if (root.enabled && root.interactive) root.toggled()
  Keys.onRightPressed: if (root.enabled && root.interactive) root.toggled()
  Keys.onSpacePressed: if (root.enabled && root.interactive) root.toggled()
  Keys.onReturnPressed: if (root.enabled && root.interactive) root.toggled()
}
