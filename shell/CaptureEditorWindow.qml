import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "."

// Capture editor: annotate, crop, backdrop, watermark and export a screenshot.
// Opened by platform/screenshot via `auspex ipc editor <path>`. Drawn as a
// centered overlay layer so it floats above tiled windows on every compositor.
PanelWindow {
  id: win

  property var ui

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(980, (win.targetScreen ? win.targetScreen.width : 1920) - 80)
  readonly property int boxH: Math.min(660, (win.targetScreen ? win.targetScreen.height : 1080) - 120)
  property string path: ""
  property string status: ""
  property int imgW: 0
  property int imgH: 0
  property bool imageReady: false
  property string tool: "pen"
  property var annotations: []
  property var draft: null
  property var crop: null
  property var cropDraft: null
  property int backdrop: 0
  property bool watermark: false
  property string watermarkText: "Auspex"
  property bool exporting: false
  property string exportPath: ""
  property string exportAction: ""
  property var recentFiles: []
  property var dragOrigin: null
  property real dragX: 0
  property real dragY: 0

  readonly property var cropRect: {
    if (win.crop && win.crop.w > 0 && win.crop.h > 0) return win.crop
    return { x: 0, y: 0, w: win.imgW, h: win.imgH }
  }
  readonly property int contentPad: {
    if (win.backdrop <= 0 || win.imgW <= 0 || win.imgH <= 0) return 0
    return Math.max(16, Math.round(Math.min(win.imgW, win.imgH) * 0.04))
  }
  readonly property int contentW: win.cropRect.w + 2 * win.contentPad
  readonly property int contentH: win.cropRect.h + 2 * win.contentPad
  readonly property string backdropColor: {
    if (win.backdrop === 1) return "#0e1114"
    if (win.backdrop === 2) return "#e6dfd1"
    if (win.backdrop === 3) return "#f04a32"
    return "#0e1114"
  }
  readonly property string backdropName: ["none", "dark", "light", "accent"][win.backdrop] || "none"
  readonly property real viewScale: {
    if (win.imgW <= 0 || win.imgH <= 0) return 1
    var availW = Math.max(120, previewArea.width - 32)
    var availH = Math.max(100, previewArea.height - 28)
    return Math.min(1, availW / Math.max(1, win.contentW), availH / Math.max(1, win.contentH))
  }
  readonly property int revision: win.ui ? win.ui.editorRevision : 0

  screen: win.targetScreen
  anchors.top: true
  anchors.left: true
  margins.top: Math.max(16, Math.round(((win.targetScreen ? win.targetScreen.height : 1080) - win.boxH) / 2))
  margins.left: Math.max(16, Math.round(((win.targetScreen ? win.targetScreen.width : 1920) - win.boxW) / 2))
  implicitWidth: win.boxW
  implicitHeight: win.boxH
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: win.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: win.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  visible: win.ui ? win.ui.editorOpen : false

  onVisibleChanged: {
    if (win.visible) {
      win.loadConfig()
      win.loadPath(win.ui ? win.ui.editorPath : "")
      keyCatcher.forceActiveFocus()
    } else if (win.ui) {
      win.ui.editorOpen = false
    }
  }
  onRevisionChanged: {
    if (win.visible && win.ui) win.loadPath(win.ui.editorPath)
  }
  onAnnotationsChanged: canvas.requestPaint()
  onDraftChanged: canvas.requestPaint()
  onCropChanged: canvas.requestPaint()
  onCropDraftChanged: canvas.requestPaint()
  onBackdropChanged: canvas.requestPaint()
  onWatermarkChanged: canvas.requestPaint()
  onWatermarkTextChanged: canvas.requestPaint()
  onImageReadyChanged: canvas.requestPaint()
  onViewScaleChanged: canvas.requestPaint()

  function toUrl(path) {
    if (!path) return ""
    var encoded = String(path).split("/").map(function(part) { return encodeURIComponent(part) }).join("/")
    return "file://" + encoded
  }

  function closeWindow() {
    if (win.exporting) return
    if (win.ui) win.ui.editorOpen = false
  }

  function loadPath(path) {
    win.exporting = false
    win.exportAction = ""
    win.path = String(path || "")
    win.annotations = []
    win.draft = null
    win.cropDraft = null
    win.crop = null
    win.backdrop = 0
    win.watermark = false
    win.tool = "pen"
    win.imgW = 0
    win.imgH = 0
    win.imageReady = false
    win.status = ""
    sourceImage.source = ""
    if (win.path !== "") sourceImage.source = win.toUrl(win.path)
    win.refreshRecent()
  }

  function reloadImage() {
    sourceImage.source = ""
    reloadTimer.fileTarget = win.path
    reloadTimer.restart()
  }

  function loadConfig() {
    if (!configProc.running) configProc.running = true
  }

  function refreshRecent() {
    if (!recentProc.running) recentProc.running = true
  }

  function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)) }

  function bounds() { return win.cropRect }

  function toImage(mx, my) {
    var b = win.cropRect
    var cx = mx / win.viewScale - win.contentPad + b.x
    var cy = my / win.viewScale - win.contentPad + b.y
    return { x: win.clamp(cx, b.x, b.x + b.w), y: win.clamp(cy, b.y, b.y + b.h) }
  }

  function strokeWidth() {
    return Math.max(3, Math.round(Math.min(win.imgW || 800, win.imgH || 600) * 0.004))
  }

  function rectOf(a, b) {
    var x = Math.min(a.x, b.x)
    var y = Math.min(a.y, b.y)
    return { x: x, y: y, w: Math.abs(b.x - a.x), h: Math.abs(b.y - a.y) }
  }

  function beginStroke(mx, my) {
    var p = win.toImage(mx, my)
    if (win.tool === "crop") {
      win.dragOrigin = p
      win.cropDraft = { x: p.x, y: p.y, w: 0, h: 0 }
      return
    }
    win.dragOrigin = p
    if (win.tool === "pen") {
      win.draft = { tool: "pen", color: Config.color("accent", "#f04a32"), width: win.strokeWidth(), points: [[p.x, p.y]] }
    } else if (win.tool === "arrow") {
      win.draft = { tool: "arrow", color: Config.color("accent", "#f04a32"), width: win.strokeWidth(),
                    sx: p.x, sy: p.y, ex: p.x, ey: p.y }
    } else {
      win.draft = { tool: win.tool, color: Config.color("accent", "#f04a32"), width: win.strokeWidth(), x: p.x, y: p.y, w: 0, h: 0 }
    }
  }

  function extendStroke(mx, my) {
    if (!win.dragOrigin || !win.draft && win.tool !== "crop") return
    var p = win.toImage(mx, my)
    if (win.tool === "crop") {
      var r = win.rectOf(win.dragOrigin, p)
      var b = win.bounds()
      var x = win.clamp(r.x, b.x, b.x + b.w)
      var y = win.clamp(r.y, b.y, b.y + b.h)
      win.cropDraft = { x: x, y: y, w: Math.min(r.w, b.x + b.w - x), h: Math.min(r.h, b.y + b.h - y) }
      return
    }
    if (win.tool === "pen") {
      var copy = { tool: "pen", color: win.draft.color, width: win.draft.width, points: win.draft.points.concat([[p.x, p.y]]) }
      win.draft = copy
    } else if (win.tool === "arrow") {
      win.draft = { tool: "arrow", color: win.draft.color, width: win.draft.width,
                    sx: win.draft.sx, sy: win.draft.sy, ex: p.x, ey: p.y }
    } else {
      var rect = win.rectOf(win.dragOrigin, p)
      win.draft = { tool: win.tool, color: win.draft.color, width: win.draft.width,
                    x: rect.x, y: rect.y, w: rect.w, h: rect.h }
    }
  }

  function endStroke(mx, my) {
    if (!win.dragOrigin) return
    if (win.tool === "crop") {
      var r = win.cropDraft
      if (r && r.w >= 12 && r.h >= 12) {
        win.crop = { x: Math.round(r.x), y: Math.round(r.y), w: Math.round(r.w), h: Math.round(r.h) }
        win.status = "cropped to " + win.crop.w + "×" + win.crop.h
      }
      win.cropDraft = null
      win.dragOrigin = null
      return
    }
    var shape = win.draft
    win.draft = null
    win.dragOrigin = null
    if (!shape) return
    var keep = false
    if (shape.tool === "pen") keep = shape.points.length > 1
    else if (shape.tool === "arrow") keep = Math.abs(shape.ex - shape.sx) + Math.abs(shape.ey - shape.sy) > 4
    else keep = shape.w >= 4 || shape.h >= 4
    if (keep) win.annotations = win.annotations.concat([shape])
  }

  function undo() {
    if (win.annotations.length === 0) return
    win.annotations = win.annotations.slice(0, win.annotations.length - 1)
  }

  function clearAll() {
    win.annotations = []
    win.draft = null
    win.cropDraft = null
    win.crop = null
    win.status = "cleared"
  }

  function resetCrop() {
    win.crop = null
    win.cropDraft = null
    win.status = "full image"
  }

  function cycleBackdrop() {
    win.backdrop = (win.backdrop + 1) % 4
    win.status = "backdrop: " + win.backdropName
  }

  function exportTo(action) {
    if (win.exporting || !win.imageReady || win.path === "") return
    var target = win.path
    if (action === "copy") target = Config.userDir + "/capture-copy.png"
    else if (action === "pin") target = Config.userDir + "/pinned-" + Date.now() + ".png"
    win.exportAction = action
    win.exportPath = target
    win.exporting = true
    canvas.requestPaint()
  }

  function finishExport(ok) {
    var action = win.exportAction
    var target = win.exportPath
    win.exporting = false
    win.exportAction = ""
    canvas.requestPaint()
    if (!ok) {
      win.status = "could not save"
      return
    }
    if (action === "save") {
      win.annotations = []
      win.draft = null
      win.reloadImage()
      win.status = "saved"
    } else if (action === "copy") {
      copyProc.command = [Config.platformDir + "/screenshot", "clipboard", target]
      if (!copyProc.running) copyProc.running = true
    } else if (action === "pin") {
      Config.ipc("auspex", "pin", target)
      win.status = "pinned"
    }
  }

  function copyPath() {
    if (win.path === "") return
    Quickshell.clipboardText = win.path
    win.status = "path copied"
  }

  function openFolder() {
    if (win.path === "") return
    var idx = win.path.lastIndexOf("/")
    if (idx > 0) Quickshell.execDetached(["xdg-open", win.path.slice(0, idx)])
  }

  function drawAnnotation(ctx, item) {
    if (!item) return
    ctx.lineCap = "round"
    ctx.lineJoin = "round"
    ctx.lineWidth = item.width || 4
    ctx.strokeStyle = item.color || "#f04a32"
    ctx.fillStyle = item.color || "#f04a32"
    if (item.tool === "pen") {
      var pts = item.points || []
      if (pts.length < 2) return
      ctx.beginPath()
      ctx.moveTo(pts[0][0], pts[0][1])
      for (var i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1])
      ctx.stroke()
    } else if (item.tool === "arrow") {
      var x1 = item.x, y1 = item.y, x2 = item.x + item.w, y2 = item.y + item.h
      // arrows store x/y start and signed w/h
      if (item.sx !== undefined) { x1 = item.sx; y1 = item.sy; x2 = item.ex; y2 = item.ey }
      ctx.beginPath()
      ctx.moveTo(x1, y1)
      ctx.lineTo(x2, y2)
      ctx.stroke()
      var angle = Math.atan2(y2 - y1, x2 - x1)
      var len = Math.max(10, (item.width || 4) * 3.4)
      ctx.beginPath()
      ctx.moveTo(x2, y2)
      ctx.lineTo(x2 - len * Math.cos(angle - 0.45), y2 - len * Math.sin(angle - 0.45))
      ctx.moveTo(x2, y2)
      ctx.lineTo(x2 - len * Math.cos(angle + 0.45), y2 - len * Math.sin(angle + 0.45))
      ctx.stroke()
    } else if (item.tool === "box") {
      ctx.strokeRect(item.x, item.y, item.w, item.h)
    } else if (item.tool === "redact") {
      ctx.fillStyle = "#000000"
      ctx.fillRect(item.x, item.y, item.w, item.h)
    } else if (item.tool === "highlight") {
      ctx.fillStyle = "rgba(255, 214, 64, 0.36)"
      ctx.fillRect(item.x, item.y, item.w, item.h)
    }
  }

  property Process configProc: Process {
    command: [Config.platformDir + "/screenshot", "config", "get"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.watermark) win.watermarkText = String(data.watermark)
        } catch (e) {}
      }
    }
  }

  property Process recentProc: Process {
    command: [Config.platformDir + "/screenshot", "recent", "10"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          win.recentFiles = Array.isArray(data.files) ? data.files : []
        } catch (e) {
          win.recentFiles = []
        }
      }
    }
  }

  property Process copyProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          win.status = data.ok ? "copied image to clipboard" : (data.error || "copy failed")
        } catch (e) {
          win.status = "copy failed"
        }
      }
    }
  }

  Timer {
    id: reloadTimer
    property string fileTarget: ""
    interval: 80
    onTriggered: {
      if (reloadTimer.fileTarget !== "") sourceImage.source = win.toUrl(reloadTimer.fileTarget)
    }
  }

  Image {
    id: sourceImage
    visible: false
    asynchronous: false
    cache: false
    onStatusChanged: {
      if (status === Image.Ready) {
        win.imgW = sourceImage.implicitWidth
        win.imgH = sourceImage.implicitHeight
        win.imageReady = win.imgW > 0 && win.imgH > 0
        canvas.requestPaint()
      } else if (status === Image.Error) {
        win.imageReady = false
        win.status = "cannot read image"
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: 14
    color: Config.color("background", "#0e1114")
    border.width: 1
    border.color: Config.color("islandHairlineStrong", "#4df04a32")
  }

  Item {
    id: keyCatcher
    anchors.fill: parent
    anchors.margins: 18
    focus: true

    Keys.onEscapePressed: function(event) {
      event.accepted = true
      win.closeWindow()
    }

    Keys.onPressed: function(event) {
      if (event.modifiers & Qt.ControlModifier) {
        if (event.key === Qt.Key_Z) { event.accepted = true; win.undo() }
        else if (event.key === Qt.Key_S) { event.accepted = true; win.exportTo("save") }
        else if (event.key === Qt.Key_C) { event.accepted = true; win.exportTo("copy") }
      }
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 10

      // Header
      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          text: "Capture"
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
          font.bold: true
        }

        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          elide: Text.ElideMiddle
          text: win.status !== "" ? win.status : (win.path !== "" ? win.path : "no capture selected")
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        HubButton {
          label: win.watermark ? "Watermark ✓" : "Watermark"
          selected: win.watermark
          enabled: win.imageReady
          onClicked: win.watermark = !win.watermark
        }

        HubButton {
          label: "Copy"
          enabled: win.imageReady
          onClicked: win.exportTo("copy")
        }

        HubButton {
          label: "Pin"
          enabled: win.imageReady
          onClicked: win.exportTo("pin")
        }

        HubButton {
          label: "Save"
          selected: true
          enabled: win.imageReady
          onClicked: win.exportTo("save")
        }

        HubButton {
          label: "✕"
          onClicked: win.closeWindow()
        }
      }

      // Toolbar
      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
          model: [
            { id: "pen", label: "Pen" },
            { id: "arrow", label: "Arrow" },
            { id: "box", label: "Box" },
            { id: "redact", label: "Redact" },
            { id: "highlight", label: "Highlight" },
            { id: "crop", label: "Crop" }
          ]

          HubButton {
            required property var modelData
            label: modelData.label
            selected: win.tool === modelData.id
            enabled: win.imageReady
            onClicked: win.tool = modelData.id
          }
        }

        Rectangle {
          Layout.fillWidth: true
          height: 1
          color: "transparent"
        }

        HubButton {
          label: "Backdrop: " + win.backdropName
          enabled: win.imageReady
          onClicked: win.cycleBackdrop()
        }

        HubButton {
          label: "Undo"
          enabled: win.annotations.length > 0
          onClicked: win.undo()
        }

        HubButton {
          label: win.crop ? "Full" : "Clear"
          enabled: win.imageReady
          onClicked: win.crop ? win.resetCrop() : win.clearAll()
        }

        HubButton {
          label: "Copy path"
          enabled: win.path !== "" && !win.exporting
          onClicked: win.copyPath()
        }

        HubButton {
          label: "Folder"
          enabled: win.path !== "" && !win.exporting
          onClicked: win.openFolder()
        }
      }

      // Canvas area
      Item {
        id: previewArea
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true

        Rectangle {
          anchors.fill: parent
          radius: 12
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")
        }

        Text {
          anchors.centerIn: parent
          visible: !win.imageReady
          text: win.path !== "" ? "loading capture…" : "no capture"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }

        Item {
          id: stage
          anchors.centerIn: parent
          width: win.imageReady ? Math.round(win.contentW * win.viewScale) : 0
          height: win.imageReady ? Math.round(win.contentH * win.viewScale) : 0

          Canvas {
            id: canvas
            x: 0
            y: 0
            width: win.exporting ? Math.max(1, win.contentW) : Math.max(1, stage.width)
            height: win.exporting ? Math.max(1, win.contentH) : Math.max(1, stage.height)
            opacity: win.exporting ? 0 : 1
            clip: true

            onPaint: {
              var ctx = getContext("2d")
              if (!ctx) return
              var exportMode = win.exporting
              var s = exportMode ? 1.0 : win.viewScale
              var pad = win.contentPad
              var b = win.cropRect
              ctx.clearRect(0, 0, width, height)
              ctx.save()
              ctx.scale(s, s)
              if (win.backdrop > 0) {
                ctx.fillStyle = win.backdropColor
                ctx.fillRect(0, 0, win.contentW, win.contentH)
              }
              if (win.imageReady) {
                ctx.save()
                ctx.translate(pad - b.x, pad - b.y)
                try { ctx.drawImage(sourceImage, 0, 0, win.imgW, win.imgH) } catch (e) {}
                for (var i = 0; i < win.annotations.length; i++) win.drawAnnotation(ctx, win.annotations[i])
                if (win.draft) win.drawAnnotation(ctx, win.draft)
                ctx.restore()
              }
              if (win.imageReady && win.watermark && win.watermarkText !== "") {
                var fontPx = Math.max(14, Math.round(win.contentH * 0.024))
                ctx.font = "bold " + fontPx + "px monospace"
                ctx.fillStyle = "rgba(0, 0, 0, 0.55)"
                var est = Math.round(fontPx * 0.62 * win.watermarkText.length)
                var wx = win.contentW - win.contentPad - est - 18
                var wy = win.contentH - win.contentPad - fontPx - 18
                ctx.fillRect(wx, wy, est + 16, fontPx + 14)
                ctx.fillStyle = "#e6dfd1"
                ctx.fillText(win.watermarkText, wx + 8, wy + fontPx + 4)
              }
              if (win.cropDraft) {
                ctx.save()
                ctx.translate(pad - b.x, pad - b.y)
                ctx.fillStyle = "rgba(240, 74, 50, 0.12)"
                ctx.fillRect(win.cropDraft.x, win.cropDraft.y, win.cropDraft.w, win.cropDraft.h)
                ctx.strokeStyle = Config.color("accent", "#f04a32")
                ctx.lineWidth = Math.max(2, 2 / Math.max(0.2, s))
                ctx.strokeRect(win.cropDraft.x, win.cropDraft.y, win.cropDraft.w, win.cropDraft.h)
                ctx.restore()
              }
              ctx.restore()
            }

            onPainted: {
              if (win.exporting) {
                var saved = canvas.save(win.exportPath)
                win.finishExport(saved)
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            enabled: win.imageReady && !win.exporting
            hoverEnabled: true
            cursorShape: win.tool === "crop" ? Qt.CrossCursor : Qt.PointingHandCursor
            onPressed: function(mouse) {
              if (mouse.button !== Qt.LeftButton) return
              win.beginStroke(mouse.x, mouse.y)
            }
            onPositionChanged: function(mouse) {
              if (!pressed) return
              win.extendStroke(mouse.x, mouse.y)
            }
            onReleased: function(mouse) {
              if (mouse.button !== Qt.LeftButton) return
              win.endStroke(mouse.x, mouse.y)
            }
          }
        }
      }

      // Recent captures
      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: win.recentFiles.length > 0 ? 70 : 0
        visible: win.recentFiles.length > 0
        clip: true

        ListView {
          anchors.fill: parent
          orientation: ListView.Horizontal
          spacing: 8
          model: win.recentFiles
          clip: true

          delegate: Rectangle {
            id: thumb
            required property var modelData
            width: 108
            height: 62
            radius: 8
            color: Config.color("surface", "#171d21")
            border.width: 1
            border.color: win.path === modelData.path
              ? Config.color("accent", "#f04a32")
              : Config.color("border", "#2a3035")

            Image {
              anchors.fill: parent
              anchors.margins: 3
              source: win.toUrl(thumb.modelData.path)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              cache: false
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: win.loadPath(thumb.modelData.path)
            }
          }
        }
      }
    }
  }
}
