pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Shared timer state: one countdown, one stopwatch and focused work sessions,
// so the compact pill and the Timer page always show the same time.
QtObject {
  id: root

  property string mode: "timer"        // timer | stopwatch | focus
  property bool running: false
  property int timerTotal: 300
  property real timerLeft: 300
  property real stopwatchElapsed: 0
  property bool focusBreak: false
  property int focusMinutes: 25
  property int breakMinutes: 5
  property string lastDone: ""
  property var extraTimers: []
  property int nextExtraId: 1
  readonly property bool anyRunning: root.running || root.extraTimers.some(function(item) { return item.running })

  function notifyEvent(title, body) {
    Quickshell.execDetached(["notify-send", "-a", "Auspex", title, body])
  }

  function alarm() {
    Quickshell.execDetached([
      "sh", "-c",
      "canberra-gtk-play -i alarm-clock-elapsed >/dev/null 2>&1 || paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1"
    ])
  }

  function addExtraTimer(minutes) {
    var m = Math.max(1, Math.min(180, Math.round(minutes)))
    var list = root.extraTimers.slice()
    list.push({
      id: "t" + root.nextExtraId,
      label: m + " min timer",
      total: m * 60,
      left: m * 60,
      running: true,
      finished: false
    })
    root.nextExtraId += 1
    root.extraTimers = list
    root.save()
  }

  function toggleExtra(id) {
    var list = root.extraTimers.slice()
    for (var i = 0; i < list.length; i++) {
      if (list[i].id !== id) continue
      if (list[i].finished) {
        list[i].left = list[i].total
        list[i].finished = false
      }
      list[i].running = !list[i].running
    }
    root.extraTimers = list
    root.save()
  }

  function resetExtra(id) {
    var list = root.extraTimers.slice()
    for (var i = 0; i < list.length; i++) {
      if (list[i].id !== id) continue
      list[i].left = list[i].total
      list[i].running = false
      list[i].finished = false
    }
    root.extraTimers = list
    root.save()
  }

  function removeExtra(id) {
    root.extraTimers = root.extraTimers.filter(function(item) { return item.id !== id })
    root.save()
  }

  readonly property string display: root.mode === "stopwatch"
    ? root.fmt(root.stopwatchElapsed, false)
    : root.fmt(root.timerLeft, true)

  function fmt(seconds, roundUp) {
    var total = Math.max(0, roundUp ? Math.ceil(seconds) : Math.floor(seconds))
    var minutes = Math.floor(total / 60)
    var rest = total % 60
    return (minutes < 10 ? "0" : "") + minutes + ":" + (rest < 10 ? "0" : "") + rest
  }

  function pickMode(next) {
    if (root.mode === next) return
    root.mode = next
    root.running = false
    root.lastDone = ""
    if (next === "timer") root.timerLeft = root.timerTotal
    else if (next === "focus") {
      root.focusBreak = false
      root.timerLeft = root.focusMinutes * 60
    }
    root.save()
  }

  function toggle() { root.running = !root.running; root.save() }
  function start() { root.running = true; root.save() }
  function pause() { root.running = false; root.save() }

  function save() {
    root.timerFile.setText(JSON.stringify({
      mode: root.mode, timerTotal: root.timerTotal, timerLeft: root.timerLeft,
      stopwatchElapsed: root.stopwatchElapsed, focusBreak: root.focusBreak,
      focusMinutes: root.focusMinutes, breakMinutes: root.breakMinutes,
      running: root.running, extraTimers: root.extraTimers, nextExtraId: root.nextExtraId,
      at: Date.now()
    }))
  }

  function load() {
    try {
      var data = JSON.parse(root.timerFile.text())
      if (!data || typeof data !== "object") return
      root.mode = ["timer", "stopwatch", "focus"].indexOf(String(data.mode)) >= 0 ? String(data.mode) : "timer"
      root.timerTotal = Math.max(60, Number(data.timerTotal) || 300)
      root.timerLeft = Math.max(0, Number(data.timerLeft) || root.timerTotal)
      root.stopwatchElapsed = Math.max(0, Number(data.stopwatchElapsed) || 0)
      root.focusBreak = !!data.focusBreak
      root.focusMinutes = Math.max(1, Number(data.focusMinutes) || 25)
      root.breakMinutes = Math.max(1, Number(data.breakMinutes) || 5)
      root.running = false
      if (data.running && root.mode !== "stopwatch") {
        var elapsed = Math.max(0, (Date.now() - Number(data.at || Date.now())) / 1000)
        root.timerLeft = Math.max(0, root.timerLeft - elapsed)
      }
      if (data.running) root.running = true
      var extras = []
      if (Array.isArray(data.extraTimers)) {
        var elapsed = Math.max(0, (Date.now() - Number(data.at || Date.now())) / 1000)
        for (var i = 0; i < data.extraTimers.length; i++) {
          var item = data.extraTimers[i]
          if (!item || typeof item !== "object") continue
          var total = Math.max(60, Number(item.total) || 300)
          var left = Math.max(0, Number(item.left) || total)
          var wasRunning = !!item.running && !item.finished
          if (wasRunning) left = Math.max(0, left - elapsed)
          extras.push({
            id: String(item.id || ("t" + (i + 1))),
            label: String(item.label || "timer"),
            total: total,
            left: left,
            running: wasRunning && left > 0,
            finished: !!item.finished || (wasRunning && left <= 0)
          })
        }
      }
      root.extraTimers = extras
      root.nextExtraId = Math.max(1, Number(data.nextExtraId) || (extras.length + 1))
    } catch (e) {}
  }

  property FileView timerFile: FileView {
    path: Config.userDir + "/timer.json"
    blockLoading: true
    printErrors: false
    onLoaded: root.load()
  }

  function reset() {
    root.running = false
    root.lastDone = ""
    if (root.mode === "stopwatch") root.stopwatchElapsed = 0
    else if (root.mode === "focus") {
      root.focusBreak = false
      root.timerLeft = root.focusMinutes * 60
    } else {
      root.timerLeft = root.timerTotal
    }
    root.save()
  }

  function setTimerMinutes(minutes) {
    var m = Math.max(1, Math.min(180, Math.round(minutes)))
    root.timerTotal = m * 60
    root.timerLeft = root.timerTotal
    root.running = false
    root.lastDone = ""
    root.save()
  }

  function setFocusMinutes(minutes) {
    root.focusMinutes = Math.max(1, Math.min(120, Math.round(minutes)))
    if (root.mode === "focus" && !root.focusBreak && !root.running) {
      root.timerLeft = root.focusMinutes * 60
    }
    root.save()
  }

  function setBreakMinutes(minutes) {
    root.breakMinutes = Math.max(1, Math.min(60, Math.round(minutes)))
    if (root.mode === "focus" && root.focusBreak && !root.running) {
      root.timerLeft = root.breakMinutes * 60
    }
    root.save()
  }

  function finish() {
    if (root.mode === "focus") {
      if (!root.focusBreak) {
        root.focusBreak = true
        root.timerLeft = root.breakMinutes * 60
        root.running = false
        root.lastDone = "focus finished · break " + root.breakMinutes + " min"
      } else {
        root.focusBreak = false
        root.timerLeft = root.focusMinutes * 60
        root.running = false
        root.lastDone = "break over · time to focus"
      }
    } else {
      root.timerLeft = 0
      root.running = false
      root.lastDone = "timer finished"
    }
    root.save()
    root.notifyEvent("Timer", root.lastDone)
    root.alarm()
  }

  function tick() {
    if (root.mode === "stopwatch") {
      if (root.running) root.stopwatchElapsed += 0.2
    } else if (root.running) {
      root.timerLeft = Math.max(0, root.timerLeft - 0.2)
      if (root.timerLeft <= 0) root.finish()
    }
    if (root.extraTimers.length > 0) {
      var list = root.extraTimers.slice()
      var changed = false
      var finished = []
      for (var i = 0; i < list.length; i++) {
        if (!list[i].running) continue
        changed = true
        list[i] = {
          id: list[i].id, label: list[i].label, total: list[i].total,
          left: Math.max(0, list[i].left - 0.2),
          running: list[i].left > 0.2,
          finished: list[i].left <= 0.2
        }
        if (list[i].finished) finished.push(list[i].label)
      }
      if (changed) root.extraTimers = list
      for (var j = 0; j < finished.length; j++) {
        root.notifyEvent("Timer", finished[j] + " finished")
        root.alarm()
        Companion.react("curious", finished[j] + " finished")
      }
      if (finished.length > 0) root.save()
    }
  }

  property Timer ticker: Timer {
    interval: 200
    repeat: true
    running: root.anyRunning
    onTriggered: root.tick()
  }
}
