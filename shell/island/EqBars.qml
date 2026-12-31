import QtQuick
import QtQuick.Shapes
import ".."
import "spectrum.js" as Spectrum

// Music visualiser for the compact Island, five bands in, two styles out:
//   bars         - five segmented bars with falling peak caps
//   oscilloscope - waveform trace of the playing audio, with a faint centre line
//   round-scope  - the same samples wrapped into a smooth closed ring
// Band values are smoothed once per frame (fast attack, short release), so the
// visuals snap to the beat instead of trailing the 20 Hz audio feed.
Item {
  id: root

  property color tint: Config.color("accent", "#4c8dff")
  property color tint2: root.tint
  property real level: -1          // mean loudness 0..1, -1 when there is no audio
  property var levels: []          // five band values 0..1
  property var wave: []            // signed waveform samples -1..1 (oscilloscope)
  property string style: "bars"    // bars | oscilloscope | round-scope
  readonly property bool scope: root.style === "oscilloscope" || root.style === "round-scope"

  readonly property int bandCount: 5
  readonly property bool live: root.level >= 0

  function bandColor(index, alpha) {
    var t = root.bandCount > 1 ? index / (root.bandCount - 1) : 0
    var r = root.tint.r + (root.tint2.r - root.tint.r) * t
    var g = root.tint.g + (root.tint2.g - root.tint.g) * t
    var b = root.tint.b + (root.tint2.b - root.tint.b) * t
    return Qt.rgba(r, g, b, alpha === undefined ? 1 : alpha)
  }
  property var shown: [0, 0, 0, 0, 0]
  property var peaks: [0, 0, 0, 0, 0]
  readonly property real energy: {
    var sum = 0
    for (var i = 0; i < root.bandCount; i++) sum += Number(root.shown[i]) || 0
    return sum / root.bandCount
  }

  // Fit the 21 px music slot in the compact island.
  implicitWidth: root.scope ? 21 : 19
  implicitHeight: root.scope ? 20 : 16

  Timer {
    interval: 16
    repeat: true
    running: root.visible
    onTriggered: {
      var targets = []
      for (var i = 0; i < root.bandCount; i++) {
        targets.push(root.live && root.levels.length > i ? Number(root.levels[i]) : 0)
      }
      root.shown = Spectrum.stepAll(root.shown, targets, 0.95, 0.24)
      var next = []
      for (var j = 0; j < root.bandCount; j++) {
        next.push(Math.max(root.shown[j], (Number(root.peaks[j]) || 0) - 0.012))
      }
      root.peaks = next
    }
  }

  // ----- bars -----
  Row {
    visible: root.style === "bars"
    anchors.centerIn: parent
    height: root.height
    spacing: 1.5

    Repeater {
      model: root.bandCount

      Item {
        required property int index
        width: 2.5
        height: root.height

        Rectangle {
          anchors.fill: parent
          radius: 1.25
          color: root.bandColor(index, 0.14)
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          height: Math.max(2, root.shown[index] * parent.height)
          radius: 1.25
          color: root.bandColor(index)
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          height: 1.5
          radius: 0.75
          color: Qt.lighter(root.bandColor(index), 1.35)
          visible: root.peaks[index] > 0.06
          y: parent.height - Math.min(parent.height - 1.5, Math.max(2, root.peaks[index] * parent.height)) - 1.5
        }
      }
    }
  }

  // ----- oscilloscope: waveform trace -----
  function trace() {
    var n = root.wave.length
    var w = root.width
    var h = root.height
    var mid = h / 2
    if (n < 2) return "M0 " + mid + " L" + w + " " + mid
    var text = ""
    for (var i = 0; i < n; i++) {
      var x = i / (n - 1) * w
      var y = mid - (Number(root.wave[i]) || 0) * mid * 0.92
      text += (i === 0 ? "M" : " L") + x.toFixed(2) + " " + y.toFixed(2)
    }
    return text
  }

  // ----- round-scope: a circular oscilloscope -----
  // The waveform is wrapped once around a ring: a sample above zero pushes the
  // trace outward, below zero pulls it in. Neighbours are blended so the line
  // reads as one soft curve.
  function roundTrace() {
    var n = root.wave.length
    var cx = root.width / 2
    var cy = root.height / 2
    var base = Math.min(root.width, root.height) / 2 - 2.2
    if (n < 3) return ring(base * 0.62)
    var text = ""
    for (var i = 0; i < n; i++) {
      var prev = Number(root.wave[(i - 1 + n) % n]) || 0
      var here = Number(root.wave[i]) || 0
      var next = Number(root.wave[(i + 1) % n]) || 0
      var v = Math.max(-1, Math.min(1, (prev + 2 * here + next) / 4))
      var a = i / n * Math.PI * 2 - Math.PI / 2
      var r = base * (0.62 + 0.34 * v)
      text += (i === 0 ? "M" : " L") + (cx + Math.cos(a) * r).toFixed(2) + " " + (cy + Math.sin(a) * r).toFixed(2)
    }
    return text + " Z"
  }

  function ring(radius) {
    var cx = root.width / 2
    var cy = root.height / 2
    var text = ""
    for (var i = 0; i <= 36; i++) {
      var a = i / 36 * Math.PI * 2 - Math.PI / 2
      text += (i === 0 ? "M" : " L") + (cx + Math.cos(a) * radius).toFixed(2) + " " + (cy + Math.sin(a) * radius).toFixed(2)
    }
    return text + " Z"
  }

  readonly property string traceShape: root.style === "round-scope" ? root.roundTrace() : root.trace()

  Shape {
    visible: root.scope
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    // Faint graticule: the zero line every scope has.
    ShapePath {
      strokeColor: root.bandColor(2, 0.22)
      strokeWidth: 0.6
      fillColor: "transparent"
      PathSvg { path: root.style === "round-scope" ? root.ring(Math.min(root.width, root.height) / 2 - 2.2) : "M0 " + (root.height / 2) + " L" + root.width + " " + (root.height / 2) }
    }

    // Soft glow under the trace.
    ShapePath {
      strokeColor: root.bandColor(2, root.live ? 0.22 : 0.0)
      strokeWidth: 3.2
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      capStyle: ShapePath.RoundCap
      PathSvg { path: root.traceShape }
    }

    ShapePath {
      strokeColor: root.bandColor(2, root.live ? 1.0 : 0.4)
      strokeWidth: root.style === "round-scope" ? 1.0 : 1.1
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      capStyle: ShapePath.RoundCap
      PathSvg { path: root.traceShape }
    }
  }
}
