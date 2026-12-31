pragma Singleton
import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris

// Multi-band loudness (5 bands, 0..1) from the default sink monitor while a
// track plays, for the live equalizer. Started only while the Feature is
// installed and a player is playing.
QtObject {
  id: root

  property real level: -1
  property var levels: []
  // Per-band running peak, so quiet tracks still fill the visuals.
  property var peaks: []
  // 32 signed waveform samples (-1..1) for the oscilloscope style.
  property var wave: []
  property real wavePeak: 0.04

  readonly property bool wanted: {
    var tick = Features.revision
    if (!Features.isInstalled("notchLiveEqualizer")) return false
    var list = Mpris.players && Mpris.players.values ? Mpris.players.values : []
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].isPlaying) return true
    }
    return false
  }


  // Normalise all bands against one shared, slowly decaying peak. Per-band
  // peaks flatten the spectrum (every band hits the top); a shared peak keeps
  // the real balance between bass and treble visible.
  function normalise(values) {
    var previous = Number(root.peaks[0]) || 0
    var top = 0
    for (var i = 0; i < values.length; i++) top = Math.max(top, values[i])
    var peak = Math.max(top, previous * 0.97, 0.15)
    root.peaks = [peak]
    var out = []
    for (var j = 0; j < values.length; j++) {
      out.push(Math.min(1, values[j] / peak))
    }
    return out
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
        var line = String(data || "").trim()
        if (line.indexOf("w ") === 0) {
          var samples = []
          var raw = line.substring(2).split(/\s+/)
          for (var w = 0; w < raw.length; w++) {
            var sample = parseFloat(raw[w])
            if (!isNaN(sample)) samples.push(Math.max(-1, Math.min(1, sample)))
          }
          // Shared decaying peak, like the bands: quiet tracks still fill the trace.
          var top = 0
          for (var k = 0; k < samples.length; k++) top = Math.max(top, Math.abs(samples[k]))
          root.wavePeak = Math.max(top, root.wavePeak * 0.98, 0.04)
          var scaled = []
          for (var m = 0; m < samples.length; m++) scaled.push(samples[m] / root.wavePeak)
          root.wave = scaled
          return
        }
        var parts = line.split(/\s+/)
        if (parts.length > 0 && parts[0] !== "") {
          var values = []
          for (var i = 0; i < parts.length; i++) {
            var value = parseFloat(parts[i])
            if (isNaN(value)) continue
            value = Math.max(0, Math.min(1, value))
            values.push(value)
          }
          // Raw per-band values: the visuals do the attack and release per frame.
          if (values.length === 1) {
            root.level = values[0]
          } else if (values.length > 1) {
            var normalised = root.normalise(values)
            var total = 0
            for (var t = 0; t < normalised.length; t++) total += normalised[t]
            root.levels = normalised
            root.level = total / normalised.length
          }
        }
      }
    }
    onRunningChanged: if (!running) {
      root.level = -1
      root.levels = []
      root.peaks = []
      root.wave = []
    }
  }
}
