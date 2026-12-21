import QtQuick
import qs.Commons
import qs.Commons as Commons

Rectangle {
  id: root
  property color foreground: Commons.Color.foreground
  implicitHeight: 1
  height: 1
  color: Util.alpha(foreground, 0.14)
}
