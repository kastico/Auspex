import QtQuick
import QtQuick.Shapes

// Rounded shape for the Island. Compact it is a pill (equal radii); open it is
// the hanging notch: small top shoulders and larger bottom corners. Both radii
// are explicit so the Island can morph between the two continuously.
Item {
  id: root

  property color fill: "#101010"
  property color stroke: "transparent"
  property real strokeWidth: 1
  property real topRadius: -1
  property real bottomRadius: -1
  // MacOS-style shoulders: concave quarter circles at the top corners that
  // flare the shape out into the screen edge. 0 keeps the plain outline.
  property real shoulderRadius: 0

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
      fillColor: root.fill
      strokeColor: root.stroke
      strokeWidth: root.strokeWidth
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.outline() }
    }
  }

  function outline() {
    var W = root.width
    var H = root.height
    if (W <= 0 || H <= 0) return "M0 0Z"

    var t = root.topRadius >= 0 ? root.topRadius : Math.min(14, H * 0.19)
    var b = root.bottomRadius >= 0 ? root.bottomRadius : Math.min(28, H * 0.34)
    t = Math.max(0, Math.min(t, W / 2, H / 2))
    b = Math.max(0, Math.min(b, W / 2, H / 2))

    var k = 0.55228475
    var f = function(n) { return Math.round(n * 100) / 100 }
    var w = f(W), h = f(H), tk = t * k, bk = b * k, t1 = t * (1 - k), b1 = b * (1 - k)

    var sh = Math.max(0, Math.min(root.shoulderRadius, W / 2 - 1, H / 2))
    if (sh > 0.5) {
      var sb = Math.min(b, W / 2 - sh, H / 2)
      var sbk = sb * k
      var s1 = sb * (1 - k)
      return "M0 0"
        + " Q" + f(sh) + " 0 " + f(sh) + " " + f(sh)
        + " L" + f(sh) + " " + f(H - sb)
        + " C" + f(sh) + " " + f(H - s1) + " " + f(sh + s1) + " " + h + " " + f(sh + sb) + " " + h
        + " L" + f(W - sh - sb) + " " + h
        + " C" + f(W - sh - s1) + " " + h + " " + f(W - sh) + " " + f(H - s1) + " " + f(W - sh) + " " + f(H - sb)
        + " L" + f(W - sh) + " " + f(sh)
        + " Q" + f(W - sh) + " 0 " + w + " 0Z"
    }

    return "M" + f(t) + " 0"
      + " L" + f(W - t) + " 0"
      + " C" + f(W - t1) + " 0 " + w + " " + f(t1) + " " + w + " " + f(t)
      + " L" + w + " " + f(H - b)
      + " C" + w + " " + f(H - b1) + " " + f(W - b1) + " " + h + " " + f(W - b) + " " + h
      + " L" + f(b) + " " + h
      + " C" + f(b1) + " " + h + " 0 " + f(H - b1) + " 0 " + f(H - b)
      + " L0 " + f(t)
      + " C0 " + f(t1) + " " + f(t1) + " 0 " + f(t) + " 0Z"
  }
}
