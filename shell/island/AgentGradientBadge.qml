import QtQuick

// One round compact badge blending every working agent colour into a spinning
// conic gradient. Breathes while any agent works and rings when one needs input.
// The gradient is painted at 4x and scaled down so the tiny badge stays smooth.
Item {
  id: root

  property var colors: []
  property int size: 12
  property bool breathing: false
  property bool attention: false
  readonly property bool multi: root.colors && root.colors.length > 1
  readonly property int oversample: 4
  property real phase: 0

  width: root.size
  height: root.size
  transformOrigin: Item.Center

  onColorsChanged: {
    colorCanvas.requestPaint()
    glossCanvas.requestPaint()
  }
  onWidthChanged: {
    colorCanvas.requestPaint()
    glossCanvas.requestPaint()
  }
  onHeightChanged: {
    colorCanvas.requestPaint()
    glossCanvas.requestPaint()
  }

  NumberAnimation on phase {
    running: root.visible && root.multi
    loops: Animation.Infinite
    from: 0
    to: 360
    duration: root.breathing ? 4200 : 9000
    easing.type: Easing.Linear
  }

  Item {
    id: surface
    width: root.size * root.oversample
    height: width
    anchors.centerIn: parent
    scale: 1 / root.oversample
    transformOrigin: Item.Center
    layer.enabled: true
    layer.smooth: true

    Canvas {
      id: colorCanvas
      anchors.fill: parent
      antialiasing: true
      rotation: root.phase
      transformOrigin: Item.Center

      onPaint: {
        var ctx = getContext("2d")
        var w = width
        var h = height
        ctx.clearRect(0, 0, w, h)
        var cx = w / 2
        var cy = h / 2
        var radius = Math.max(1, Math.min(w, h) / 2 - 1.5)
        var list = root.colors && root.colors.length > 0 ? root.colors : ["#9a9a9a"]
        var count = Math.max(72, list.length * 24)
        for (var i = 0; i < count; i++) {
          var t = i / count
          var seg = t * list.length
          var idx = Math.floor(seg) % list.length
          var next = (idx + 1) % list.length
          var f = seg - Math.floor(seg)
          var c1 = Qt.color(list[idx])
          var c2 = Qt.color(list[next])
          var color = Qt.rgba(
            c1.r + (c2.r - c1.r) * f,
            c1.g + (c2.g - c1.g) * f,
            c1.b + (c2.b - c1.b) * f,
            1
          )
          var a0 = t * Math.PI * 2 - Math.PI / 2
          var a1 = (i + 1) / count * Math.PI * 2 - Math.PI / 2 + 0.02
          ctx.beginPath()
          ctx.moveTo(cx, cy)
          ctx.arc(cx, cy, radius, a0, a1)
          ctx.closePath()
          ctx.fillStyle = color
          ctx.fill()
        }
      }
    }

    Canvas {
      id: glossCanvas
      anchors.fill: parent
      antialiasing: true

      onPaint: {
        var ctx = getContext("2d")
        var w = width
        var h = height
        ctx.clearRect(0, 0, w, h)
        var cx = w / 2
        var cy = h / 2
        var radius = Math.max(1, Math.min(w, h) / 2 - 1.5)
        var gloss = ctx.createRadialGradient(cx - radius * 0.35, cy - radius * 0.42, 0, cx, cy, radius * 1.05)
        gloss.addColorStop(0, "rgba(255,255,255,0.42)")
        gloss.addColorStop(0.45, "rgba(255,255,255,0.06)")
        gloss.addColorStop(1, "rgba(0,0,0,0.18)")
        ctx.beginPath()
        ctx.arc(cx, cy, radius, 0, Math.PI * 2)
        ctx.closePath()
        ctx.fillStyle = gloss
        ctx.fill()
      }
    }
  }

  Rectangle {
    id: ring
    anchors.centerIn: parent
    width: root.size + 5
    height: width
    radius: height / 2
    color: "transparent"
    border.width: 1
    border.color: root.colors && root.colors.length > 0 ? root.colors[0] : "#9a9a9a"
    visible: root.attention
    opacity: 0.7

    ParallelAnimation {
      running: root.attention
      loops: Animation.Infinite
      NumberAnimation { target: ring; property: "scale"; from: 0.8; to: 1.25; duration: 1100; easing.type: Easing.OutCubic }
      NumberAnimation { target: ring; property: "opacity"; from: 0.65; to: 0; duration: 1100; easing.type: Easing.OutCubic }
    }
  }

  SequentialAnimation on scale {
    running: root.breathing && !root.attention
    loops: Animation.Infinite
    NumberAnimation { from: 1.0; to: 1.08; duration: 750; easing.type: Easing.InOutSine }
    NumberAnimation { from: 1.08; to: 1.0; duration: 750; easing.type: Easing.InOutSine }
  }

  SequentialAnimation on opacity {
    running: root.breathing && !root.attention
    loops: Animation.Infinite
    NumberAnimation { from: 1; to: 0.72; duration: 750; easing.type: Easing.InOutSine }
    NumberAnimation { from: 0.72; to: 1; duration: 750; easing.type: Easing.InOutSine }
  }
}
