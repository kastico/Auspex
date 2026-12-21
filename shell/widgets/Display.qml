import QtQuick
import ".."

BarButton {
  id: root

  glyph: "󰍹"
  active: root.ui && root.ui.popup === "display"
  onClicked: root.togglePopup("display")
}
