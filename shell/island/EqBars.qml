import QtQuick
import ".."

// Tiny equalizer: three bars bouncing while playing. Heights are driven by
// per-bar `level` animations so they are visible in both the compact wing and
// the music page.
Row {
  id: root

  property color tint: Config.color("accent", "#f04a32")
  property bool moving: true
  height: 12
  spacing: 2

  Repeater {
    model: [0.36, 0.78, 0.52]

    Rectangle {
      id: bar
      required property int index
      required property real modelData
      width: 2
      radius: 1
      color: root.tint
      property real level: bar.modelData
      height: Math.max(2, Math.round(root.height * Math.max(0.08, Math.min(1, bar.level))))
      y: Math.round((root.height - height) / 2)

      SequentialAnimation on level {
        running: root.moving
        loops: Animation.Infinite
        NumberAnimation {
          from: 0.25 + bar.index * 0.08
          to: 0.95 - bar.index * 0.12
          duration: 420 + bar.index * 130
          easing.type: Easing.InOutSine
        }
        NumberAnimation {
          from: 0.95 - bar.index * 0.12
          to: 0.32 + bar.index * 0.1
          duration: 480 + bar.index * 110
          easing.type: Easing.InOutSine
        }
      }
    }
  }
}
