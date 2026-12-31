import QtQuick
import QtQuick.Shapes
import "spectrum.js" as Spectrum

// Background spectrum for the Now Playing page: crisp bars fan out of the
// bottom-right corner across the page, with two sweeping corner rings.
Item {
  id: root

  clip: true

  property color primary: "#e6dfd1"
  property color secondary: "#8b918f"
  property var levels: []
  property real level: -1
  property bool active: false
  property bool live: true

  readonly property int barCount: 44
  property var bands: [0, 0, 0, 0, 0]
  property real smooth: 0
  property real spin: 0

  function bandColor(index, alpha) {
    var t = root.barCount > 1 ? index / (root.barCount - 1) : 0
    var r = root.primary.r + (root.secondary.r - root.primary.r) * t
    var g = root.primary.g + (root.secondary.g - root.primary.g) * t
    var b = root.primary.b + (root.secondary.b - root.primary.b) * t
    return Qt.rgba(r, g, b, alpha === undefined ? 1 : alpha)
  }

  function barAngle(index) {
    return -index * 90 / Math.max(1, root.barCount - 1)
  }

  function maxLength(angleDeg) {
    var rad = angleDeg * Math.PI / 180
    var dx = Math.sin(rad)
    var dy = -Math.cos(rad)
    var px = root.width - 2
    var py = root.height - 2
    var sidePad = 14
    var topPad = 3
    var limit = 1200
    if (dx < -0.001) limit = Math.min(limit, Math.max(12, px - sidePad) / -dx)
    else if (dx > 0.001) limit = Math.min(limit, 6 / dx)
    if (dy < -0.001) limit = Math.min(limit, Math.max(12, py - topPad) / -dy)
    else if (dy > 0.001) limit = Math.min(limit, 2 / dy)
    // Cap the reach to a quarter-circle so the fan is a smaller, rounder
    // corner shape; the radius still reaches the top edge on the right.
    limit = Math.min(limit, root.height - 4)
    return Math.max(24, limit)
  }

  function barValue(index) {
    var t = root.barCount > 1 ? index / (root.barCount - 1) : 0
    return Math.max(0, Math.min(1, Spectrum.bandAt(root.bands, t)))
  }

  function barLength(index) {
    var max = root.maxLength(root.barAngle(index))
    var value = root.barValue(index)
    if (!root.active) return Math.max(8, max * 0.16)
    var floor = 0.80
    var level = Math.min(1, value * 1.15 + root.smooth * 0.30)
    return Math.max(10, max * (floor + (1 - floor) * level))
  }

  Timer {
    interval: 16
    repeat: true
    running: root.live
    onTriggered: {
      var targets = [0, 0, 0, 0, 0]
      if (root.levels && root.levels.length > 0) {
        for (var i = 0; i < 5; i++) targets[i] = Number(root.levels[i] || 0)
      } else if (root.active && root.level >= 0) {
        targets = [root.level, root.level, root.level, root.level, root.level]
      }
      root.bands = Spectrum.stepAll(root.bands, targets, 0.85, 0.14)
      var sum = 0
      for (var j = 0; j < 5; j++) sum += Number(root.bands[j]) || 0
      var target = sum / 5
      root.smooth += (target - root.smooth) * (target > root.smooth ? 0.2 : 0.08)
      if (root.active) root.spin += 0.22 + root.smooth * 1.4
    }
  }

  // Sweeping corner rings
  ColorRing {
    width: 250; height: 250
    x: root.width - 2 - width / 2
    y: root.height - 2 - height / 2
    primary: root.primary
    secondary: root.secondary
    angle: root.spin * 0.7
    thickness: 1.4
    opacity: root.active ? 0.20 + root.smooth * 0.12 : 0.08
  }

  ColorRing {
    width: 280; height: 280
    x: root.width - 2 - width / 2
    y: root.height - 2 - height / 2
    primary: root.secondary
    secondary: root.primary
    angle: -root.spin * 0.45
    thickness: 1.1
    opacity: root.active ? 0.13 + root.smooth * 0.08 : 0.05
  }

  // Fan of spectrum bars out of the bottom-right corner
  Repeater {
    model: root.barCount

    Item {
      id: barHolder
      required property int index
      readonly property real value: root.barValue(index)
      readonly property real length: root.barLength(index)
      readonly property real fullLength: root.maxLength(root.barAngle(index))
      readonly property real barColor: root.bandColor(index, 1)
      readonly property real thickness: 2.4 + value * 2.2

      x: root.width - 2
      y: root.height - 2
      rotation: root.barAngle(index) + Math.sin((root.spin + index * 4) * Math.PI / 180) * 0.4

      // Full-page baseline ray: always reaches the page edge so the fan spans
      // the whole width and height, even between loud spectrum peaks.
      Rectangle {
        x: -(1.4 + barHolder.value * 0.6) / 2
        y: -barHolder.fullLength
        width: 1.4 + barHolder.value * 0.6
        height: barHolder.fullLength
        radius: width / 2
        color: Qt.rgba(barHolder.barColor.r, barHolder.barColor.g, barHolder.barColor.b,
          root.active ? 0.07 + barHolder.value * 0.11 : 0.03)
      }

      // Bright audio-reactive tip travelling along that ray.
      Rectangle {
        x: -barHolder.thickness / 2
        y: -barHolder.length
        width: barHolder.thickness
        height: barHolder.length
        radius: width / 2
        color: Qt.rgba(barHolder.barColor.r, barHolder.barColor.g, barHolder.barColor.b,
          root.active ? 0.22 + barHolder.value * 0.38 : 0.08)
      }
    }
  }
}
