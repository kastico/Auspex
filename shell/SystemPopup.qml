import QtQuick
import QtQuick.Layouts
import "."

PopupCard {
  id: root

  readonly property var stats: Services.stats

  function fmtMb(mb) {
    if (mb === null || mb === undefined) return "—"
    if (mb >= 1024) return (mb / 1024).toFixed(1) + " GB"
    return Math.round(mb) + " MB"
  }

  width: 300
  height: layout.implicitHeight + root.contentPadding * 2

  ColumnLayout {
    id: layout
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.contentPadding
    anchors.leftMargin: root.contentPadding
    anchors.rightMargin: root.contentPadding
    spacing: 12

    Text {
      text: "System"
      color: Config.color("foreground", "#e6dfd1")
      font.family: Config.value(Config.font, "display", "DejaVu Serif")
      font.pixelSize: Config.value(Config.font, "titleSize", 16)
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4
      RowLayout {
        Layout.fillWidth: true
        Text { text: "CPU"; color: Config.color("muted", "#9a9a9a"); font.family: Config.value(Config.font, "family", "monospace"); font.pixelSize: Config.value(Config.font, "size", 12) }
        Item { Layout.fillWidth: true }
        Text { text: Math.round(root.stats.cpu || 0) + "%"; color: Config.color("foreground", "#ffffff"); font.family: Config.value(Config.font, "family", "monospace"); font.pixelSize: Config.value(Config.font, "size", 12) }
      }
      Meter { Layout.fillWidth: true; value: (root.stats.cpu || 0) / 100 }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4
      RowLayout {
        Layout.fillWidth: true
        Text { text: "RAM"; color: Config.color("muted", "#9a9a9a"); font.family: Config.value(Config.font, "family", "monospace"); font.pixelSize: Config.value(Config.font, "size", 12) }
        Item { Layout.fillWidth: true }
        Text {
          text: root.fmtMb(root.stats.ram ? root.stats.ram.usedMb : null) + " / " + root.fmtMb(root.stats.ram ? root.stats.ram.totalMb : null) + "  " + (root.stats.ram ? root.stats.ram.percent : 0) + "%"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }
      Meter { Layout.fillWidth: true; value: root.stats.ram ? root.stats.ram.percent / 100 : 0; fillColor: Config.color("success", "#67b26f") }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4
      RowLayout {
        Layout.fillWidth: true
        Text { text: "GPU"; color: Config.color("muted", "#9a9a9a"); font.family: Config.value(Config.font, "family", "monospace"); font.pixelSize: Config.value(Config.font, "size", 12) }
        Item { Layout.fillWidth: true }
        Text {
          text: root.stats.gpu && root.stats.gpu.percent !== null
            ? Math.round(root.stats.gpu.percent) + "%  " + root.fmtMb(root.stats.gpu.usedMb) + " / " + root.fmtMb(root.stats.gpu.totalMb)
            : "unavailable"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }
      Meter {
        Layout.fillWidth: true
        value: root.stats.gpu && root.stats.gpu.percent !== null ? root.stats.gpu.percent / 100 : 0
        fillColor: Config.color("muted", "#9a9a9a")
      }
    }
  }
}
