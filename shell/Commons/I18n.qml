pragma Singleton
import QtQuick

QtObject {
  id: root
  property string language: "en"
  property bool rightToLeft: false
  property string formatLocale: "en_US"

  function humanize(key) {
    var parts = String(key || "").split(".")
    var leaf = parts.length ? parts[parts.length - 1] : String(key || "")
    leaf = leaf.replace(/[_-]+/g, " ").replace(/([a-z0-9])([A-Z])/g, "$1 $2").replace(/\s+/g, " ").trim()
    return leaf ? leaf.charAt(0).toUpperCase() + leaf.slice(1) : String(key || "")
  }

  function t(key) { return root.humanize(key) }
  function tn(key, count) { return root.t(key) }

  function formatNumber(value, decimals) {
    var n = Number(value)
    if (!isFinite(n)) return String(value === undefined ? "" : value)
    return n.toLocaleString(Qt.locale(root.formatLocale), "f", decimals === undefined ? 0 : Number(decimals))
  }
}
