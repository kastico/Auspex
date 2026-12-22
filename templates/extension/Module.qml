import QtQuick
import QtQuick.Layouts

// Island module page. The host provides ui, notifier, moduleId,
// moduleConfig and requestClose(). Keep the root height sensible: the island
// asks for implicitHeight and scrolls gracefully when it is tall.
Item {
  id: root

  property var ui
  property var notifier
  property string moduleId: "__ID__"
  property var moduleConfig: ({})
  property var requestClose: null

  implicitHeight: 132
  width: parent ? parent.width : 320

  Rectangle {
    anchors.fill: parent
    radius: 14
    color: "#2c2c2e"
    border.width: 1
    border.color: "#1fffffff"

    ColumnLayout {
      anchors.fill: parent
      anchors.margins: 16
      spacing: 8

      RowLayout {
        spacing: 10

        Rectangle {
          Layout.preferredWidth: 34
          Layout.preferredHeight: 34
          radius: 9
          color: "#264c8dff"

          Text {
            anchors.centerIn: parent
            text: "✦"
            color: "#4c8dff"
            font.pixelSize: 16
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 2

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "__NAME__"
            color: "#f5f5f7"
            font.pixelSize: 13
            font.bold: true
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: "Edit Module.qml to build your island module."
            color: "#98989d"
            font.pixelSize: 10
          }
        }
      }

      Item { Layout.fillHeight: true }

      Rectangle {
        Layout.preferredWidth: 84
        Layout.preferredHeight: 26
        Layout.alignment: Qt.AlignRight
        radius: 8
        color: closeMouse.containsMouse ? "#48484a" : "#3a3a3c"

        Text {
          anchors.centerIn: parent
          text: "Close"
          color: "#f5f5f7"
          font.pixelSize: 10
          font.weight: Font.DemiBold
        }

        MouseArea {
          id: closeMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (root.requestClose) root.requestClose()
        }
      }
    }
  }
}
