import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import ".."

Row {
  id: root
  spacing: Config.value(Config.bar, "workspaceSpacing", 2)

  readonly property string activeMode: Services.workspaceMode
  readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : -1

  readonly property var sorted: {
    var list = Hyprland.workspaces && Hyprland.workspaces.values ? Hyprland.workspaces.values.slice() : []
    list.sort(function(a, b) { return a.id - b.id })
    return list
  }

  function modeGlyph(mode) {
    if (mode === "scrolling") return "󰝥"
    if (mode === "floating") return "󰔶"
    return "󱓻"
  }

  function syncWorkspace() {
    Services.workspaceId = root.activeId
    Services.refreshWorkspaceMode()
  }

  function focusWorkspace(id) {
    var ws = String(id)
    if (Hyprland.usingLua)
      Hyprland.dispatch('hl.dsp.focus({ workspace = "' + ws + '" })')
    else
      Hyprland.dispatch("workspace " + ws)
  }

  Component.onCompleted: root.syncWorkspace()
  onActiveIdChanged: root.syncWorkspace()

  Repeater {
    model: root.sorted

    Item {
      id: chip
      required property var modelData
      readonly property bool active: root.activeId === modelData.id

      implicitWidth: content.implicitWidth + 14
      implicitHeight: Math.round(Config.value(Config.bar, "height", 31) * 0.82)

      Rectangle {
        anchors.fill: parent
        visible: hover.containsMouse
        radius: Config.value(Config.bar, "chipRadius", 2)
        color: Config.color("hoverFill", "#14e6dfd1")
      }

      Row {
        id: content
        anchors.centerIn: parent
        spacing: 4

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: chip.modelData.id
          color: chip.active
            ? Config.color("foreground", "#e6dfd1")
            : (hover.containsMouse ? Config.color("foreground", "#e6dfd1") : Config.color("muted", "#8b918f"))
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
          font.bold: chip.active
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: chip.active
          text: root.modeGlyph(root.activeMode)
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }

      Rectangle {
        visible: chip.active
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: Math.max(10, parent.width - 8)
        height: 2
        radius: 1
        color: Config.color("accent", "#f04a32")
      }

      MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (chip.active) Services.cycleWorkspaceMode()
          else root.focusWorkspace(chip.modelData.id)
        }
      }
    }
  }
}
