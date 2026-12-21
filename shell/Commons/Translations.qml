import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

QtObject {
  id: root
  property string directory: ""
  property var catalog: ({})
  property string language: I18n.language
  readonly property bool rightToLeft: I18n.rightToLeft

  function t(key, fallback) {
    var value = catalog && catalog[key] !== undefined ? catalog[key] : undefined
    if (value !== undefined && value !== null) return String(value)
    return fallback !== undefined ? String(fallback) : I18n.t(key)
  }
  function tn(key, count, fallback) { return t(key, fallback) }
  function number(value, decimals) { return I18n.formatNumber(value, decimals) }

  property FileView file: FileView {
    id: file
    path: {
      var dir = String(root.directory || "")
      if (!dir) return ""
      dir = dir.replace(/^file:\/\//, "")
      try { dir = decodeURIComponent(dir) } catch (e) {}
      return dir + "/" + (root.language || "en") + ".json"
    }
    blockLoading: true
    printErrors: false
    onLoaded: {
      try {
        var data = JSON.parse(text())
        root.catalog = data && typeof data === "object" ? data : ({})
      } catch (e) {
        root.catalog = ({})
      }
    }
    onLoadFailed: root.catalog = ({})
  }
}
