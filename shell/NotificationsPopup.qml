import QtQuick
import QtQuick.Layouts
import "."

PopupCard {
  id: root

  property var notifier
  readonly property var items: root.notifier ? root.notifier.items : []
  readonly property int count: root.notifier ? root.notifier.count : 0

  width: 340
  height: layout.implicitHeight + root.contentPadding * 2

  ColumnLayout {
    id: layout
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.contentPadding
    anchors.leftMargin: root.contentPadding
    anchors.rightMargin: root.contentPadding
    spacing: 10

    RowLayout {
      Layout.fillWidth: true

      Text {
        text: "Notifications"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "display", "DejaVu Serif")
        font.pixelSize: Config.value(Config.font, "titleSize", 16)
      }
      Item { Layout.fillWidth: true }
      Text {
        visible: root.count > 0
        text: "Clear all"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)

        MouseArea {
          anchors.fill: parent
          anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: if (root.notifier) root.notifier.clear()
        }
      }
    }

    Text {
      visible: root.count === 0
      text: "No notifications"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 12)
    }

    Flickable {
      id: flick
      Layout.fillWidth: true
      Layout.preferredHeight: Math.min(listColumn.implicitHeight, 360)
      visible: root.count > 0
      clip: true
      contentWidth: width
      contentHeight: listColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: listColumn
        width: flick.width
        spacing: 6

        Repeater {
          model: root.items

          Rectangle {
            id: card
            required property var modelData

            width: listColumn.width
            height: body.implicitHeight + 18
            radius: Config.value(Config.bar, "chipRadius", 3)
            color: Config.color("surface", "#242424")

            Column {
              id: body
              anchors.top: parent.top
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.topMargin: root.rowPadding
              anchors.leftMargin: root.rowPadding + 2
              anchors.rightMargin: root.rowPadding + root.iconSize + 2
              spacing: 3

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.modelData && card.modelData.appName ? card.modelData.appName : "Notification"
                color: Config.color("muted", "#9a9a9a")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: Config.value(Config.font, "size", 10)
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                visible: text !== ""
                text: card.modelData ? (card.modelData.summary || "") : ""
                color: Config.color("foreground", "#ffffff")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: Config.value(Config.font, "size", 12)
              }

              Text {
                width: parent.width
                visible: text !== ""
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                text: card.modelData ? (card.modelData.body || "") : ""
                color: Config.color("muted", "#9a9a9a")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: Config.value(Config.font, "size", 11)
              }
            }

            Glyph {
              anchors.top: parent.top
              anchors.right: parent.right
              anchors.topMargin: root.rowPadding
              anchors.rightMargin: root.rowPadding
              text: "󰅖"
              color: Config.color("muted", "#9a9a9a")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 10)

              MouseArea {
                anchors.fill: parent
                anchors.margins: -5
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.notifier) root.notifier.dismiss(card.modelData)
              }
            }
          }
        }
      }
    }
  }
}
