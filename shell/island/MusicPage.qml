import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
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
  readonly property color tint: CoverPalette.primary
  readonly property color tint2: CoverPalette.secondary
  readonly property string artUrl: page.player && page.player.trackArtUrl ? String(page.player.trackArtUrl) : ""
  property real smoothEnergy: 0
  property real auraAngle: 0
  property real coverAngle: 0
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
  onArtUrlChanged: CoverPalette.use(page.artUrl)
  onLyricsEnabledChanged: page.fetchLyrics()
  Component.onCompleted: {
    page.fetchLyrics()
    CoverPalette.use(page.artUrl)
  }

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

  Timer {
    interval: 16
    repeat: true
    running: page.visible
    onTriggered: {
      var target = page.playing && AudioLevel.level >= 0
        ? Math.max(0, Math.min(1, AudioLevel.level)) : 0
      page.smoothEnergy += (target - page.smoothEnergy) * (target > page.smoothEnergy ? 0.24 : 0.08)
      if (page.playing) {
        page.auraAngle += 0.55 + page.smoothEnergy * 2.4
        page.coverAngle = (page.coverAngle + 0.10 + page.smoothEnergy * 0.45) % 360
      }
    }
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

  // Full-card background layer: covers the entire Island panel (header + page)
  // and is clipped to the panel's rounded corners.
  Item {
    id: vizClip
    anchors.fill: parent
    anchors.leftMargin: -16
    anchors.rightMargin: -16
    anchors.topMargin: -66
    anchors.bottomMargin: -14
    visible: page.hasPlayer

    readonly property int cornerRad: Config.value(Config.tokens.island || ({}), "cornerRadius", 24)
    readonly property int topRad: Config.value(Config.tokens.island || ({}), "attachTop", true) ? 0 : cornerRad

    MusicVisualizer {
      id: visualizer
      anchors.fill: parent
      visible: false
      live: page.visible
      primary: page.tint
      secondary: page.tint2
      levels: AudioLevel.levels
      level: AudioLevel.level
      active: page.playing
    }

    Rectangle {
      id: visMask
      anchors.fill: parent
      visible: false
      color: "#ffffff"
      antialiasing: true
      topLeftRadius: vizClip.topRad
      topRightRadius: vizClip.topRad
      bottomLeftRadius: vizClip.cornerRad
      bottomRightRadius: vizClip.cornerRad
      layer.enabled: true
      layer.smooth: true
      layer.samples: 4
    }

    OpacityMask {
      anchors.fill: parent
      source: visualizer
      maskSource: visMask
    }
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

      Glyph {
        anchors.centerIn: parent
        text: "♪"
        color: page.tint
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
      Layout.preferredWidth: 124
      Layout.preferredHeight: 124
      Layout.alignment: Qt.AlignTop

      scale: page.playing ? 1.0 + page.smoothEnergy * 0.018 : 0.96
      Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

      AlbumAura {
        anchors.centerIn: parent
        width: 124
        height: 124
        primary: page.tint
        secondary: page.tint2
        energy: page.smoothEnergy
        angle: page.auraAngle
        active: page.playing
      }

      Rectangle {
        anchors.centerIn: parent
        width: 100
        height: 100
        radius: 50
        antialiasing: true
        color: Config.color("islandTile", "#0dffffff")

        Glyph {
          anchors.centerIn: parent
          visible: artImage.status !== Image.Ready
          text: "♪"
          color: page.tint
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 30
        }
      }

      // Circular artwork: fixed circular mask, artwork rotates inside it so
      // the mask edge stays static and smooth.
      Item {
        id: art
        anchors.centerIn: parent
        width: 100
        height: 100
        visible: false

        Image {
          id: artImage
          anchors.centerIn: parent
          width: 100
          height: 100
          source: page.artUrl
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          smooth: true
          rotation: page.coverAngle
          sourceSize.width: 400
          sourceSize.height: 400
        }
      }

      Rectangle {
        id: artMask
        anchors.centerIn: parent
        visible: false
        width: 100
        height: 100
        radius: 50
        color: "#ffffff"
        antialiasing: true
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4
      }

      OpacityMask {
        anchors.centerIn: parent
        width: 100
        height: 100
        source: art
        maskSource: artMask
      }

      // Soft inner rim blends the cover edge into the aura.
      Rectangle {
        anchors.centerIn: parent
        width: 100
        height: 100
        radius: 50
        color: "transparent"
        border.width: 6
        border.color: Qt.rgba(page.tint.r, page.tint.g, page.tint.b, 0.14)
      }

      // Clean, antialiased rim hugging the cover edge.
      Rectangle {
        anchors.centerIn: parent
        width: 100
        height: 100
        radius: 50
        antialiasing: true
        color: "transparent"
        border.width: 3
        border.color: page.tint
        opacity: 1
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
            : page.tint2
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
            gradient: Gradient {
              orientation: Gradient.Horizontal
              GradientStop { position: 0; color: page.tint }
              GradientStop { position: 1; color: page.tint2 }
            }
            Behavior on width { NumberAnimation { duration: 1000; easing.type: Easing.Linear } }
          }

          Rectangle {
            width: 16
            height: 16
            radius: 8
            x: Math.max(0, Math.min(track.width - width, progressFill.width - width / 2))
            y: (track.height - height) / 2
            color: page.tint
            opacity: page.playing ? 0.16 + page.smoothEnergy * 0.22 : 0.08
          }

          Rectangle {
            width: 8
            height: 8
            radius: 4
            x: Math.max(0, Math.min(track.width - width, progressFill.width - width / 2))
            y: (track.height - height) / 2
            color: page.tint2
            opacity: page.playing ? 0.85 + page.smoothEnergy * 0.15 : 0.65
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
          spacing: 16

          Rectangle {
            width: 30
            height: 30
            radius: 15
            color: prevMouse.containsMouse
              ? Config.color("islandSurfaceHover", "#1fffffff")
              : Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: prevMouse.containsMouse
              ? page.tint
              : Qt.rgba(page.tint.r, page.tint.g, page.tint.b, 0.35)
            opacity: page.player && page.player.canGoPrevious ? 1 : 0.3
            Behavior on color { ColorAnimation { duration: 100 } }
            Behavior on border.color { ColorAnimation { duration: 100 } }

            Glyph {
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

            ColorRing {
              anchors.centerIn: parent
              width: 42
              height: 42
              primary: page.tint
              secondary: page.tint2
              angle: page.auraAngle * 1.4
              thickness: 2
              opacity: page.playing ? 0.58 + page.smoothEnergy * 0.34 : 0
              visible: opacity > 0.01
              Behavior on opacity { NumberAnimation { duration: 180 } }
            }

            Glyph {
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
            width: 30
            height: 30
            radius: 15
            color: nextMouse.containsMouse
              ? Config.color("islandSurfaceHover", "#1fffffff")
              : Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: nextMouse.containsMouse
              ? page.tint
              : Qt.rgba(page.tint.r, page.tint.g, page.tint.b, 0.35)
            opacity: page.player && page.player.canGoNext ? 1 : 0.3
            Behavior on color { ColorAnimation { duration: 100 } }
            Behavior on border.color { ColorAnimation { duration: 100 } }

            Glyph {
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
