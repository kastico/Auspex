import QtQuick
import "agents.js" as Agents

// Solid provider badge, no glyph or text: one color per agent. Breathes while
// working and shows a pulsing ring on attention.
Rectangle {
  id: root

  property string agentId: ""
  property string agentName: ""
  property string colorHex: ""
  property int size: 12
  property bool breathing: false
  property bool attention: false
  property bool juggling: false
  property int juggleIndex: 0
  property real jugglePhase: 0

  readonly property var provider: Agents.info(agentId, agentName)
  readonly property color tint: root.colorHex !== "" ? root.colorHex : root.provider.tint
  readonly property real juggleOffset: {
    if (!root.juggling) return 0
    var phase = root.jugglePhase * Math.PI * 2 + (root.juggleIndex % 2) * Math.PI
    return Math.max(0, Math.sin(phase)) * 4.0
  }

  width: root.size
  height: root.size
  radius: width / 2
  antialiasing: true
  color: root.tint
  transform: Translate { y: -root.juggleOffset }

  NumberAnimation on jugglePhase {
    running: root.juggling && root.visible
    loops: Animation.Infinite
    from: 0
    to: 1
    duration: 1200
    easing.type: Easing.Linear
  }

  Rectangle {
    id: ring
    anchors.centerIn: parent
    width: root.size + 5
    height: width
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: root.tint
    visible: root.attention
    opacity: 0.7

    ParallelAnimation {
      running: root.attention
      loops: Animation.Infinite
      NumberAnimation { target: ring; property: "scale"; from: 0.8; to: 1.25; duration: 1100; easing.type: Easing.OutCubic }
      NumberAnimation { target: ring; property: "opacity"; from: 0.65; to: 0; duration: 1100; easing.type: Easing.OutCubic }
    }
  }

  SequentialAnimation on opacity {
    running: root.breathing && !root.attention
    loops: Animation.Infinite
    NumberAnimation { from: 1; to: 0.5; duration: 700; easing.type: Easing.InOutSine }
    NumberAnimation { from: 0.5; to: 1; duration: 700; easing.type: Easing.InOutSine }
  }
}
