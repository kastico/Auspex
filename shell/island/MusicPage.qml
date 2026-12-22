import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import ".."

// Auspex-style now playing page: large rounded artwork, title with a
// playing equalizer, artist, a seekable timeline and the transport controls.
Item {
  id: page

  property var player: null
  property real position: 0

  readonly property var active: page.player ? page.player : null
  readonly property bool hasPlayer: page.active !== null
  readonly property bool playing: page.hasPlayer && page.active.isPlaying
  readonly property real length: page.hasPlayer && page.active.length > 0 ? page.active.length : 1
  readonly property real progress: Math.max(0, Math.min(1, page.position / page.length))
  readonly property bool canSeek: page.hasPlayer && page.active.canSeek && page.active.positionSupported
  readonly property color tint: Config.color("accent", "#f04a32")
  property real pulse: 0
  property bool lyricsEnabled: Features.isInstalled("notchLyrics")
  property string trackKey: (page.player && page.player.trackTitle ? page.player.trackTitle : "") + "|" + (page.player && page.player.trackArtist ? page.player.trackArtist : "")
  property var lyricLines: []
  property string lyricPlain: ""
  property string lyricStatus: ""
  property real lyricOffset: 0
  readonly property string lyricLine: {
    if (!page.lyricsEnabled) return ""
    var lines = page.lyricLines
    if (lines.length === 0) {
      if (page.lyricPlain !== "") {
        var plain = page.lyricPlain.split("\n").filter(function(line) { return line.trim() !== "" })
        if (plain.length === 0) return ""
        var idxp = Math.min(plain.length - 1, Math.floor(page.position / 4))
        return plain[idxp].trim()
      }
      return page.lyricStatus
    }
    var idx = -1
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].t <= page.position + 0.25 + page.lyricOffset) idx = i
      else break
    }
    return idx >= 0 ? String(lines[idx].text) : page.lyricStatus
  }

  function fetchLyrics(force) {
    page.lyricLines = []
    page.lyricPlain = ""
    page.lyricStatus = ""
    var title = page.player && page.player.trackTitle ? String(page.player.trackTitle) : ""
    var artist = page.player && page.player.trackArtist ? String(page.player.trackArtist) : ""
    if (!page.lyricsEnabled || title === "") return
    if (force === true) {
      Quickshell.execDetached([Config.platformDir + "/lyrics", "clear"])
    }
    lyricsProc.command = [Config.platformDir + "/lyrics", title, artist]
    if (!lyricsProc.running) lyricsProc.running = true
  }

  onTrackKeyChanged: page.fetchLyrics()
  onLyricsEnabledChanged: page.fetchLyrics()
  Component.onCompleted: page.fetchLyrics()

  Process {
    id: lyricsProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.lyricLines = Array.isArray(data.synced) ? data.synced : []
          page.lyricPlain = String(data.plain || "")
          page.lyricStatus = data.offline ? "lyrics offline"
            : (page.lyricLines.length === 0 && page.lyricPlain === "" ? "no lyrics found" : "")
        } catch (e) {
          page.lyricLines = []
          page.lyricPlain = ""
          page.lyricStatus = "no lyrics found"
        }
      }
    }
  }

  SequentialAnimation on pulse {
    running: page.playing
    loops: Animation.Infinite
    NumberAnimation { from: 0; to: 1; duration: 1400; easing.type: Easing.InOutSine }
    NumberAnimation { from: 1; to: 0; duration: 1400; easing.type: Easing.InOutSine }
  }

  onPlayerChanged: page.position = page.player ? page.player.position : 0

  Timer {
    interval: 1000
    repeat: true
    running: page.visible && page.player !== null
    onTriggered: page.position = page.player ? page.player.position : 0
  }

  function fmtTime(seconds) {
    var s = Math.max(0, Math.floor(seconds || 0))
    var m = Math.floor(s / 60)
    var r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  function seekTo(ratio) {
    if (!page.canSeek) return
    var target = Math.max(0, Math.min(page.length, ratio * page.length))
    page.active.seek(target - page.active.position)
    page.position = target
  }

  // ----- Empty ---------------------------------------------------------------
  RowLayout {
    visible: !page.hasPlayer
    anchors.fill: parent
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 48
      Layout.preferredHeight: 48
      radius: 15
      color: Config.color("islandTile", "#0dffffff")

      Text {
        anchors.centerIn: parent
        text: "♪"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 20
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        text: "nothing playing"
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        text: "start a track in any player — artwork and equalizer bars sit in the compact island"
        color: Config.color("muted", "#9a9a9a")
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // ----- Now playing ---------------------------------------------------------
  RowLayout {
    visible: page.hasPlayer
    anchors.fill: parent
    spacing: 14

    Item {
      Layout.preferredWidth: 88
      Layout.preferredHeight: 88
      Layout.alignment: Qt.AlignTop

      scale: page.playing ? 1.0 + page.pulse * 0.022 : 0.94
      Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

      // Breathing glow behind the artwork while the track plays.
      Rectangle {
        anchors.centerIn: parent
        width: 112 + page.pulse * 8
        height: width
        radius: width / 2
        color: Qt.rgba(page.tint.r, page.tint.g, page.tint.b, page.playing ? 0.04 + page.pulse * 0.04 : 0.025)
      }

      Rectangle {
        anchors.centerIn: parent
        width: 98 + page.pulse * 3
        height: width
        radius: 28
        color: Qt.rgba(page.tint.r, page.tint.g, page.tint.b, page.playing ? 0.10 + page.pulse * 0.06 : 0.06)
      }

      Rectangle {
        anchors.fill: parent
        radius: 20
        color: Config.color("islandTile", "#0dffffff")
        border.width: 1
        border.color: Config.color("islandHairlineStrong", "#33ffffff")
        clip: true

        Text {
          anchors.centerIn: parent
          visible: !art.status || art.status !== Image.Ready
          text: "♪"
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 26
        }

        Image {
          id: art
          anchors.fill: parent
          source: page.player && page.player.trackArtUrl ? page.player.trackArtUrl : ""
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          sourceSize.width: 176
          sourceSize.height: 176
        }
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumWidth: 0
      spacing: 2

      RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Text {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          text: page.player && page.player.trackTitle ? page.player.trackTitle : "Unknown Title"
          color: Config.color("foreground", "#ffffff")
          elide: Text.ElideRight
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 14
          font.bold: true
        }

        EqBars {
          Layout.alignment: Qt.AlignVCenter
          visible: page.playing
          moving: page.playing
          level: AudioLevel.level
                levels: AudioLevel.levels
          tint: Config.color("foreground", "#ffffff")
        }
      }

      Text {
        Layout.fillWidth: true
        text: page.player && page.player.trackArtist ? page.player.trackArtist : "Unknown Artist"
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      Text {
        Layout.fillWidth: true
        visible: text.length > 0
        text: page.player && page.player.trackAlbum ? page.player.trackAlbum : ""
        color: Config.color("muted", "#9a9a9a")
        opacity: 0.7
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 18
        visible: page.lyricsEnabled

        Text {
          anchors.left: parent.left
          anchors.right: lyricButtons.left
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          elide: Text.ElideRight
          text: page.lyricLine
          color: page.lyricStatus !== "" && page.lyricLine === page.lyricStatus
            ? Config.color("muted", "#9a9a9a")
            : Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }

        Row {
          id: lyricButtons
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4

          HubButton {
            implicitHeight: 18
            label: "−"
            onClicked: page.lyricOffset -= 0.5
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: (page.lyricOffset >= 0 ? "+" : "") + page.lyricOffset.toFixed(1)
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
          }

          HubButton {
            implicitHeight: 18
            label: "+"
            onClicked: page.lyricOffset += 0.5
          }

          HubButton {
            implicitHeight: 18
            label: "reload"
            onClicked: page.fetchLyrics(true)
          }
        }
      }

      Item { Layout.fillHeight: true }

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 25

        Rectangle {
          id: track
          anchors.left: parent.left
          anchors.right: parent.right
          y: 6
          height: 4
          radius: 2
          color: Config.color("islandSurfaceHover", "#1affffff")

          Rectangle {
            id: progressFill
            width: Math.max(4, Math.min(track.width, track.width * page.progress))
            height: parent.height
            radius: 2
            color: page.tint
            Behavior on width { NumberAnimation { duration: 1000; easing.type: Easing.Linear } }
          }

          Rectangle {
            width: 8
            height: 8
            radius: 4
            x: Math.max(0, Math.min(track.width - width, progressFill.width - width / 2))
            y: (track.height - height) / 2
            color: page.tint
            opacity: page.playing ? 0.85 + page.pulse * 0.15 : 0.65
          }
        }

        Text {
          anchors.left: parent.left
          anchors.bottom: parent.bottom
          text: page.fmtTime(page.position)
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Text {
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          text: page.player && page.player.lengthSupported ? "−" + page.fmtTime(Math.max(0, page.player.length - page.position)) : ""
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        MouseArea {
          id: seekMouse
          anchors.fill: parent
          enabled: page.canSeek
          hoverEnabled: true
          cursorShape: page.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: page.seekTo(Math.max(0, Math.min(1, mouseX / width)))
        }
      }

      Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 32

        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.verticalCenter: parent.verticalCenter
          spacing: 12

          Rectangle {
            width: 28
            height: 28
            radius: 8
            visible: prevMouse.containsMouse
            color: Config.color("islandSurfaceHover", "#1affffff")
            opacity: page.player && page.player.canGoPrevious ? 1 : 0.3
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
              anchors.centerIn: parent
              text: "󰒮"
              color: Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 14
            }

            MouseArea {
              id: prevMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (page.player && page.player.canGoPrevious) page.player.previous()
            }
          }

          Rectangle {
            id: playBtn
            width: 34
            height: 34
            radius: 17
            color: Config.color("foreground", "#ffffff")
            opacity: page.player && page.player.canTogglePlaying ? 1 : 0.35

            Rectangle {
              anchors.centerIn: parent
              width: 34 + 8 + page.pulse * 6
              height: width
              radius: width / 2
              color: "transparent"
              border.width: 1
              border.color: page.tint
              opacity: page.playing ? 0.4 * (1 - page.pulse * 0.55) : 0
              visible: opacity > 0.01
            }

            Text {
              anchors.centerIn: parent
              text: page.playing ? "󰏤" : "󰐊"
              color: Config.color("islandBackground", "#101010")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 16
              font.bold: true
            }

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (page.player && page.player.canTogglePlaying) page.player.togglePlaying()
            }
          }

          Rectangle {
            width: 28
            height: 28
            radius: 8
            visible: nextMouse.containsMouse
            color: Config.color("islandSurfaceHover", "#1affffff")
            opacity: page.player && page.player.canGoNext ? 1 : 0.3
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
              anchors.centerIn: parent
              text: "󰒭"
              color: Config.color("foreground", "#ffffff")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 14
            }

            MouseArea {
              id: nextMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: if (page.player && page.player.canGoNext) page.player.next()
            }
          }
        }
      }
    }
  }
}
