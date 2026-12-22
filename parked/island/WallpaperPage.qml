import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Wallpapers from the wallpapers folder with a thumbnail per image.
Item {
  id: page

  property var images: []
  property string current: ""
  property string dir: ""
  property string status: ""
  property var monitors: []
  property string targetMonitor: ""

  readonly property int contentHeight: {
    var rows = page.images.length === 0 ? 96 : page.images.length * 54 + Math.max(0, page.images.length - 1) * 6
    return Math.min(342, Math.max(64, 26 + rows + 16))
  }

  implicitHeight: page.contentHeight

  function apply(data) {
    page.images = Array.isArray(data.images) ? data.images : []
    page.current = String(data.current || "")
    page.dir = String(data.dir || "")
    page.monitors = Array.isArray(data.monitors) ? data.monitors : []
  }

  function cycleTarget() {
    if (page.monitors.length < 2) return
    var names = [""]
    for (var i = 0; i < page.monitors.length; i++) names.push(String(page.monitors[i].name))
    var idx = names.indexOf(page.targetMonitor)
    page.targetMonitor = names[(idx + 1) % names.length]
  }

  function targetLabel() {
    return page.targetMonitor === "" ? "all displays" : page.targetMonitor
  }

  function openFolder() {
    Quickshell.execDetached([Config.platformDir + "/wallpaper", "open-dir"])
  }

  function refresh() {
    if (!listProc.running) listProc.running = true
  }

  function choose(path) {
    if (setProc.running) return
    page.status = "setting…"
    setProc.command = page.targetMonitor === ""
      ? [Config.platformDir + "/wallpaper", "set", String(path)]
      : [Config.platformDir + "/wallpaper", "set", String(path), page.targetMonitor]
    setProc.running = true
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: listProc
    command: [Config.platformDir + "/wallpaper", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          page.apply(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  Process {
    id: setProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.apply(data)
          page.status = data.ok ? "wallpaper set" : (data.error || "could not set wallpaper")
        } catch (e) {
          page.status = "could not set wallpaper"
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

      Item {
        width: parent.width
        height: 24

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "WALLPAPERS · " + page.images.length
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
            visible: page.monitors.length > 1
            implicitHeight: 22
            label: page.targetLabel()
            onClicked: page.cycleTarget()
          }

          HubButton {
            implicitHeight: 22
            label: "Folder"
            onClicked: page.openFolder()
          }

          HubButton {
            implicitHeight: 22
            label: "Refresh"
            onClicked: page.refresh()
          }
        }
      }

      RowLayout {
        visible: page.images.length === 0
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
            text: "▯"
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
            text: "no wallpapers found"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideMiddle
            text: page.dir !== "" ? "put images in " + page.dir : "put images in ~/Pictures/wallpapers"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.images

        Rectangle {
          id: wallRow
          required property var modelData
          readonly property bool active: String(wallRow.modelData.path) === page.current
          width: cards.width
          height: 54
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: wallRow.active
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          Rectangle {
            id: thumb
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 68
            height: 38
            radius: 6
            color: Config.color("islandTile", "#0dffffff")
            clip: true

            Image {
              anchors.fill: parent
              source: wallRow.modelData && wallRow.modelData.path ? "file://" + wallRow.modelData.path : ""
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              cache: true
              sourceSize.width: 136
              sourceSize.height: 76
            }
          }

          Text {
            anchors.left: thumb.right
            anchors.leftMargin: 10
            anchors.right: setButton.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideMiddle
            text: wallRow.modelData.name || ""
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          HubButton {
            id: setButton
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            label: wallRow.active ? "Current" : "Set"
            selected: wallRow.active
            onClicked: if (!wallRow.active) page.choose(wallRow.modelData.path)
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
