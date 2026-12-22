import QtQuick
import ".."

// Equalizer bars: five rounded bars with a soft gradient. Live FFT bands drive
// the heights while audio is playing; otherwise a smooth phase wave keeps the
// compact island alive. Heights animate so 20fps audio samples feel fluid.
Row {
  id: root

  property color tint: Config.color("accent", "#4c8dff")
  property bool moving: true
  property real level: -1
  property var levels: []
  property real phase: 0
  readonly property int barCount: 5

  height: 14
  spacing: 1.5

  function amplitude(index) {
    if (root.level >= 0) {
      var value
      if (root.levels.length > 1) {
        value = Number(root.levels[index % root.levels.length]) || 0
      } else {
        var mix = 0.55 + 0.45 * (0.5 + 0.5 * Math.sin(root.phase * 1.4 + index * 0.9))
        value = Number(root.level) * mix
      }
      value = Math.max(0, Math.min(1, value))
      return 0.12 + 0.88 * Math.sqrt(value)
    }
    if (!root.moving) return 0.26 + 0.12 * Math.cos(index * 1.1)
    var a = Math.abs(Math.sin(root.phase * 1.7 + index * 0.95))
    var b = 0.55 + 0.45 * Math.abs(Math.sin(root.phase * 0.62 + index * 1.31))
    return 0.18 + 0.82 * a * b
  }

  Timer {
    interval: 33
    repeat: true
    running: root.moving || root.level >= 0
    onTriggered: root.phase += 0.17
  }

  Repeater {
    model: root.barCount

    Rectangle {
      id: bar
      required property int index
      width: 2.5
      radius: 1.25
      color: root.tint
      gradient: Gradient {
        GradientStop { position: 0; color: Qt.lighter(root.tint, 1.4) }
        GradientStop { position: 1; color: root.tint }
      }
      readonly property real amplitude: root.amplitude(bar.index)
      height: Math.max(2.5, Math.min(root.height, root.height * bar.amplitude))
      y: Math.round((root.height - height) / 2)
      Behavior on height {
        NumberAnimation { duration: 95; easing.type: Easing.OutQuad }
      }
    }
  }
}
