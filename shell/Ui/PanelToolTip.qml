import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property string text: ""
  property string fontFamily: Style.font.family
  property int delay: 0
  property int closePolicy: 0
  visible: false
  z: 1000
  x: parent ? Math.round(parent.width / 2 - width / 2) : 0
  y: parent ? Math.round(parent.height + 4) : 0
  width: box.implicitWidth
  height: box.implicitHeight
  implicitWidth: width
  implicitHeight: height

  Rectangle {
    id: box
    implicitWidth: tip.implicitWidth + 14
    implicitHeight: tip.implicitHeight + 8
    radius: 4
    color: "#171d21"
    border.width: 1
    border.color: Util.alpha(Commons.Color.foreground, 0.18)
    Text {
      id: tip
      anchors.centerIn: parent
      text: root.text
      color: Commons.Color.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      textFormat: Text.PlainText
    }
  }
}
