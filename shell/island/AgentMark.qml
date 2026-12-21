import QtQuick
import ".."
import "agents.js" as Agents

// A provider mark: bare colored glyph in the compact wings, tinted tile in cards.
Item {
  id: root

  property string agentId: ""
  property string agentName: ""
  property int size: 14
  property bool tile: false
  property bool breathing: false
  property bool pulse: false

  readonly property var provider: Agents.info(agentId, agentName)
  readonly property color tint: root.provider.tint

  implicitWidth: root.tile ? root.size : Math.ceil(glyph.implicitWidth)
  implicitHeight: root.size

  Rectangle {
    visible: root.tile
    anchors.fill: parent
    radius: Math.round(root.size * 0.3)
    color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.16)
  }

  Text {
    id: glyph
    anchors.centerIn: parent
    text: root.provider.glyph
    color: root.tint
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: root.tile ? Math.max(8, Math.round(root.size * 0.52)) : root.size
    font.bold: root.tile || root.provider.glyph.length > 1
  }

  Rectangle {
    id: pulseRing
    visible: root.pulse
    anchors.centerIn: parent
    width: root.size + 8
    height: width
    radius: width / 2
    color: "transparent"
    border.width: 1
    border.color: root.tint
    opacity: 0.6

    ParallelAnimation {
      running: root.pulse
      loops: Animation.Infinite
      NumberAnimation { target: pulseRing; property: "scale"; from: 0.7; to: 1.25; duration: 1200; easing.type: Easing.OutCubic }
      NumberAnimation { target: pulseRing; property: "opacity"; from: 0.55; to: 0; duration: 1200; easing.type: Easing.OutCubic }
    }
  }

  SequentialAnimation on opacity {
    running: root.breathing
    loops: Animation.Infinite
    NumberAnimation { from: 1; to: 0.55; duration: 650; easing.type: Easing.InOutSine }
    NumberAnimation { from: 0.55; to: 1; duration: 650; easing.type: Easing.InOutSine }
  }
}
