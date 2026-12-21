import QtQuick
import qs.Commons
import qs.Commons as Commons

Text {
  id: root
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property real bottomPadding: 2
  textFormat: Text.PlainText
  color: Util.alpha(foreground, 0.68)
  font.family: fontFamily
  font.pixelSize: Style.font.caption
  font.bold: true
  font.letterSpacing: 0.7
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
}
