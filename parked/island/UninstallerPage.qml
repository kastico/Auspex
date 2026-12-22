import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Uninstaller: desktop applications with their owner; remove user entries
// (optionally with leftovers) or open the package remover in a terminal.
Item {
  id: page

  property string query: ""
  property var applications: []
  property bool searching: false
  property bool cleanLeftovers: false
  property string status: ""

  readonly property int contentHeight: Math.min(342, Math.max(64, 70
    + (page.applications.length === 0 ? 96
      : page.applications.length * 54 + Math.max(0, page.applications.length - 1) * 6) + 16))

  implicitHeight: page.contentHeight

  function search() {
    if (proc.running) return
    page.searching = true
    proc.command = [Config.platformDir + "/uninstaller", "list", page.query.trim()]
    proc.running = true
  }

  function remove(entry) {
    if (removing.running) return
    var command = [Config.platformDir + "/uninstaller", "remove", String(entry.path)]
    if (page.cleanLeftovers) command.push("--clean")
    removing.command = command
    removing.running = true
  }

  onQueryChanged: debounce.restart()
  onVisibleChanged: if (page.visible) page.search()

  property Timer debounce: Timer {
    interval: 350
    onTriggered: page.search()
  }

  Process {
    id: proc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.searching = false
        try {
          var data = JSON.parse(text)
          page.applications = Array.isArray(data.applications) ? data.applications : []
        } catch (e) {
          page.applications = []
        }
      }
    }
  }

  Process {
    id: removing
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data.ok && data.kind === "flatpak") {
            Quickshell.execDetached(Config.terminal.concat(["flatpak", "uninstall", String(data.package)]))
            page.status = "opening remover for " + data.package
          } else if (data.ok && data.kind === "package") {
            var helper = data.helper === "paru" ? "paru" : "sudo"
            var args = data.helper === "paru"
              ? ["paru", "-R", String(data.package)]
              : ["sudo", "pacman", "-R", String(data.package)]
            Quickshell.execDetached(Config.terminal.concat(args))
            page.status = "opening remover for " + data.package
          } else if (data.ok) {
            page.status = "removed " + (Array.isArray(data.removed) ? data.removed.length : 1) + " item(s)"
          } else {
            page.status = data.error || "could not remove"
          }
        } catch (e) {
          page.status = "could not remove"
        }
        page.search()
      }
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
      spacing: 6

      Item {
        width: parent.width
        height: 28

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "UNINSTALLER · " + page.applications.length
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
            label: "Clean Leftovers"
            selected: page.cleanLeftovers
            onClicked: page.cleanLeftovers = !page.cleanLeftovers
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 30
        radius: 9
        color: Config.color("surface", "#171d21")
        border.width: 1
        border.color: Config.color("border", "#2a3035")

        Text {
          id: searchGlyph
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: "󰍉"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        TextInput {
          id: searchInput
          anchors.left: searchGlyph.right
          anchors.leftMargin: 7
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          selectedTextColor: Config.color("ink", "#0e1114")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          clip: true
          onTextEdited: page.query = searchInput.text

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: searchInput.text === ""
            text: "Search applications"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      RowLayout {
        visible: page.applications.length === 0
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
            text: "□"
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
            text: page.searching ? "reading applications…" : "no applications found"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "desktop entries and packages show up here"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.applications

        Rectangle {
          id: appEntry
          required property var modelData
          width: cards.width
          height: 54
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: removeButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: appEntry.modelData.name || appEntry.modelData.id
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: appEntry.modelData.id + " · "
                + (appEntry.modelData.owner === "package" ? appEntry.modelData.package
                  : appEntry.modelData.owner === "user" ? "user entry"
                  : appEntry.modelData.owner === "flatpak" ? "flatpak"
                  : appEntry.modelData.owner === "appimage" ? "appimage" : "system entry")
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          HubButton {
            id: removeButton
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            label: "remove"
            enabled: appEntry.modelData.owner !== "system"
            onClicked: page.remove(appEntry.modelData)
          }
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
}
