pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Multi-band loudness (5 bands, 0..1) from the default sink monitor while a
// track plays, for the live equalizer. Started only while the Feature is
// installed and a player is playing.
QtObject {
  id: root

  property real level: -1
  property var levels: []

  readonly property bool wanted: {
    var tick = Features.revision
    if (!Features.isInstalled("notchLiveEqualizer")) return false
    var list = Mpris.players && Mpris.players.values ? Mpris.players.values : []
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].isPlaying) return true
    }
    return false
  }

  function sync() {
    if (root.wanted) {
      if (!levelProc.running) levelProc.running = true
    } else {
      if (levelProc.running) levelProc.running = false
      root.level = -1
      root.levels = []
    }
  }

  onWantedChanged: root.sync()
  Component.onCompleted: root.sync()

  property Timer keepAlive: Timer {
    interval: 3000
    repeat: true
    running: root.wanted
    onTriggered: if (root.wanted && !levelProc.running) levelProc.running = true
  }

  property Process levelProc: Process {
    command: [Config.platformDir + "/audio-level"]
    stdout: SplitParser {
      onRead: function(data) {
        var parts = String(data || "").trim().split(/\s+/)
        if (parts.length > 0 && parts[0] !== "") {
          var values = []
          var sum = 0
          for (var i = 0; i < parts.length; i++) {
            var value = parseFloat(parts[i])
            if (isNaN(value)) continue
            value = Math.max(0, Math.min(1, value))
            values.push(value)
            sum += value
          }
          if (values.length === 1) {
            root.level = values[0]
          } else if (values.length > 1) {
            root.levels = values
            root.level = sum / values.length
          }
        }
      }
    }
    onRunningChanged: if (!running) {
      root.level = -1
      root.levels = []
    }
  }
}
