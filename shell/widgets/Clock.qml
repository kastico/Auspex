import QtQuick
import Quickshell
import ".."

Row {
  spacing: 4

  Text {
    text: "\uf017"
    color: Config.color("muted", "#9a9a9a")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: Config.value(Config.font, "size", 12)
  }

  Text {
    id: root

    SystemClock {
      id: clock
      precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Config.value(Config.tokens.clock, "format", "dddd HH:mm"))
    color: Config.color("foreground", "#ffffff")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: Config.value(Config.font, "size", 12)
    verticalAlignment: Text.AlignVCenter
  }
}
