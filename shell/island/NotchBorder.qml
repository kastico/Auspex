import QtQuick
import QtQuick.Shapes
import "spectrum.js" as Spectrum

// Segmented spectrum around the compact Island. Short bars stand on the rim of
// the active shape, one every 3 px, and the rim itself is drawn as a thin
// track. Bass sits at the bottom centre and the treble runs to the sides.
//   inner: bars grow into the Island.
//   outer: bars grow out of the Island, never above the top of the screen.
// A flush (notch) shape keeps its top edge open, so nothing touches the display.
Item {
  id: root

  property color tint: "#4c8dff"
  property var levels: []          // five band values 0..1
  property real shoulder: 0        // concave top shoulders (notch)
  property real topRadius: 0
  property real bottomRadius: 0
  property bool flush: false       // shape sits on the top edge of the screen
  property bool outer: false
  property real headroom: 0        // px from this item's top to the top of the screen
  property real spacing: 3
  property real barWidth: 1.6
  property real maxLength: root.outer ? 9 : 5
  property var shown: [0, 0, 0, 0, 0]

  Timer {
    interval: 16
    repeat: true
    running: root.visible
    onTriggered: {
      var targets = []
      for (var i = 0; i < 5; i++) targets.push(root.levels.length > i ? Number(root.levels[i]) : 0)
      root.shown = Spectrum.stepAll(root.shown, targets, 0.85, 0.16)
    }
  }

  // Rim samples with their outward normals. Recomputed only when the shape
  // changes; the bars themselves are rebuilt per frame from these.
  readonly property var geom: root.buildGeometry(root.width, root.height, root.shoulder,
    root.topRadius, root.bottomRadius, root.flush, root.headroom, root.spacing)

  function buildGeometry(W, H, shoulderIn, topIn, bottomIn, flushIn, headroomIn, gap) {
    if (W <= 0 || H <= 0) return { pts: [], closed: false }
    var sh = Math.max(0, Math.min(shoulderIn, W / 2 - 1, H / 2))
    var t = Math.max(0, Math.min(topIn, W / 2, H / 2))
    var b = Math.max(0, Math.min(bottomIn, W / 2, H / 2))
    var lx = sh > 0.5 ? sh : 0
    var rx = W - lx
    var ty = sh > 0.5 ? sh : t
    var seq = []
    var i, a, q

    // Top-left: concave shoulder (notch) or rounded corner.
    if (sh > 0.5) {
      for (i = 0; i <= 12; i++) {
        q = i / 12
        seq.push({ x: 2 * (1 - q) * q * sh + q * q * sh, y: q * q * sh })
      }
    } else {
      for (i = 0; i <= 8; i++) {
        a = -Math.PI / 2 - Math.PI / 2 * i / 8
        seq.push({ x: t + t * Math.cos(a), y: t + t * Math.sin(a) })
      }
    }
    // Left side, bottom-left corner, bottom, bottom-right corner, right side.
    seq.push({ x: lx, y: H - b })
    for (i = 0; i <= 8; i++) {
      a = Math.PI - Math.PI / 2 * i / 8
      seq.push({ x: lx + b + b * Math.cos(a), y: H - b + b * Math.sin(a) })
    }
    seq.push({ x: rx - b, y: H })
    for (i = 0; i <= 8; i++) {
      a = Math.PI / 2 - Math.PI / 2 * i / 8
      seq.push({ x: rx - b + b * Math.cos(a), y: H - b + b * Math.sin(a) })
    }
    seq.push({ x: rx, y: ty })
    // Top-right: concave shoulder or rounded corner, back to the top edge.
    if (sh > 0.5) {
      for (i = 0; i <= 12; i++) {
        q = i / 12
        var rq = 1 - q
        seq.push({ x: rq * rq * rx + 2 * rq * q * rx + q * q * W, y: rq * rq * sh })
      }
    } else {
      for (i = 0; i <= 8; i++) {
        a = -Math.PI / 2 * i / 8
        seq.push({ x: W - t + t * Math.cos(a), y: t + t * Math.sin(a) })
      }
    }

    // A flush shape has no top edge, so its outline is open there.
    var closed = !flushIn
    var samples = Spectrum.resample(seq, gap, closed)
    var n = samples.length
    var out = []
    for (i = 0; i < n; i++) {
      var prev = closed ? samples[(i - 1 + n) % n] : samples[Math.max(0, i - 1)]
      var next = closed ? samples[(i + 1) % n] : samples[Math.min(n - 1, i + 1)]
      var tx = next.x - prev.x
      var ty2 = next.y - prev.y
      var len = Math.sqrt(tx * tx + ty2 * ty2) || 1
      var nx = -ty2 / len
      var ny = tx / len
      // Make the normal point out of the shape, whatever the traversal order.
      if (Spectrum.inside(seq, samples[i].x + nx * 0.6, samples[i].y + ny * 0.6)) {
        nx = -nx
        ny = -ny
      }
      // Growing outward must stop at the top of the screen.
      var room = 1e9
      if (ny < -0.05) room = Math.max(0, (samples[i].y + headroomIn) / -ny)
      out.push({
        x: samples[i].x, y: samples[i].y, nx: nx, ny: ny,
        u: Math.min(1, Math.abs(samples[i].x - W / 2) / (W / 2)),
        room: room
      })
    }
    return { pts: out, closed: closed }
  }

  function bars() {
    var list = root.geom.pts
    var text = ""
    for (var i = 0; i < list.length; i++) {
      var p = list[i]
      var amp = Math.max(0, Math.min(1, Spectrum.bandAt(root.shown, p.u) * 1.15))
      var len = 1 + (root.maxLength - 1) * amp
      // Against the display edge the bars shrink away toward the top.
      if (root.flush) {
        var fade = Math.min(1, Math.max(0, p.y / 12))
        len *= fade * fade * (3 - 2 * fade)
      }
      var sign = root.outer ? 1 : -1
      if (root.outer) len = Math.min(len, p.room)
      var ex = p.x + p.nx * sign * len
      var ey = p.y + p.ny * sign * len
      text += "M" + p.x.toFixed(2) + " " + p.y.toFixed(2)
        + " L" + ex.toFixed(2) + " " + ey.toFixed(2) + " "
    }
    return text
  }

  function track() {
    var list = root.geom.pts
    if (list.length === 0) return ""
    var text = "M" + list[0].x.toFixed(2) + " " + list[0].y.toFixed(2)
    for (var i = 1; i < list.length; i++) {
      text += " L" + list[i].x.toFixed(2) + " " + list[i].y.toFixed(2)
    }
    return text + (root.geom.closed ? " Z" : "")
  }

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.4)
      strokeWidth: 1
      fillColor: "transparent"
      PathSvg { path: root.track() }
    }

    ShapePath {
      strokeColor: root.tint
      strokeWidth: root.barWidth
      fillColor: "transparent"
      capStyle: ShapePath.FlatCap
      PathSvg { path: root.bars() }
    }
  }
}
