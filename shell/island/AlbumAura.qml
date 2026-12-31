import QtQuick
import QtQuick.Effects

// Soft album-colour halo behind the rotating artwork. A blurred counter-rotating
// gradient ring breathes with the audio; the cover itself provides the motion.
Item {
  id: root

  property color primary: "#e6dfd1"
  property color secondary: "#8b918f"
  property real energy: 0
  property real angle: 0
  property bool active: false

  implicitWidth: 124
  implicitHeight: 124

  // Blurred rotating gradient halo.
  Item {
    id: haloSource
    anchors.fill: parent
    visible: false

    ColorRing {
      anchors.centerIn: parent
      width: 118
      height: 118
      primary: root.primary
      secondary: root.secondary
      angle: root.angle * 1.05
      thickness: 16
    }
  }

  MultiEffect {
    anchors.fill: parent
    source: haloSource
    blurEnabled: true
    blur: 0.82
    blurMax: 36
    scale: 0.94 + root.energy * 0.10
    opacity: root.active ? 0.70 + root.energy * 0.18 : 0.34
    Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
  }


}
