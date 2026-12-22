import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Screen capture tools: screenshots + editor, colour picker, OCR/QR, camera
// preview and screen recorder.
Item {
  id: page

  signal run(string id)
  signal pickColor()
  signal camera()

  readonly property bool showScreenshot: { var tick = Features.revision; return Features.isInstalled("screenshot") }
  readonly property bool showColor: { var tick = Features.revision; return Features.isInstalled("colorPicker") }
  readonly property bool showOcr: { var tick = Features.revision; return Features.isInstalled("screenOCR") }
  readonly property bool showCamera: { var tick = Features.revision; return Features.isInstalled("cameraPreview") }
  readonly property bool showRecorder: { var tick = Features.revision; return Features.isInstalled("screenRecorder") }

  property string status: ""
  property string ocrMode: "text"
  property bool recording: false
  property bool recorderAudio: false
  property string recorderFile: ""
  property string lastFile: ""
  property string pendingUrl: ""
  property string colorFormat: "hex"
  property var cameras: []
  property string cameraSelected: ""

  readonly property var formats: ["hex", "rgb", "hsl"]
  readonly property var actions: [
    { id: "capture.screen", title: "Screen", hint: "whole monitor", glyph: "󰹑" },
    { id: "capture.region", title: "Region", hint: "select an area", glyph: "󰒅" },
    { id: "capture.window", title: "Window", hint: "click a window", glyph: "󰖯" },
    { id: "capture.active", title: "Active window", hint: "the focused window", glyph: "󰖲" },
    { id: "capture.clipboard", title: "To clipboard", hint: "region, clipboard only", glyph: "󰅌" }
  ]
  readonly property int rowHeight: 38
  readonly property int contentHeight: Math.min(342, Math.max(60, cards.implicitHeight))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!recentProc.running) recentProc.running = true
    if (!colorGetProc.running) colorGetProc.running = true
    if (!cameraListProc.running) cameraListProc.running = true
    if (!recStatusProc.running) recStatusProc.running = true
    if (!recCfgProc.running) recCfgProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  function cycleColorFormat() {
    var next = page.formats[(page.formats.indexOf(page.colorFormat) + 1) % page.formats.length]
    page.colorFormat = next
    colorSetProc.command = [Config.platformDir + "/color-pick", "config", "set", "format", next]
    if (!colorSetProc.running) colorSetProc.running = true
  }

  function cameraName() {
    for (var i = 0; i < page.cameras.length; i++) {
      if (page.cameras[i].path === page.cameraSelected) return String(page.cameras[i].name || page.cameras[i].path)
    }
    return page.cameras.length > 0 ? String(page.cameras[0].name || "camera") : "camera"
  }

  function cycleCamera() {
    if (page.cameras.length < 2) return
    var current = 0
    for (var i = 0; i < page.cameras.length; i++) {
      if (page.cameras[i].path === page.cameraSelected) current = i
    }
    var next = page.cameras[(current + 1) % page.cameras.length]
    page.cameraSelected = String(next.path)
    cameraSetProc.command = [Config.platformDir + "/camera", "config", "set", "device", page.cameraSelected]
    if (!cameraSetProc.running) cameraSetProc.running = true
  }

  function runRecording(mode) {
    if (recProc.running) return
    page.status = page.recording ? "finishing recording…" : "choosing a region…"
    recProc.mode = mode
    recProc.command = [Config.platformDir + "/recorder", "toggle", mode]
    recProc.running = true
  }

  function toggleAudio() {
    var next = !page.recorderAudio
    page.recorderAudio = next
    recCfgSetProc.command = [Config.platformDir + "/recorder", "config", "set", "audio", next ? "on" : "off"]
    if (!recCfgSetProc.running) recCfgSetProc.running = true
  }

  function runOcr(mode) {
    if (ocrProc.running) return
    page.ocrMode = mode
    page.pendingUrl = ""
    page.status = "picking a region…"
    ocrProc.command = [Config.platformDir + "/ocr", mode]
    ocrProc.running = true
  }

  function openPendingLink() {
    if (page.pendingUrl === "") return
    Quickshell.execDetached(["xdg-open", page.pendingUrl])
    page.status = "opened link"
    page.pendingUrl = ""
  }

  component ActionRow: Rectangle {
    id: actionRow

    property string glyph: ""
    property string title: ""
    property string hint: ""
    property bool accent: false
    property string badge: ""
    property bool badgeSelected: false
    signal triggered()
    signal badgeTriggered()

    readonly property bool hovered: rowHover.hovered

    width: parent ? parent.width : 0
    height: page.rowHeight
    radius: 12
    color: actionRow.hovered
      ? Config.color("islandSurfaceHover", "#1affffff")
      : Config.color("islandSurface", "#12ffffff")
    border.width: 1
    border.color: actionRow.accent
      ? Config.color("islandHairlineStrong", "#4df04a32")
      : (actionRow.hovered
        ? Config.color("islandHairlineStrong", "#40ffffff")
        : Config.color("islandHairline", "#1fffffff"))
    Behavior on color { ColorAnimation { duration: 120 } }

    HoverHandler { id: rowHover }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onClicked: actionRow.triggered()
    }

    RowLayout {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: 12
      anchors.rightMargin: 12
      anchors.verticalCenter: parent.verticalCenter
      spacing: 10

      Text {
        text: actionRow.glyph
        color: actionRow.accent || actionRow.hovered
          ? Config.color("accent", "#f04a32")
          : Config.color("foreground", "#ffffff")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 15
      }

      Text {
        text: actionRow.title
        color: Config.color("foreground", "#ffffff")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: actionRow.hint
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      HubButton {
        visible: actionRow.badge !== ""
        label: actionRow.badge
        selected: actionRow.badgeSelected
        implicitHeight: 24
        onClicked: actionRow.badgeTriggered()
      }

      Text {
        text: "›"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 13
      }
    }
  }

  property Process recProc: Process {
    id: recProc
    property string mode: "region"
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.ok) {
            page.recording = !!data.recording
            page.recorderFile = String(data.file || "")
            page.status = data.recording ? "recording → " + data.file : "saved → " + data.file
          } else {
            page.recording = false
            page.status = data.error || "could not record"
          }
        } catch (e) {
          page.status = "could not record"
        }
      }
    }
  }

  property Process recStatusProc: Process {
    command: [Config.platformDir + "/recorder", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.recording = !!data.recording
          page.recorderFile = String(data.file || "")
        } catch (e) {}
      }
    }
  }

  property Process recCfgProc: Process {
    command: [Config.platformDir + "/recorder", "config", "get"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.recorderAudio = !!data.audio
        } catch (e) {}
      }
    }
  }

  property Process recCfgSetProc: Process {
    command: []
    stdout: StdioCollector { onStreamFinished: {} }
  }

  property Process ocrProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.pendingUrl = ""
        try {
          var data = JSON.parse(text)
          if (data.cancelled) page.status = "cancelled"
          else if (data.ok) {
            var short = String(data.text || "").replace(/\n/g, " ").slice(0, 40)
            page.status = (page.ocrMode === "qr" ? "copied QR: " : "copied: ") + short
            if (page.ocrMode === "qr" && data.url) page.pendingUrl = String(data.url)
          } else {
            page.status = data.error || "nothing found"
          }
        } catch (e) {
          page.status = "nothing found"
        }
      }
    }
  }

  property Process recentProc: Process {
    command: [Config.platformDir + "/screenshot", "recent", "1"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.lastFile = Array.isArray(data.files) && data.files.length > 0 ? String(data.files[0].path) : ""
        } catch (e) {
          page.lastFile = ""
        }
      }
    }
  }

  property Process colorGetProc: Process {
    command: [Config.platformDir + "/color-pick", "config", "get"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.format) page.colorFormat = String(data.format)
        } catch (e) {}
      }
    }
  }

  property Process colorSetProc: Process {
    command: []
    stdout: StdioCollector { onStreamFinished: {} }
  }

  property Process cameraListProc: Process {
    command: [Config.platformDir + "/camera", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.cameras = Array.isArray(data.devices) ? data.devices : []
          page.cameraSelected = String(data.selected || "")
        } catch (e) {}
      }
    }
  }

  property Process cameraSetProc: Process {
    command: []
    stdout: StdioCollector { onStreamFinished: {} }
  }

  Flickable {
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: cards.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: cards
      width: parent.width
      spacing: 6

      Repeater {
        model: page.showScreenshot ? page.actions : []

        ActionRow {
          required property var modelData
          glyph: modelData.glyph
          title: modelData.title
          hint: modelData.hint
          onTriggered: page.run(modelData.id)
        }
      }

      ActionRow {
        visible: page.showScreenshot && page.lastFile !== ""
        glyph: "󰒅"
        title: "Edit last capture"
        hint: page.lastFile.split("/").pop()
        onTriggered: Config.ipc("auspex", "editor", page.lastFile)
      }

      ActionRow {
        visible: page.showColor
        glyph: "◐"
        title: "Colour picker"
        hint: "pick a pixel → " + page.colorFormat
        badge: page.colorFormat
        onTriggered: {
          page.status = ""
          page.pickColor()
        }
        onBadgeTriggered: page.cycleColorFormat()
      }

      Repeater {
        model: page.showOcr ? [
          { id: "text", title: "Text from screen", hint: "region → clipboard", glyph: "▤" },
          { id: "qr", title: "QR code from screen", hint: "scan a code → clipboard", glyph: "▥" }
        ] : []

        ActionRow {
          required property var modelData
          glyph: modelData.glyph
          title: modelData.title
          hint: modelData.hint
          onTriggered: page.runOcr(modelData.id)
        }
      }

      Rectangle {
        visible: page.pendingUrl !== ""
        width: parent.width
        height: visible ? 38 : 0
        radius: 12
        color: Config.color("islandSurface", "#12ffffff")
        border.width: 1
        border.color: Config.color("islandHairlineStrong", "#4df04a32")

        RowLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: 12
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 8

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            elide: Text.ElideMiddle
            text: "link: " + page.pendingUrl
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          HubButton {
            label: "open"
            selected: true
            implicitHeight: 24
            onClicked: page.openPendingLink()
          }

          HubButton {
            label: "later"
            implicitHeight: 24
            onClicked: page.pendingUrl = ""
          }
        }
      }

      ActionRow {
        visible: page.showCamera
        glyph: "◘"
        title: "Camera preview"
        hint: "floating mirror · " + page.cameraName()
        badge: page.cameras.length > 1 ? "next cam" : ""
        onTriggered: {
          page.status = ""
          page.camera()
        }
        onBadgeTriggered: page.cycleCamera()
      }

      ActionRow {
        visible: page.showRecorder && page.recording
        glyph: "●"
        accent: true
        title: "Stop recording"
        hint: page.recorderFile !== "" ? page.recorderFile.split("/").pop() : "save and finish"
        onTriggered: page.runRecording("region")
      }

      ActionRow {
        visible: page.showRecorder && !page.recording
        glyph: "●"
        title: "Record region"
        hint: page.recorderAudio ? "pick a region · with audio" : "pick a region, save to ~/Videos"
        onTriggered: page.runRecording("region")
      }

      ActionRow {
        visible: page.showRecorder && !page.recording
        glyph: "▣"
        title: "Record full screen"
        hint: "whole monitor, save to ~/Videos"
        onTriggered: page.runRecording("screen")
      }

      ActionRow {
        visible: page.showRecorder && !page.recording
        glyph: "♪"
        title: "Record audio"
        hint: "include system sound in the recording"
        badge: page.recorderAudio ? "on" : "off"
        badgeSelected: page.recorderAudio
        onTriggered: page.toggleAudio()
        onBadgeTriggered: page.toggleAudio()
      }

      Text {
        visible: page.status !== ""
        width: parent.width
        elide: Text.ElideRight
        text: page.status
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }
  }
}
