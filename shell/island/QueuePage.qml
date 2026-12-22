import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Upcoming tracks from the active player's MPRIS TrackList, when it has one.
Item {
  id: page

  property var player: null

  property var tracks: []
  property var current: null
  property bool available: false
  readonly property var shownTracks: {
    if (page.tracks.length > 0) return page.tracks
    if (page.current && page.current.title) {
      return [{ title: page.current.title, artist: page.current.artist || "", current: true, fallback: true }]
    }
    return []
  }

  readonly property string busName: page.player && page.player.dbusName ? String(page.player.dbusName) : ""
  readonly property int shown: Math.min(page.shownTracks.length, 5)
  readonly property int contentHeight: page.shownTracks.length === 0 ? 108 : 30 + page.shown * 42

  implicitHeight: page.contentHeight

  function refresh() {
    if (queueProc.running) return
    queueProc.command = [Config.platformDir + "/queue", page.busName]
    queueProc.running = true
  }

  onBusNameChanged: if (page.visible) page.refresh()
  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: queueProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.available = !!data.available
          page.tracks = Array.isArray(data.tracks) ? data.tracks : []
          page.current = data.current && typeof data.current === "object" ? data.current : null
        } catch (e) {
          page.available = false
          page.tracks = []
          page.current = null
        }
      }
    }
  }

  Timer {
    interval: 5000
    repeat: true
    running: page.visible
    onTriggered: page.refresh()
  }

  // Empty state
  RowLayout {
    visible: page.shownTracks.length === 0
    anchors.fill: parent
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Text {
        anchors.centerIn: parent
        text: "󰐑"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 17
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: page.available ? "queue is empty" : "no queue shared"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: page.available
          ? "this player has nothing queued"
          : "this player does not share its upcoming tracks"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // Queue
  Column {
    visible: page.shownTracks.length > 0
    width: parent.width
    spacing: 6

    Text {
      width: parent.width
      text: page.tracks.length > 0
        ? "up next · " + page.tracks.length + (page.tracks.length === 1 ? " track" : " tracks")
        : "now playing · queue not shared"
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
      font.bold: true
    }

    Flickable {
      width: parent.width
      height: page.shown * 42
      clip: true
      contentWidth: width
      contentHeight: queueColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: queueColumn
        width: parent.width
        spacing: 6

        Repeater {
          model: page.shownTracks

          Rectangle {
            id: trackRow
            required property var modelData
            required property int index
            width: queueColumn.width - 8
            height: 36
            radius: 10
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: trackRow.modelData.current
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : Config.color("islandHairline", "#26f04a32")

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: 18
              text: trackRow.modelData.current ? "▶" : String(trackRow.index + 1)
              color: trackRow.modelData.current
                ? Config.color("accent", "#f04a32")
                : Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            Column {
              anchors.left: parent.left
              anchors.leftMargin: 30
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: trackRow.modelData && trackRow.modelData.title ? String(trackRow.modelData.title) : ""
                color: trackRow.modelData && trackRow.modelData.current
                  ? Config.color("accent", "#f04a32")
                  : Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: trackRow.modelData && trackRow.modelData.artist ? String(trackRow.modelData.artist) : ""
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }
          }
        }
      }
    }
  }
}
