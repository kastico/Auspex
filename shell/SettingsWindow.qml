import QtQuick
import Quickshell

// The suite's floating settings window. For now it hosts the Feature hub;
// per-feature settings and the Access page join it as features land.
FloatingWindow {
  id: window

  property var ui

  visible: window.ui ? window.ui.settingsOpen : false
  title: "Auspex"
  implicitWidth: 860
  implicitHeight: 580
  minimumSize: Qt.size(640, 420)
  color: Config.color("background", "#0e1114")

  onVisibleChanged: if (!window.visible && window.ui) window.ui.settingsOpen = false

  FeatureHub {
    anchors.fill: parent
  }
}
