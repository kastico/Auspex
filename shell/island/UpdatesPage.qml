import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Pending package updates and a button to run the distro updater in a terminal.
Item {
  id: page

  property var updates: []
  property string manager: ""
  property bool checking: false
  property string status: ""

  readonly property int contentHeight: {
    var rows = page.updates.length === 0 ? 96 : page.updates.length * 42 + Math.max(0, page.updates.length - 1) * 6
    return Math.min(342, Math.max(64, 42 + rows))
  }

  implicitHeight: page.contentHeight

  function refresh() {
    if (proc.running) return
    page.checking = true
    proc.command = [Config.platformDir + "/updates", "list"]
    proc.running = true
  }

  function runUpdater() {
    Quickshell.execDetached(Config.terminal.concat([Config.platformDir + "/update-apply"]))
  }

  function updatePackage(item) {
    var name = String(item.name || "")
    var manager = String(item.source || page.manager || "unknown")
    if (name === "") return
    var args
    if (manager === "apt") args = ["sudo", "apt", "install", "--only-upgrade", name]
    else if (manager === "dnf") args = ["sudo", "dnf", "upgrade", "-y", name]
    else if (manager === "flatpak") args = ["flatpak", "update", "-y", name]
    else args = ["sudo", "pacman", "-S", name]
    Quickshell.execDetached(Config.terminal.concat(args))
    page.status = "opening update for " + name
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: proc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.checking = false
        try {
          var data = JSON.parse(text)
          page.updates = Array.isArray(data.updates) ? data.updates : []
          page.manager = String(data.manager || "")
        } catch (e) {}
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
        height: 34

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "UPDATES · " + page.updates.length
            + (page.manager !== "" && page.manager !== "unknown" ? " · " + page.manager : "")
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
            label: page.checking ? "Checking…" : "Check"
            enabled: !page.checking
            onClicked: page.refresh()
          }

          HubButton {
            label: "Run Updater"
            enabled: page.updates.length > 0
            onClicked: page.runUpdater()
          }
        }
      }

      RowLayout {
        visible: page.updates.length === 0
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
            text: "▲"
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
            text: page.checking ? "checking for updates…" : "up to date"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.checking ? "asking the package manager" : "nothing pending"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.updates

        Rectangle {
          id: updateRow
          required property var modelData
          width: cards.width
          height: 42
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          HubButton {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            implicitHeight: 22
            label: "Update"
            onClicked: page.updatePackage(updateRow.modelData)
          }

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 70
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: updateRow.modelData.name || ""
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
              font.bold: true
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: (updateRow.modelData.old || "") + " → " + (updateRow.modelData.new || "")
                + (updateRow.modelData.source ? "  · " + updateRow.modelData.source : "")
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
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
