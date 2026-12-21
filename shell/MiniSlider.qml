import QtQuick
import "."

// Small draggable slider used by popups. value is 0..1.
Item {
  id: root

  property real value: 0
  signal moved(real value)

  implicitWidth: 140
  implicitHeight: 20

  Rectangle {
    id: track
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: 5
    radius: 3
    color: Config.color("border", "#333333")
  }

  Rectangle {
    anchors.verticalCenter: track.verticalCenter
    width: track.width * Math.max(0, Math.min(1, root.value))
    height: track.height
    radius: track.radius
    color: Config.color("accent", "#f04a32")
  }

  Rectangle {
    anchors.verticalCenter: track.verticalCenter
    x: track.width * Math.max(0, Math.min(1, root.value)) - width / 2
    width: 10
    height: 10
    radius: 5
    color: Config.color("foreground", "#ffffff")
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    function update(x) {
      var v = Math.max(0, Math.min(1, x / Math.max(1, root.width)))
      root.value = v
      root.moved(v)
    }
    onPressed: function(mouse) { update(mouse.x) }
    onPositionChanged: function(mouse) { if (pressed) update(mouse.x) }
  }
}
