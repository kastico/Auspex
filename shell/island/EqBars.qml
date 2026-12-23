import QtQuick
import QtQuick.Shapes
import ".."
import "spectrum.js" as Spectrum

// Music visualiser for the compact Island, five bands in, two styles out:
//   bars         - five segmented bars with falling peak caps
//   oscilloscope - three phase-locked rings whose shape follows the bands
// Band values are smoothed once per frame (fast attack, short release), so the
// visuals snap to the beat instead of trailing the 20 Hz audio feed.
Item {
  id: root

  property color tint: Config.color("accent", "#4c8dff")
  property real level: -1          // mean loudness 0..1, -1 when there is no audio
  property var levels: []          // five band values 0..1
  property string style: "bars"    // bars | oscilloscope

  readonly property int bandCount: 5
  readonly property bool live: root.level >= 0
  property var shown: [0, 0, 0, 0, 0]
  property var peaks: [0, 0, 0, 0, 0]
  property real phase: 0
  readonly property real energy: {
    var sum = 0
    for (var i = 0; i < root.bandCount; i++) sum += Number(root.shown[i]) || 0
    return sum / root.bandCount
  }

  // Fit the 21 px music slot in the compact island.
  implicitWidth: root.style === "oscilloscope" ? 20 : 19
  implicitHeight: root.style === "oscilloscope" ? 20 : 16

  Timer {
    interval: 16
    repeat: true
    running: root.visible
    onTriggered: {
      var targets = []
      for (var i = 0; i < root.bandCount; i++) {
        targets.push(root.live && root.levels.length > i ? Number(root.levels[i]) : 0)
      }
      root.shown = Spectrum.stepAll(root.shown, targets, 0.85, 0.16)
      var next = []
      for (var j = 0; j < root.bandCount; j++) {
        next.push(Math.max(root.shown[j], (Number(root.peaks[j]) || 0) - 0.012))
      }
      root.peaks = next
      root.phase += 0.09 + 0.16 * root.energy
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
          color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.14)
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          height: Math.max(2, root.shown[index] * parent.height)
          radius: 1.25
          color: root.tint
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          height: 1.5
          radius: 0.75
          color: Qt.lighter(root.tint, 1.35)
          visible: root.peaks[index] > 0.06
          y: parent.height - Math.min(parent.height - 1.5, Math.max(2, root.peaks[index] * parent.height)) - 1.5
        }
      }
    }
  }

  // ----- oscilloscope -----
  // Each ring is a circle bent by the bands: low, mid and high drive
  // different harmonics. Rings differ in size, weight, spin and centre drift.
  function ring(trace) {
    var w = root.width
    var h = root.height
    var radius = Math.min(w, h) / 2 - 1.2
    var scale = [0.96, 0.82, 0.68, 0.52, 0.36][trace]
    var dir = trace % 2 === 0 ? 1 : -1
    var spin = root.phase * dir * (1 + trace * 0.4)
    var low = (root.shown[0] + root.shown[1]) / 2
    var mid = root.shown[2]
    var high = (root.shown[3] + root.shown[4]) / 2
    var drift = trace === 0 ? 0 : 0.9
    var cx = w / 2 + drift * Math.cos(root.phase * 0.45 + trace * 2.1)
    var cy = h / 2 + drift * Math.sin(root.phase * 0.55 + trace * 2.1)
    var steps = 60
    var text = ""
    for (var i = 0; i < steps; i++) {
      var a = i / steps * Math.PI * 2
      var wave = low * Math.cos(2 * a + spin)
        + mid * Math.cos(3 * a - 1.7 * spin)
        + high * Math.cos(5 * a + 2.3 * spin)
      var k = Math.max(-1, Math.min(1, wave / 2.2))
      var r = radius * scale * (1 + 0.2 * k)
      var t = a + root.phase * 0.12 * dir
      var x = cx + Math.cos(t) * r
      var y = cy + Math.sin(t) * r
      text += (i === 0 ? "M" : " L") + x.toFixed(2) + " " + y.toFixed(2)
    }
    return text + " Z"
  }

  // ----- oscilloscope -----
  Shape {
    visible: root.style === "oscilloscope"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 1.0)
      strokeWidth: 1.3
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.ring(0) }
    }

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.85)
      strokeWidth: 1.1
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.ring(1) }
    }

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.72)
      strokeWidth: 0.9
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.ring(2) }
    }

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.6)
      strokeWidth: 0.7
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.ring(3) }
    }

    ShapePath {
      strokeColor: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, 0.5)
      strokeWidth: 0.55
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.ring(4) }
    }
  }
}
