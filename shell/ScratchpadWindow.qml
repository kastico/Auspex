import QtQuick
import Quickshell
import Quickshell.Io

// Scratchpad: a floating autosaved note kept in ~/.config/auspex/scratchpad.md.
FloatingWindow {
  id: window

  property var ui
  property string savedText: ""
  property string status: ""
  property bool loaded: false

  visible: window.ui ? window.ui.scratchpadOpen : false
  title: "Auspex Scratchpad"
  implicitWidth: 560
  implicitHeight: 420
  minimumSize: Qt.size(360, 260)
  color: Config.color("background", "#0e1114")

  onVisibleChanged: {
    if (window.visible) {
      window.loaded = false
      editor.text = ""
      noteFile.reload()
      editor.forceActiveFocus()
    } else if (window.ui) {
      window.save()
      window.ui.scratchpadOpen = false
    }
  }

  function load() {
    var text = noteFile.text()
    editor.text = text
    window.savedText = text
    window.loaded = true
  }

  function save() {
    if (!window.loaded) return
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

  property FileView noteFile: FileView {
    path: Config.userDir + "/scratchpad.md"
    blockLoading: true
    printErrors: false
    onLoaded: if (window.visible) window.load()
    onLoadFailed: if (window.visible) {
      editor.text = ""
      window.savedText = ""
      window.loaded = true
    }
  }

  Item {
    anchors.fill: parent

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
        spacing: 8

        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: window.status !== ""
          text: window.status
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        HubButton {
          label: "clear"
          onClicked: {
            editor.text = ""
            window.save()
          }
        }
      }
    }

    Rectangle {
      x: 12
      y: 44
      width: parent.width - 24
      height: parent.height - 76
      radius: 12
      color: Config.color("surface", "#171d21")
      border.width: 1
      border.color: Config.color("border", "#2a3035")

      Flickable {
        id: editorFlick
        anchors.fill: parent
        anchors.margins: 10
        clip: true
        contentWidth: width
        contentHeight: editor.paintedHeight

        TextEdit {
          id: editor
          width: editorFlick.width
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
    }

    Text {
      x: 16
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 8
      text: "autosaved to ~/.config/auspex/scratchpad.md"
      color: Config.color("muted", "#8b918f")
      opacity: 0.7
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 8
    }
  }
}
