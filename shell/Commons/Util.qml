pragma Singleton
import QtQuick
import Quickshell

// Small host helpers used by adapted extensions.
QtObject {
  function alpha(c, a) {
    if (c === undefined || c === null) return "transparent"
    var alphaValue = Math.max(0, Math.min(1, Number(a) || 0))
    if (typeof c === "string") {
      var s = String(c).trim()
      if (s === "transparent") return s
      if (s.charAt(0) === "#") {
        if (s.length === 9) s = "#" + s.slice(3)
        if (s.length === 7) {
          return Qt.rgba(
            parseInt(s.slice(1, 3), 16) / 255,
            parseInt(s.slice(3, 5), 16) / 255,
            parseInt(s.slice(5, 7), 16) / 255,
            alphaValue
          )
        }
      }
      return "transparent"
    }
    return Qt.rgba(c.r !== undefined ? c.r : 1, c.g !== undefined ? c.g : 1, c.b !== undefined ? c.b : 1, alphaValue)
  }

  function clamp(value, min, max) {
    return Math.max(min, Math.min(max, Number(value)))
  }

  function shellQuote(value) {
    return "'" + String(value).replace(/'/g, "'\\''") + "'"
  }

  function execArgv(argv) {
    var args = Array.isArray(argv) ? argv.map(String) : [String(argv)]
    if (args.length > 0) Quickshell.execDetached(args)
  }

  function notify(title, body) {
    var text = String(title === undefined ? "" : title)
    var args = ["notify-send", "Auspex"]
    if (body !== undefined && String(body) !== "") args.push(text + " — " + String(body))
    else args.push(text)
    Quickshell.execDetached(args)
  }

  function wheelSteps(remainder, angle) {
    var total = (Number(remainder) || 0) + (Number(angle) || 0)
    var steps = Math.trunc(total / 120)
    return { steps: steps, remainder: total - steps * 120 }
  }
}
