import QtQuick
import Quickshell
import "."

// Sandbox lens: every sandbox, what it shares, and one click to enter it.
PopupCard {
  id: root

  property var ui

  readonly property var list: Services.sandboxes
  readonly property int rowHeight: 44
  readonly property int running: {
    var count = 0
    for (var i = 0; i < root.list.length; i++)
      if (root.list[i] && root.list[i].running && root.list[i].running.length > 0) count++
    return count
  }

  // Column.implicitHeight does not track children that grow after creation
  // (the rows), so the card height is summed from the live pieces instead.
  readonly property int gap: 3
  readonly property int footerHeight: 26

  width: 400
  height: root.contentPadding * 2 + header.height + rowsBox.height
    + (empty.visible ? empty.implicitHeight : 0) + 1 + footer.height
    + root.gap * (3 + (empty.visible ? 1 : 0))

  function hintFor(item) {
    var bits = [String(item.work || "")]
    var shares = (item.shares || []).length
    if (shares > 0) bits.push(shares + (shares === 1 ? " share" : " shares"))
    var tools = 0
    var groups = item.installed || []
    for (var i = 0; i < groups.length; i++) tools += (groups[i].items || []).length
    if (tools > 0) bits.push(tools + (tools === 1 ? " tool" : " tools"))
    if (item.session && item.session.running) bits.push("session")
    return bits.join("  ·  ")
  }

  function stateFor(item) {
    if (item.running && item.running.length > 0) return "running"
    return item.offline ? "offline" : "online"
  }

  function enter(name) {
    Quickshell.execDetached([Config.platformDir + "/sandbox", "open", String(name)])
    if (root.ui) root.ui.closePopup()
  }

  Column {
    id: content
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.margins: root.contentPadding
    spacing: root.gap

    Item {
      id: header
      width: parent.width
      height: 22

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "Sandboxes"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
        font.bold: true
      }

      Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: root.list.length + " · " + root.running + " running"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }

    Item {
      id: rowsBox
      width: parent.width
      height: root.list.length === 0
        ? 0
        : root.list.length * root.rowHeight + (root.list.length - 1) * content.spacing

      Repeater {
        model: root.list

        Rectangle {
          id: row
          required property int index
          required property var modelData
          y: index * (root.rowHeight + content.spacing)
          width: rowsBox.width
          height: root.rowHeight
          radius: 2
          color: hover.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent"

          Column {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: state.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: row.modelData.name
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 12
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: root.hintFor(row.modelData)
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }
          }

          Text {
            id: state
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.stateFor(row.modelData)
            color: root.stateFor(row.modelData) === "running"
              ? Config.color("accent", "#f04a32")
              : Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.enter(row.modelData.name)
          }
        }
      }
    }

    Text {
      id: empty
      visible: root.list.length === 0
      width: parent.width
      text: "No sandboxes yet. Create one from the Workbench or `auspex sandbox open`."
      color: Config.color("muted", "#8b918f")
      wrapMode: Text.WordWrap
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 10
    }

    Rectangle {
      width: parent.width
      height: 1
      color: Config.color("border", "#2a3035")
      opacity: 0.6
    }

    Rectangle {
      id: footer
      width: parent.width
      height: root.footerHeight
      radius: 2
      color: pageHover.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent"

      Text {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: "Open the Sandboxes page"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      MouseArea {
        id: pageHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (root.ui) root.ui.closePopup()
          Config.ipc("workbench", "openSandboxes")
        }
      }
    }
  }
}
