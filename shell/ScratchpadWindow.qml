import QtQuick
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Scratchpad: autosaved markdown notes with tabs, a preview and export.
// Notes live under ~/.config/auspex/scratchpad/ through platform/scratchpad.
PanelWindow {
  id: window

  property var ui
  property string savedText: ""
  property string status: ""
  property bool loaded: false
  property bool preview: false
  property var notes: []
  property string currentId: ""
  property string currentPath: ""

  readonly property var targetScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
  readonly property int boxW: Math.min(720, (window.targetScreen ? window.targetScreen.width : 1920) - 90)
  readonly property int boxH: Math.min(540, (window.targetScreen ? window.targetScreen.height : 1080) - 110)
  screen: window.targetScreen
  anchors.top: true
  anchors.left: true
  margins.top: Math.max(24, Math.round(((window.targetScreen ? window.targetScreen.height : 1080) - window.boxH) * 0.2))
  margins.left: Math.max(20, Math.round(((window.targetScreen ? window.targetScreen.width : 1920) - window.boxW) / 2))
  implicitWidth: window.boxW
  implicitHeight: window.boxH
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  aboveWindows: true
  focusable: window.visible
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: window.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  visible: window.ui ? window.ui.scratchpadOpen : false

  onVisibleChanged: {
    if (window.visible) {
      window.loaded = false
      editor.text = ""
      window.refreshNotes()
      editor.forceActiveFocus()
    } else if (window.ui) {
      window.save()
      window.ui.scratchpadOpen = false
    }
  }

  function refreshNotes() {
    if (!listProc.running) listProc.running = true
  }

  function applyList(text, switchNote) {
    try {
      var data = JSON.parse(text)
      if (!data || !Array.isArray(data.notes)) return
      window.notes = data.notes
      var wanted = String(data.current || "")
      var next = null
      for (var i = 0; i < window.notes.length; i++) {
        if (window.notes[i].id === wanted) next = window.notes[i]
      }
      if (next === null && window.notes.length > 0) next = window.notes[0]
      if (next === null) return
      if (switchNote && (next.id !== window.currentId || window.currentPath === "")) {
        window.loaded = false
        window.currentId = String(next.id)
        window.currentPath = String(next.path)
      } else if (window.currentPath === "") {
        window.loaded = false
        window.currentId = String(next.id)
        window.currentPath = String(next.path)
      }
    } catch (e) {}
  }

  function selectNote(id) {
    if (id === window.currentId) return
    window.save()
    window.runAction(["select", String(id)], true)
  }

  function createNote() {
    window.save()
    window.runAction(["create", "Note"], true)
  }

  function deleteNote() {
    if (window.notes.length <= 1 || window.currentId === "") return
    window.runAction(["delete", String(window.currentId)], true)
  }

  function runAction(args, reloadNote) {
    if (notesProc.running) return
    notesProc.reloadNote = reloadNote
    notesProc.command = [Config.platformDir + "/scratchpad"].concat(args)
    notesProc.running = true
  }

  function load() {
    var text = noteFile.text()
    editor.text = text
    window.savedText = text
    window.loaded = true
  }

  function save() {
    if (!window.loaded || window.currentPath === "") return
    if (editor.text === window.savedText) return
    noteFile.setText(editor.text)
    window.savedText = editor.text
    window.status = "saved"
    statusTimer.restart()
  }

  property Timer autosave: Timer {
    interval: 800
    onTriggered: window.save()
  }

  property Timer statusTimer: Timer {
    interval: 1800
    onTriggered: window.status = ""
  }

  property Process listProc: Process {
    command: [Config.platformDir + "/scratchpad", "list"]
    stdout: StdioCollector {
      onStreamFinished: window.applyList(text, true)
    }
  }

  property Process notesProc: Process {
    property bool reloadNote: false
    command: []
    stdout: StdioCollector {
      onStreamFinished: window.applyList(text, notesProc.reloadNote)
    }
  }

  property Process exportProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          window.status = data.ok ? "exported → " + data.path : (data.error || "export failed")
        } catch (e) {
          window.status = "export failed"
        }
        statusTimer.restart()
      }
    }
  }

  FileDialog {
    id: exportPicker
    title: "Export note"
    fileMode: FileDialog.SaveFile
    defaultSuffix: "md"
    nameFilters: ["Markdown (*.md)", "All files (*)"]
    onAccepted: {
      var path = String(selectedFile)
      if (path.indexOf("file://") === 0) path = decodeURIComponent(path.slice(7))
      if (window.currentId === "") return
      exportProc.command = [Config.platformDir + "/scratchpad", "export", window.currentId, path]
      if (!exportProc.running) exportProc.running = true
    }
  }

  property FileView noteFile: FileView {
    path: window.currentPath
    blockLoading: true
    printErrors: false
    watchChanges: true
    onLoaded: if (window.visible && window.currentId !== "") window.load()
    onFileChanged: reload()
    onLoadFailed: if (window.visible && window.currentPath !== "") {
      editor.text = ""
      window.savedText = ""
      window.loaded = true
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: 16
    color: Config.color("background", "#1c1c1e")
    border.width: 1
    border.color: Config.color("border", "#3a3a3c")
    clip: true

    Item {
      anchors.fill: parent
      anchors.margins: 2

    Item {
      x: 16
      y: 12
      width: parent.width - 32
      height: 24

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "scratchpad"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: window.status !== ""
          text: window.status
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        HubButton {
          label: window.preview ? "edit" : "preview"
          selected: window.preview
          onClicked: {
            window.save()
            window.preview = !window.preview
          }
        }

        HubButton {
          label: "+ tab"
          onClicked: window.createNote()
        }

        HubButton {
          label: "export"
          enabled: window.currentId !== "" && !window.preview
          onClicked: exportPicker.open()
        }

        HubButton {
          label: "delete"
          enabled: window.notes.length > 1
          onClicked: window.deleteNote()
        }
      }
    }

    Flickable {
      x: 14
      y: 42
      width: parent.width - 28
      height: 26
      clip: true
      contentWidth: tabRow.implicitWidth
      contentHeight: height
      flickableDirection: Flickable.HorizontalFlick
      boundsBehavior: Flickable.StopAtBounds

      Row {
        id: tabRow
        spacing: 5

        Repeater {
          model: window.notes

          HubButton {
            required property var modelData
            implicitHeight: 24
            label: modelData.title
            selected: modelData.id === window.currentId
            onClicked: window.selectNote(modelData.id)
          }
        }
      }
    }

    Rectangle {
      x: 12
      y: 76
      width: parent.width - 24
      height: parent.height - 108
      radius: 12
      color: Config.color("surface", "#2c2c2e")
      border.width: 1
      border.color: Config.color("border", "#3a3a3c")

      Flickable {
        visible: !window.preview
        anchors.fill: parent
        anchors.margins: 10
        clip: true
        contentWidth: width
        contentHeight: editor.paintedHeight

        TextEdit {
          id: editor
          width: parent ? parent.width : 0
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          selectedTextColor: Config.color("ink", "#0e1114")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
          wrapMode: TextEdit.Wrap
          onTextChanged: if (window.loaded && editor.text !== window.savedText) window.autosave.restart()
          Keys.onEscapePressed: if (window.ui) window.ui.scratchpadOpen = false
        }
      }

      Flickable {
        visible: window.preview
        anchors.fill: parent
        anchors.margins: 10
        clip: true
        contentWidth: width
        contentHeight: markdownText.implicitHeight

        Text {
          id: markdownText
          width: parent.width
          text: editor.text
          textFormat: Text.MarkdownText
          wrapMode: Text.WordWrap
          color: Config.color("foreground", "#e6dfd1")
          linkColor: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }
      }
    }

    Text {
      x: 16
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 6
      width: parent.width - 32
      elide: Text.ElideMiddle
      text: window.currentPath !== "" ? window.currentPath : "autosaved in ~/.config/auspex/scratchpad"
      color: Config.color("muted", "#8b918f")
      opacity: 0.7
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
    }
    }
  }
}
