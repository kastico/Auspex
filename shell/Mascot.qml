import QtQuick

// The companion's face. Its expression follows its mood and it blinks now and
// then.
Item {
  id: mascot

  property int size: 20
  property string mood: Companion.mood
  property bool animate: true

  readonly property string face: mascot.mood === "happy" ? "^▽^"
    : (mascot.mood === "curious" ? "•o•" : (mascot.mood === "sleepy" ? "-_-" : "•_•"))

  implicitWidth: faceText.implicitWidth
  implicitHeight: faceText.implicitHeight

  Text {
    id: faceText
    anchors.centerIn: parent
    text: mascot.face
    color: Config.color("accent", "#f04a32")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: mascot.size
  }

  SequentialAnimation on opacity {
    running: mascot.animate
    loops: Animation.Infinite
    PauseAnimation { duration: 2800 }
    NumberAnimation { from: 1.0; to: 0.3; duration: 90 }
    NumberAnimation { from: 0.3; to: 1.0; duration: 90 }
  }
}
