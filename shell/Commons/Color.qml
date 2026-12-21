pragma Singleton
import QtQuick

// Auspex palette exposed to legacy extension surfaces.
QtObject {
  property color foreground: "#e6dfd1"
  property color background: "#0e1114"
  property color accent: "#f04a32"
  property color urgent: "#e05a3a"

  readonly property QtObject popups: QtObject {
    property color background: "#14191d"
    property color text: "#e6dfd1"
    property color border: "#66f04a32"
  }
}
