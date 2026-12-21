import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property bool opened: false
  property string message: ""
  property string confirmText: "Confirm"
  property string cancelText: "Cancel"
  property color background: "#14191d"
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property int selectedIndex: 0
  signal canceled()
  signal confirmed()

  visible: opened
  z: 2000
  anchors.fill: parent
  activeFocusOnTab: true
  onOpenedChanged: if (opened) Qt.callLater(root.forceActiveFocus)

  function cancel() { root.opened = false; root.canceled() }
  function confirm() { root.opened = false; root.confirmed() }
  function handleKey(key) {
    if (key === Qt.Key_Escape) root.cancel()
    else if (key === Qt.Key_Left || key === Qt.Key_Backtab) root.selectedIndex = 0
    else if (key === Qt.Key_Right || key === Qt.Key_Tab) root.selectedIndex = 1
    else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      if (root.selectedIndex === 1) root.confirm()
      else root.cancel()
    }
  }

  Rectangle {
    anchors.fill: parent
    color: Util.alpha("#0e1114", 0.72)
    MouseArea {
      anchors.fill: parent
      onClicked: root.cancel()
    }
  }

  Rectangle {
    width: Math.min(380, parent.width - 32)
    height: dialogCol.implicitHeight + 28
    anchors.centerIn: parent
    radius: Style.cornerRadius + 2
    color: root.background
    border.width: 1
    border.color: Util.alpha(Commons.Color.accent, 0.55)

    Column {
      id: dialogCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: 14
      spacing: 16

      Text {
        width: parent.width
        text: root.message
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
      }

      Row {
        width: parent.width
        spacing: 8
        Button {
          width: (parent.width - 8) / 2
          height: 28
          text: root.cancelText
          bordered: true
          selected: root.selectedIndex === 0
          foreground: root.foreground
          accent: Commons.Color.accent
          fontFamily: root.fontFamily
          fontSize: Style.font.body
          onHovered: function(hovered) { if (hovered) root.selectedIndex = 0 }
          onClicked: root.cancel()
        }
        Button {
          width: (parent.width - 8) / 2
          height: 28
          text: root.confirmText
          bordered: true
          selected: root.selectedIndex === 1
          foreground: root.foreground
          accent: Commons.Color.accent
          fontFamily: root.fontFamily
          fontSize: Style.font.body
          onHovered: function(hovered) { if (hovered) root.selectedIndex = 1 }
          onClicked: root.confirm()
        }
      }
    }
  }

  Keys.onPressed: function(event) {
    root.handleKey(event.key)
    event.accepted = true
  }
}
