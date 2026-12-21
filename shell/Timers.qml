pragma Singleton
import QtQuick
import Quickshell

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
  }

  function toggle() { root.running = !root.running }
  function start() { root.running = true }
  function pause() { root.running = false }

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
  }

  function setTimerMinutes(minutes) {
    var m = Math.max(1, Math.min(180, Math.round(minutes)))
    root.timerTotal = m * 60
    root.timerLeft = root.timerTotal
    root.running = false
    root.lastDone = ""
  }

  function setFocusMinutes(minutes) {
    root.focusMinutes = Math.max(1, Math.min(120, Math.round(minutes)))
    if (root.mode === "focus" && !root.focusBreak && !root.running) {
      root.timerLeft = root.focusMinutes * 60
    }
  }

  function setBreakMinutes(minutes) {
    root.breakMinutes = Math.max(1, Math.min(60, Math.round(minutes)))
    if (root.mode === "focus" && root.focusBreak && !root.running) {
      root.timerLeft = root.breakMinutes * 60
    }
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
    Quickshell.execDetached([
      "sh", "-c",
      "canberra-gtk-play -i alarm-clock-elapsed >/dev/null 2>&1 || paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga >/dev/null 2>&1"
    ])
  }

  function tick() {
    if (root.mode === "stopwatch") {
      root.stopwatchElapsed += 0.2
      return
    }
    root.timerLeft = Math.max(0, root.timerLeft - 0.2)
    if (root.timerLeft <= 0) root.finish()
  }

  property Timer ticker: Timer {
    interval: 200
    repeat: true
    running: root.running
    onTriggered: root.tick()
  }
}
