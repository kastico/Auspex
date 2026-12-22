import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Package search through pacman; install and remove open in a terminal.
Item {
  id: page

  property string query: ""
  property var results: []
  property string helper: ""
  property bool searching: false
  property string status: ""

  readonly property int contentHeight: {
    var rows = page.results.length === 0 ? 96 : page.results.length * 54 + Math.max(0, page.results.length - 1) * 6
    return Math.min(342, Math.max(64, 70 + rows + 16))
  }

  implicitHeight: page.contentHeight

  function search() {
    var q = page.query.trim()
    if (q === "") {
      page.results = []
      page.searching = false
      return
    }
    if (proc.running) return
    page.searching = true
    proc.command = [Config.platformDir + "/packages", "search", q]
    proc.running = true
  }

  function runPackage(name, action) {
    var helper = page.helper !== "" ? page.helper : "pacman"
    var args
    if (helper === "paru") {
      args = action === "install" ? ["paru", "-S", name] : ["paru", "-R", name]
    } else if (helper === "apt") {
      args = ["sudo", "apt", action === "install" ? "install" : "remove", name]
    } else if (helper === "dnf") {
      args = ["sudo", "dnf", action === "install" ? "install" : "remove", name]
    } else {
      args = action === "install"
        ? ["sudo", "pacman", "-S", "--needed", name]
        : ["sudo", "pacman", "-R", name]
    }
    Quickshell.execDetached(Config.terminal.concat(args))
    page.status = (action === "install" ? "opening installer for " : "opening remover for ") + name
  }

  onQueryChanged: debounce.restart()
  onVisibleChanged: if (page.visible && page.query.trim() !== "") page.search()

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
          page.helper = String(data.helper || "")
          page.results = Array.isArray(data.results) ? data.results : []
        } catch (e) {
          page.results = []
        }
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

      Text {
        width: parent.width
        text: "packages" + (page.helper !== "" ? " · " + page.helper : "")
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
        font.bold: true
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
            text: "search packages"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      RowLayout {
        visible: page.results.length === 0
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
            text: "◆"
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
            text: {
              if (page.searching) return "searching…"
              if (page.query.trim() === "") return "search packages"
              return "no packages found"
            }
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.query.trim() === ""
              ? "type a package name to search the repositories"
              : "install and remove open in a terminal"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.results

        Rectangle {
          id: pkgRow
          required property var modelData
          width: cards.width
          height: 54
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: pkgRow.modelData.installed
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: pkgButtons.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: (pkgRow.modelData.name || "") + " " + (pkgRow.modelData.version || "")
                + (pkgRow.modelData.repo ? " · " + pkgRow.modelData.repo : "")
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: pkgRow.modelData.description || ""
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }
          }

          Row {
            id: pkgButtons
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
              anchors.verticalCenter: parent.verticalCenter
              visible: pkgRow.modelData.installed
              text: "installed"
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
            }

            HubButton {
              label: pkgRow.modelData.installed ? "remove" : "install"
              onClicked: page.runPackage(pkgRow.modelData.name, pkgRow.modelData.installed ? "remove" : "install")
            }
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
