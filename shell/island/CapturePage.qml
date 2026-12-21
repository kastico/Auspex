import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Screen capture tools: screenshots (the Island closes first), colour picker
// and OCR/QR from a picked region.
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

  readonly property var actions: [
    { id: "capture.screen", title: "Screen", hint: "whole monitor", glyph: "󰹑" },
    { id: "capture.region", title: "Region", hint: "select an area", glyph: "󰒅" },
    { id: "capture.window", title: "Window", hint: "click a window", glyph: "󰖯" },
    { id: "capture.active", title: "Active window", hint: "the focused window", glyph: "󰖲" },
    { id: "capture.clipboard", title: "To clipboard", hint: "region, clipboard only", glyph: "󰅌" }
  ]
  readonly property int rowHeight: 38
  readonly property int rowGap: 6
  readonly property int rows: (page.showScreenshot ? page.actions.length : 0)
    + (page.showColor ? 1 : 0) + (page.showOcr ? 2 : 0)
    + (page.showCamera ? 1 : 0) + (page.showRecorder ? 1 : 0)
  readonly property int contentHeight: Math.max(38,
    page.rows * page.rowHeight + Math.max(0, page.rows - 1) * page.rowGap
    + (page.status !== "" ? page.rowGap + 14 : 0))

  implicitHeight: page.contentHeight

  function runOcr(mode) {
    if (ocrProc.running) return
    page.ocrMode = mode
    page.status = "picking a region…"
    ocrProc.command = [Config.platformDir + "/ocr", mode]
    ocrProc.running = true
  }

  function toggleRecording() {
    if (recProc.running) return
    page.status = "choosing a region…"
    recProc.command = [Config.platformDir + "/recorder", "toggle"]
    recProc.running = true
  }

  Process {
    id: recProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.ok) {
            page.recording = !!data.recording
            page.status = data.recording ? "recording → " + data.file : "saved → " + data.file
          } else {
            page.status = data.error || "could not record"
          }
        } catch (e) {
          page.status = "could not record"
        }
      }
    }
  }

  Process {
    id: ocrProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.cancelled) page.status = "cancelled"
          else if (data.ok) {
            var short = String(data.text || "").replace(/\n/g, " ").slice(0, 40)
            page.status = (page.ocrMode === "qr" ? "copied QR: " : "copied: ") + short
          } else {
            page.status = data.error || "nothing found"
          }
        } catch (e) {
          page.status = "nothing found"
        }
      }
    }
  }

  Column {
    width: parent.width
    spacing: page.rowGap

    // Screenshot rows
    Repeater {
      model: page.showScreenshot ? page.actions : []

      Rectangle {
        id: row
        required property var modelData
        readonly property bool hovered: rowMouse.containsMouse
        width: parent.width
        height: page.rowHeight
        radius: 12
        color: row.hovered
          ? Config.color("islandSurfaceHover", "#1affffff")
          : Config.color("islandSurface", "#12ffffff")
        border.width: 1
        border.color: row.hovered
          ? Config.color("islandHairlineStrong", "#40ffffff")
          : Config.color("islandHairline", "#1fffffff")
        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 10

          Text {
            text: row.modelData.glyph
            color: row.hovered
              ? Config.color("accent", "#f04a32")
              : Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 15
          }

          Text {
            text: row.modelData.title
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: row.modelData.hint
            color: Config.color("muted", "#9a9a9a")
            elide: Text.ElideRight
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          Text {
            text: "›"
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 13
          }
        }

        MouseArea {
          id: rowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: page.run(row.modelData.id)
        }
      }
    }

    // Colour picker
    Rectangle {
      visible: page.showColor
      id: colorRow
      readonly property bool hovered: colorMouse.containsMouse
      width: parent.width
      height: visible ? page.rowHeight : 0
      radius: 12
      color: colorRow.hovered
        ? Config.color("islandSurfaceHover", "#1affffff")
        : Config.color("islandSurface", "#12ffffff")
      border.width: 1
      border.color: colorRow.hovered
        ? Config.color("islandHairlineStrong", "#40ffffff")
        : Config.color("islandHairline", "#1fffffff")
      Behavior on color { ColorAnimation { duration: 120 } }

      RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
          text: "◐"
          color: colorRow.hovered ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 15
        }

        Text {
          text: "Colour picker"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: "pick a pixel, hex to clipboard"
          color: Config.color("muted", "#9a9a9a")
          elide: Text.ElideRight
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Text {
          text: "›"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
        }
      }

      MouseArea {
        id: colorMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          page.status = ""
          page.pickColor()
        }
      }
    }

    // OCR rows
    Repeater {
      model: page.showOcr ? [
        { id: "text", title: "Text from screen", hint: "region → clipboard", glyph: "▤" },
        { id: "qr", title: "QR code from screen", hint: "scan a code → clipboard", glyph: "▥" }
      ] : []

      Rectangle {
        id: ocrRow
        required property var modelData
        readonly property bool hovered: ocrMouse.containsMouse
        width: parent.width
        height: visible ? page.rowHeight : 0
        radius: 12
        color: ocrRow.hovered
          ? Config.color("islandSurfaceHover", "#1affffff")
          : Config.color("islandSurface", "#12ffffff")
        border.width: 1
        border.color: ocrRow.hovered
          ? Config.color("islandHairlineStrong", "#40ffffff")
          : Config.color("islandHairline", "#1fffffff")
        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          spacing: 10

          Text {
            text: ocrRow.modelData.glyph
            color: ocrRow.hovered
              ? Config.color("accent", "#f04a32")
              : Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 15
          }

          Text {
            text: ocrRow.modelData.title
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
          }

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: ocrRow.modelData.hint
            color: Config.color("muted", "#9a9a9a")
            elide: Text.ElideRight
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          Text {
            text: "›"
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 13
          }
        }

        MouseArea {
          id: ocrMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: page.runOcr(ocrRow.modelData.id)
        }
      }
    }

    // Camera preview
    Rectangle {
      visible: page.showCamera
      id: cameraRow
      readonly property bool hovered: cameraMouse.containsMouse
      width: parent.width
      height: visible ? page.rowHeight : 0
      radius: 12
      color: cameraRow.hovered
        ? Config.color("islandSurfaceHover", "#1affffff")
        : Config.color("islandSurface", "#12ffffff")
      border.width: 1
      border.color: cameraRow.hovered
        ? Config.color("islandHairlineStrong", "#40ffffff")
        : Config.color("islandHairline", "#1fffffff")
      Behavior on color { ColorAnimation { duration: 120 } }

      RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
          text: "◘"
          color: cameraRow.hovered ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 15
        }

        Text {
          text: "Camera preview"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: "floating mirror of your camera"
          color: Config.color("muted", "#9a9a9a")
          elide: Text.ElideRight
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Text {
          text: "›"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
        }
      }

      MouseArea {
        id: cameraMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          page.status = ""
          page.camera()
        }
      }
    }

    // Screen recorder
    Rectangle {
      visible: page.showRecorder
      id: recordRow
      readonly property bool hovered: recordMouse.containsMouse
      width: parent.width
      height: visible ? page.rowHeight : 0
      radius: 12
      color: recordRow.hovered
        ? Config.color("islandSurfaceHover", "#1affffff")
        : Config.color("islandSurface", "#12ffffff")
      border.width: 1
      border.color: page.recording
        ? Config.color("islandHairlineStrong", "#4df04a32")
        : (recordRow.hovered
          ? Config.color("islandHairlineStrong", "#40ffffff")
          : Config.color("islandHairline", "#1fffffff"))
      Behavior on color { ColorAnimation { duration: 120 } }

      RowLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
          text: "●"
          color: page.recording
            ? Config.color("accent", "#f04a32")
            : (recordRow.hovered ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff"))
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
        }

        Text {
          text: page.recording ? "Stop recording" : "Record screen"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: page.recording ? "save and finish" : "pick a region, save to ~/Videos"
          color: Config.color("muted", "#9a9a9a")
          elide: Text.ElideRight
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Text {
          text: "›"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 13
        }
      }

      MouseArea {
        id: recordMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: page.toggleRecording()
      }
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
