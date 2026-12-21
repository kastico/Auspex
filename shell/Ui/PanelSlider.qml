import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var bar: null
  property real minimum: 0
  property real maximum: 100
  property real step: 1
  property bool integer: false
  property real value: 0
  property real liveValue: root.dragging ? root.dragValue : root.value
  property int tickCount: 0
  property bool dragging: false
  property real dragValue: 0
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color trackColor: Util.alpha(foreground, 0.14)
  property color fillColor: Util.alpha(accent, 0.55)
  signal moved(real value)
  signal released(real value)

  enabled: true
  opacity: enabled ? 1 : 0.45
  implicitHeight: 22

  function clampValue(v) {
    var n = Math.max(root.minimum, Math.min(root.maximum, Number(v)))
    if (root.step > 0) n = root.minimum + Math.round((n - root.minimum) / root.step) * root.step
    if (root.integer) n = Math.round(n)
    return Math.max(root.minimum, Math.min(root.maximum, n))
  }
  function fromX(x) {
    var w = Math.max(1, root.width - 12)
    var frac = Math.max(0, Math.min(1, (x - 6) / w))
    return root.clampValue(root.minimum + frac * (root.maximum - root.minimum))
  }
  function ratio() {
    if (root.maximum <= root.minimum) return 0
    return Math.max(0, Math.min(1, (root.liveValue - root.minimum) / (root.maximum - root.minimum)))
  }
  function nudge(delta) {
    var next = root.clampValue(root.liveValue + delta)
    root.dragValue = next
    root.moved(next)
    root.released(next)
  }

  Rectangle {
    id: track
    x: 6
    y: Math.round((root.height - height) / 2)
    width: Math.max(1, root.width - 12)
    height: 4
    radius: 2
    color: root.trackColor
  }
  Rectangle {
    x: 6
    y: track.y
    width: Math.round(track.width * root.ratio())
    height: track.height
    radius: 2
    color: root.fillColor
  }
  Rectangle {
    id: knob
    width: 12
    height: 12
    radius: 6
    y: Math.round((root.height - height) / 2)
    x: 6 + Math.round((track.width - width) * root.ratio())
    color: root.enabled ? root.accent : Util.alpha(root.foreground, 0.4)
    border.width: 1
    border.color: Util.alpha(root.foreground, 0.35)
  }

  MouseArea {
    anchors.fill: parent
    enabled: root.enabled
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    preventStealing: true
    onPressed: function(mouse) {
      root.dragging = true
      root.dragValue = root.fromX(mouse.x)
      root.moved(root.dragValue)
    }
    onPositionChanged: function(mouse) {
      if (!root.dragging) return
      root.dragValue = root.fromX(mouse.x)
      root.moved(root.dragValue)
    }
    onReleased: function(mouse) {
      if (!root.dragging) return
      root.dragging = false
      root.released(root.dragValue)
    }
    onCanceled: root.dragging = false
    onWheel: function(wheel) {
      var direction = wheel.angleDelta.y > 0 ? 1 : -1
      root.nudge(direction * (root.step > 0 ? root.step : 1))
    }
  }
}
