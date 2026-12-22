import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import ".."

// The Shelf: parked files, links and text, kept between sessions.
Item {
  id: page

  property string input: ""
  readonly property var items: Shelf.items || []
  readonly property int contentHeight: {
    var block = page.items.length === 0 ? 96 : page.items.length * 44 + Math.max(0, page.items.length - 1) * 6
    return Math.min(342, Math.max(64, 70 + block))
  }

  implicitHeight: page.contentHeight

  function submit() {
    if (page.input.trim() === "") return
    Shelf.add(page.input)
    page.input = ""
  }

  function pathOf(url) {
    var s = String(url)
    if (s.indexOf("file://") === 0) s = s.slice(7)
    return decodeURIComponent(s)
  }

  function parkFiles(files) {
    for (var i = 0; i < files.length; i++) {
      var path = page.pathOf(files[i])
      if (path !== "") Shelf.add(path)
    }
  }

  function kindGlyph(kind) {
    if (kind === "file") return "▤"
    if (kind === "link") return "→"
    return "▪"
  }

  FileDialog {
    id: filePicker
    title: "Park files"
    fileMode: FileDialog.OpenFiles
    onAccepted: page.parkFiles(selectedFiles)
  }

  FolderDialog {
    id: folderPicker
    title: "Park a folder"
    onAccepted: {
      var path = page.pathOf(selectedFolder)
      if (path !== "") Shelf.add(path)
    }
  }

  onVisibleChanged: if (page.visible) Shelf.refresh()
  Component.onCompleted: Shelf.refresh()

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

      Item {
        width: parent.width
        height: 28

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "SHELF · " + page.items.length
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          HubButton {
            label: "Files"
            onClicked: filePicker.open()
          }

          HubButton {
            label: "Folder"
            onClicked: folderPicker.open()
          }

          HubButton {
            label: "Park Clipboard"
            onClicked: Shelf.parkClipboard()
          }

          HubButton {
            label: "Clear"
            enabled: page.items.length > 0
            onClicked: Shelf.clear()
          }
        }
      }

      Item {
        width: parent.width
        height: 30

        Rectangle {
          anchors.left: parent.left
          anchors.right: addButton.left
          anchors.rightMargin: 6
          height: parent.height
          radius: 9
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: parkInput
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: page.input
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            clip: true
            onTextEdited: page.input = parkInput.text
            onAccepted: page.submit()
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: parkInput.text === ""
            text: "park a path, link or text"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }

        HubButton {
          id: addButton
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          label: "Add"
          onClicked: page.submit()
        }
      }

      RowLayout {
        visible: page.items.length === 0
        width: parent.width
        height: 96
        spacing: 14

        Rectangle {
          Layout.preferredWidth: 44
          Layout.preferredHeight: 44
          radius: 14
          color: Config.color("islandTile", "#0dffffff")

          Text {
            anchors.centerIn: parent
            text: "▧"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 18
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "nothing parked yet"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "park a path, a link or the clipboard"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.items

        Rectangle {
          id: shelfRow
          required property var modelData
          width: cards.width
          height: 44
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Item {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8

            Rectangle {
              id: kindTile
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              width: 26
              height: 26
              radius: 8
              color: Config.color("islandTile", "#0dffffff")

              Text {
                anchors.centerIn: parent
                text: page.kindGlyph(shelfRow.modelData.kind)
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
              }
            }

            Column {
              anchors.left: kindTile.right
              anchors.leftMargin: 10
              anchors.right: shelfButtons.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: shelfRow.modelData.name || ""
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideMiddle
                text: shelfRow.modelData.kind || ""
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
              }
            }

            Row {
              id: shelfButtons
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              HubButton {
                label: "copy"
                onClicked: Shelf.copy(shelfRow.modelData.value)
              }

              HubButton {
                visible: shelfRow.modelData.kind === "file" || shelfRow.modelData.kind === "link"
                label: "open"
                onClicked: Shelf.open(shelfRow.modelData.value)
              }

              HubButton {
                label: "×"
                onClicked: Shelf.remove(shelfRow.modelData.id)
              }
            }
          }
        }
      }
    }
  }
}
