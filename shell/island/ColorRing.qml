import QtQuick
import QtQuick.Shapes

// Thin ring painted with a rotating two-colour gradient.
Item {
  id: root

  property color primary: "#4c8dff"
  property color secondary: "#4c8dff"
  property real angle: 0
  property real thickness: 2

  readonly property real radius: Math.max(2, Math.min(width, height) / 2 - 1)
  readonly property string pathText: {
    var c = Math.min(width, height) / 2
    var r1 = root.radius
    var r2 = Math.max(1, r1 - root.thickness)
    return "M" + c + " " + (c - r1)
      + " A" + r1 + " " + r1 + " 0 1 1 " + c + " " + (c + r1)
      + " A" + r1 + " " + r1 + " 0 1 1 " + c + " " + (c - r1) + " Z "
      + "M" + c + " " + (c - r2)
      + " A" + r2 + " " + r2 + " 0 1 1 " + c + " " + (c + r2)
      + " A" + r2 + " " + r2 + " 0 1 1 " + c + " " + (c - r2) + " Z"
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
      fillRule: ShapePath.OddEvenFill
      strokeColor: "transparent"
      fillGradient: ConicalGradient {
        centerX: root.width / 2
        centerY: root.height / 2
        angle: root.angle
        GradientStop { position: 0.0; color: root.primary }
        GradientStop { position: 0.5; color: root.secondary }
        GradientStop { position: 1.0; color: root.primary }
      }
      PathSvg { path: root.pathText }
    }
  }
}
