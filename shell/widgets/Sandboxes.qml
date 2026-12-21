import QtQuick
import ".."

// Sandbox chip: how many sandboxes are live right now. Click opens the lens.
BarButton {
  id: root

  readonly property var list: Services.sandboxes
  readonly property int live: {
    var count = 0
    for (var i = 0; i < root.list.length; i++)
      if (root.list[i] && root.list[i].running && root.list[i].running.length > 0) count++
    return count
  }

  Component.onCompleted: Services.refreshSandboxes()

  glyph: "󰒃" + (root.live > 0 ? " " + root.live : "")
  active: root.ui && root.ui.popup === "sandboxes"
  textColor: root.live > 0 ? Config.color("accent", "#f04a32") : Config.color("foreground", "#e6dfd1")
  onClicked: {
    Services.refreshSandboxes()
    root.togglePopup("sandboxes")
  }
}
