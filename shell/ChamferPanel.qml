import QtQuick
import "."

// Auspex surface: a cut-corner panel drawn once per size/color change.
Item {
  id: root

  property color fill: Config.color("cardBackground", "#f514191d")
  property color stroke: Config.color("cardBorder", "#40f04a32")
  property int chamfer: Config.value(Config.window, "chamfer", 4)
  property real strokeWidth: 1

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: true
    renderStrategy: Canvas.Cooperative
    onPaint: {
      var ctx = getContext("2d")
      ctx.reset()
      var w = width
      var h = height
      if (w <= 0 || h <= 0) return
      var c = Math.max(0, Math.min(root.chamfer, w / 2, h / 2))
      var inset = root.strokeWidth / 2
      ctx.beginPath()
      ctx.moveTo(c + inset, inset)
      ctx.lineTo(w - c - inset, inset)
      ctx.lineTo(w - inset, c + inset)
      ctx.lineTo(w - inset, h - c - inset)
      ctx.lineTo(w - c - inset, h - inset)
      ctx.lineTo(c + inset, h - inset)
      ctx.lineTo(inset, h - c - inset)
      ctx.lineTo(inset, c + inset)
      ctx.closePath()
      ctx.fillStyle = root.fill
      ctx.fill()
      if (root.strokeWidth > 0) {
        ctx.strokeStyle = root.stroke
        ctx.lineWidth = root.strokeWidth
        ctx.stroke()
      }
    }
  }

  onWidthChanged: canvas.requestPaint()
  onHeightChanged: canvas.requestPaint()
  onFillChanged: canvas.requestPaint()
  onStrokeChanged: canvas.requestPaint()
  onChamferChanged: canvas.requestPaint()
  onStrokeWidthChanged: canvas.requestPaint()
}
