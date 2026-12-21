import QtQuick
import ".."

BarButton {
  id: root

  readonly property var providers: Services.aiProviders
  readonly property var first: root.providers.length > 0 ? root.providers[0] : null
  readonly property bool hasPercent: root.first && root.first.percent !== null && root.first.percent !== undefined

  glyph: "󰚩" + (root.hasPercent
    ? " " + Math.round(root.first.percent) + "%" + (root.providers.length > 1 ? " +" + (root.providers.length - 1) : "")
    : "")
  active: root.ui && root.ui.popup === "ai"
  textColor: root.first ? Config.color("foreground", "#ffffff") : Config.color("muted", "#9a9a9a")
  onClicked: root.togglePopup("ai")
}
