pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// One 0..1 loudness value from the default sink monitor while a track plays,
// for the live equalizer. Started only while the Feature is installed and a
// player is playing.
QtObject {
  id: root

  property real level: -1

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
        var value = parseFloat(data)
        if (!isNaN(value)) root.level = Math.max(0, Math.min(1, value))
      }
    }
    onRunningChanged: if (!running) root.level = -1
  }
}
