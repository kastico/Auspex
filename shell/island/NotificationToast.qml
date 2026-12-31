import QtQuick
import QtQuick.Layouts
import ".."

// Transient notification banner shown when the Island expands on arrival.
Item {
  id: root

  property var notification: ({})

  signal opened()
  signal dismissed()

  readonly property string appName: notification && notification.appName ? String(notification.appName) : "Notification"
  readonly property string summary: notification && notification.summary ? String(notification.summary) : ""
  readonly property string body: notification && notification.body ? String(notification.body) : ""

  implicitHeight: 88

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.opened()
  }

  RowLayout {
    anchors.fill: parent
    anchors.leftMargin: 16
    anchors.rightMargin: 12
    spacing: 12

    Rectangle {
      Layout.preferredWidth: 40
      Layout.preferredHeight: 40
      radius: 13
      color: Config.color("islandTile", "#0dffffff")

      Glyph {
        anchors.centerIn: parent
        text: "󰂚"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 18
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: root.appName
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: root.summary !== "" ? root.summary : root.appName
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
        font.bold: true
      }

      Text {
        Layout.fillWidth: true
        visible: root.body !== ""
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        text: root.body
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }

    Rectangle {
      Layout.alignment: Qt.AlignTop
      Layout.preferredWidth: 24
      Layout.preferredHeight: 24
      radius: 8
      color: closeMouse.containsMouse
        ? Config.color("islandSurfaceHover", "#1fe6dfd1")
        : "transparent"

      Glyph {
        anchors.centerIn: parent
        text: "×"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      MouseArea {
        id: closeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.dismissed()
      }
    }
  }
}
