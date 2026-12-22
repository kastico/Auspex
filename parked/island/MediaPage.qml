import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import ".."

// Media tools: compress video/image, GIF, trim, watermark and batch convert,
// locally with ffmpeg. Pick a file or type/paste its path.
Item {
  id: page

  property string input: ""
  property string trimStart: "0:00"
  property string trimEnd: "0:10"
  property string gifFps: "12"
  property string gifWidth: "480"
  property string watermarkText: ""
  property string status: ""
  property bool running: false

  readonly property int contentHeight: Math.min(342, Math.max(120, cards.implicitHeight))

  implicitHeight: page.contentHeight

  function pathOf(url) {
    var s = String(url)
    if (s.indexOf("file://") === 0) s = s.slice(7)
    return decodeURIComponent(s)
  }

  function run(mode) {
    var path = page.input.trim()
    if (path === "" || page.running) return
    var args = [mode, path]
    if (mode === "gif") {
      args.push(page.gifFps.trim() || "12")
      args.push(page.gifWidth.trim() || "480")
    } else if (mode === "trim") {
      if (page.trimStart.trim() === "" || page.trimEnd.trim() === "") {
        page.status = "enter start and end times"
        return
      }
      args.push(page.trimStart.trim())
      args.push(page.trimEnd.trim())
    } else if (mode === "watermark") {
      if (page.watermarkText.trim() === "") {
        page.status = "enter watermark text"
        return
      }
      args.push(page.watermarkText.trim())
    }
    page.startRun(args)
  }

  function runBatch(files) {
    if (page.running || files.length === 0) return
    page.startRun(["batch"].concat(files))
  }

  function startRun(args) {
    page.running = true
    page.status = "running ffmpeg…"
    mediaProc.batch = args[0] === "batch"
    mediaProc.command = [Config.platformDir + "/media"].concat(args)
    mediaProc.running = true
  }

  property Process mediaProc: Process {
    property bool batch: false
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.running = false
        try {
          var data = JSON.parse(text)
          if (data.results) {
            var done = 0
            for (var i = 0; i < data.results.length; i++) if (data.results[i].ok) done += 1
            page.status = done + "/" + data.results.length + " converted"
          } else if (data.text !== undefined) {
            page.status = data.ok ? "copied: " + String(data.text).replace(/\n/g, " ").slice(0, 40) : (data.error || "no text")
          } else {
            page.status = data.ok ? "saved → " + data.output : (data.error || "ffmpeg failed")
          }
        } catch (e) {
          page.status = "ffmpeg failed"
        }
      }
    }
  }

  FileDialog {
    id: filePicker
    title: "Pick a media file"
    fileMode: FileDialog.OpenFile
    nameFilters: ["Media files (*.mp4 *.mkv *.webm *.mov *.gif *.png *.jpg *.jpeg *.webp *.bmp)", "All files (*)"]
    onAccepted: {
      if (selectedFile) page.input = page.pathOf(selectedFile)
    }
  }

  FileDialog {
    id: batchPicker
    title: "Pick images to compress"
    fileMode: FileDialog.OpenFiles
    nameFilters: ["Images (*.png *.jpg *.jpeg *.webp *.bmp)", "All files (*)"]
    onAccepted: {
      var files = []
      for (var i = 0; i < selectedFiles.length; i++) files.push(page.pathOf(selectedFiles[i]))
      page.runBatch(files)
    }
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
      spacing: 8

      Item {
        width: parent.width
        height: 20

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "MEDIA TOOLS"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        HubButton {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          implicitHeight: 22
          label: "Batch Images"
          enabled: !page.running
          onClicked: batchPicker.open()
        }
      }

      Rectangle {
        width: parent.width
        height: 30
        radius: 9
        color: Config.color("surface", "#171d21")
        border.width: 1
        border.color: Config.color("border", "#2a3035")

        TextInput {
          id: pathInput
          anchors.left: parent.left
          anchors.leftMargin: 8
          anchors.right: browseBtn.left
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          text: page.input
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          selectedTextColor: Config.color("ink", "#0e1114")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          clip: true
          onTextEdited: page.input = pathInput.text
          onAccepted: page.run("video")

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: pathInput.text === ""
            text: "path to a video or image"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }

        HubButton {
          id: browseBtn
          anchors.right: parent.right
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          implicitHeight: 22
          label: "Browse"
          onClicked: filePicker.open()
        }
      }

      Row {
        spacing: 6

        HubButton {
          label: "Compress Video"
          enabled: !page.running
          onClicked: page.run("video")
        }

        HubButton {
          label: "Compress Image"
          enabled: !page.running
          onClicked: page.run("image")
        }

        HubButton {
          label: "Make GIF"
          enabled: !page.running
          onClicked: page.run("gif")
        }

        HubButton {
          label: "Extract Text"
          enabled: !page.running
          onClicked: page.run("extract")
        }
      }

      Row {
        spacing: 6

        Rectangle {
          width: 54
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 5
            verticalAlignment: TextInput.AlignVCenter
            text: page.trimStart
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.trimStart = text
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "→"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Rectangle {
          width: 54
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 5
            verticalAlignment: TextInput.AlignVCenter
            text: page.trimEnd
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.trimEnd = text
          }
        }

        HubButton {
          label: "Trim"
          enabled: !page.running
          onClicked: page.run("trim")
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "gif"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
        }

        Rectangle {
          width: 34
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            anchors.fill: parent
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            text: page.gifFps
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.gifFps = text
          }
        }

        Rectangle {
          width: 46
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            anchors.fill: parent
            horizontalAlignment: TextInput.AlignHCenter
            verticalAlignment: TextInput.AlignVCenter
            text: page.gifWidth
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.gifWidth = text
          }
        }
      }

      Row {
        spacing: 6

        Rectangle {
          width: 170
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: watermarkInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            verticalAlignment: TextInput.AlignVCenter
            text: page.watermarkText
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.watermarkText = text
            onAccepted: page.run("watermark")
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: watermarkInput.text === ""
            text: "watermark text"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        HubButton {
          label: "Watermark"
          enabled: !page.running
          onClicked: page.run("watermark")
        }
      }

      Text {
        visible: page.status !== ""
        width: parent.width
        elide: Text.ElideMiddle
        text: page.status
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }
  }
}
