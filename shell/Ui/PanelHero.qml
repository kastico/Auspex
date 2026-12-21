import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property string title: ""
  property string meta: ""
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property Component iconComponent: null
  property Component trailingControl: null
  property real iconOpacity: 1

  implicitWidth: 280
  implicitHeight: Math.max(iconSlot.height, textCol.implicitHeight, trailingSlot.height) + 12

  Item {
    id: iconSlot
    width: Style.space(34)
    height: Style.space(34)
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    visible: root.iconComponent !== null
    opacity: root.iconOpacity
    Loader {
      id: iconLoader
      anchors.fill: parent
      active: root.iconComponent !== null
      sourceComponent: root.iconComponent
      onLoaded: if (item) {
        item.width = Qt.binding(function() { return iconSlot.width })
        item.height = Qt.binding(function() { return iconSlot.height })
      }
    }
  }

  Column {
    id: textCol
    anchors.left: iconSlot.visible ? iconSlot.right : parent.left
    anchors.leftMargin: iconSlot.visible ? 10 : 0
    anchors.right: trailingSlot.visible ? trailingSlot.left : parent.right
    anchors.rightMargin: trailingSlot.visible ? 10 : 0
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    Text {
      width: parent.width
      text: root.title
      color: root.foreground
      font.family: root.fontFamily
      font.pixelSize: Style.font.title
      font.bold: true
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
    Text {
      visible: root.meta !== ""
      width: parent.width
      text: root.meta
      color: Util.alpha(root.foreground, 0.68)
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
  }

  Item {
    id: trailingSlot
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    visible: root.trailingControl !== null
    width: trailingLoader.item ? Math.max(20, trailingLoader.item.width) : 0
    height: trailingLoader.item ? Math.max(20, trailingLoader.item.height) : 0
    Loader {
      id: trailingLoader
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      active: root.trailingControl !== null
      sourceComponent: root.trailingControl
      onLoaded: if (item) {
        item.width = Qt.binding(function() { return Math.max(20, Number(item.implicitWidth) || 20) })
        item.height = Qt.binding(function() { return Math.max(20, Number(item.implicitHeight) || 20) })
      }
    }
  }
}
