import QtQuick
import QtQuick.Layouts
import ".."

// Recent system notifications, straight from the shell's notification server.
Item {
  id: page

  property var notifier

  readonly property var items: page.notifier && page.notifier.items ? page.notifier.items : []
  readonly property int shown: Math.min(page.items.length, 4)
  readonly property int contentHeight: page.items.length === 0 ? 108 : 38 + page.shown * 58

  implicitHeight: page.contentHeight

  // Empty state
  RowLayout {
    visible: page.items.length === 0
    anchors.fill: parent
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Glyph {
        anchors.centerIn: parent
        text: "󰂚"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 17
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: "no notifications"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: "new system notifications show up here"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // List
  Column {
    visible: page.items.length > 0
    width: parent.width
    spacing: 8

    Item {
      width: parent.width
      height: 28

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: page.items.length + (page.items.length === 1 ? " notification" : " notifications")
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      HubButton {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        label: "Clear all"
        onClicked: if (page.notifier) page.notifier.clear()
      }
    }

    Flickable {
      width: parent.width
      height: page.shown * 58
      clip: true
      contentWidth: width
      contentHeight: notifColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: notifColumn
        width: parent.width
        spacing: 6

        Repeater {
          model: page.items

          Rectangle {
            id: notifRow
            required property var modelData
            readonly property string appName: notifRow.modelData && notifRow.modelData.appName
              ? String(notifRow.modelData.appName)
              : "Notification"
            width: notifColumn.width - 8
            height: 52
            radius: 12
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: Config.color("islandHairline", "#26f04a32")

            Column {
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.right: dismissBtn.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: notifRow.appName
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: notifRow.modelData ? String(notifRow.modelData.summary || "") : ""
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: notifRow.modelData && notifRow.modelData.body
                  ? String(notifRow.modelData.body).replace(/\n/g, " ")
                  : ""
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }

            Rectangle {
              id: dismissBtn
              anchors.right: parent.right
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              width: 24
              height: 24
              radius: 8
              color: dismissMouse.containsMouse
                ? Config.color("islandSurfaceHover", "#1fe6dfd1")
                : "transparent"

              Glyph {
                anchors.centerIn: parent
                text: "×"
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 14
              }

              MouseArea {
                id: dismissMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (page.notifier) page.notifier.dismiss(notifRow.modelData)
              }
            }
          }
        }
      }
    }
  }
}
