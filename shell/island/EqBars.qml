import QtQuick
import ".."

// Tiny equalizer: three bars bouncing while playing. When `level` is 0..1 the
// bars follow the live audio; with level < 0 they use an idle bounce.
Row {
  id: root

  property color tint: Config.color("accent", "#f04a32")
  property bool moving: true
  property real level: -1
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
      property real animated: bar.modelData
      readonly property real live: root.level >= 0
        ? Math.max(0.08, Math.min(1, root.level * (0.55 + bar.modelData * 0.75)))
        : bar.animated
      height: Math.max(2, Math.round(root.height * Math.max(0.08, Math.min(1, bar.live))))
      y: Math.round((root.height - height) / 2)

      SequentialAnimation on animated {
        running: root.moving && root.level < 0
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
