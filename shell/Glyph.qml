import QtQuick

// Renders a single icon glyph centred on its ink bounds instead of the font
// line box, so symbol fallbacks sit in the middle of their button.
Item {
  id: root

  property string text: ""
  property font font
  property color color: "#ffffff"
  readonly property rect ink: metrics.tightBoundingRect

  implicitWidth: ink.width
  implicitHeight: ink.height

  FontMetrics {
    id: fm
    font: root.font
  }

  TextMetrics {
    id: metrics
    font: root.font
    text: root.text
  }

  Text {
    x: -root.ink.x
    y: -(fm.ascent + root.ink.y)
    text: root.text
    color: root.color
    font: root.font
  }
}
