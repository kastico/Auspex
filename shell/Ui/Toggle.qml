import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property string label: ""
  property string description: ""
  property bool checked: false
  property bool hasCursor: false
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body
  property real titleSize: Style.font.body
  signal clicked()
  signal hovered(bool hovered)

  enabled: true
  opacity: enabled ? 1 : 0.45
  implicitWidth: Math.max(220, textCol.implicitWidth + 54)
  implicitHeight: Math.max(34, textCol.implicitHeight + 12)

  Rectangle {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: root.hasCursor || mouse.containsMouse ? Util.alpha(root.foreground, 0.07) : "transparent"
    border.width: root.hasCursor ? 1 : 0
    border.color: Util.alpha(root.accent, 0.55)
  }

  Column {
    id: textCol
    anchors.left: parent.left
    anchors.right: sw.left
    anchors.rightMargin: 10
    anchors.leftMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    Text {
      width: parent.width
      text: root.label
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: root.titleSize
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
    Text {
      visible: root.description !== ""
      width: parent.width
      text: root.description
      color: Util.alpha(root.foreground, 0.62)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      wrapMode: Text.WordWrap
      textFormat: Text.PlainText
    }
  }

  Rectangle {
    id: sw
    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    width: 34
    height: 18
    radius: 9
    color: root.checked ? Util.alpha(root.accent, 0.30) : Util.alpha(root.foreground, 0.12)
    border.width: 1
    border.color: root.checked ? root.accent : Util.alpha(root.foreground, 0.30)
    Rectangle {
      width: 12
      height: 12
      radius: 6
      y: 3
      x: root.checked ? parent.width - width - 4 : 4
      color: root.checked ? root.accent : root.foreground
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: root.enabled
    cursorShape: Qt.PointingHandCursor
    onEntered: root.hovered(true)
    onExited: root.hovered(false)
    onClicked: root.clicked()
  }
  Keys.onReturnPressed: if (root.enabled) root.clicked()
  Keys.onSpacePressed: if (root.enabled) root.clicked()
}
