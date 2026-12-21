import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var options: []
  property var value: ""
  property int cursorIndex: -1
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color background: "transparent"
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body
  property bool focusable: false
  property bool enabled: true
  property real spacing: 2
  signal changed(var value)

  activeFocusOnTab: focusable
  implicitWidth: group.implicitWidth
  implicitHeight: group.implicitHeight
  opacity: enabled ? 1 : 0.45

  function optionValue(o) {
    if (o === undefined || o === null) return ""
    if (typeof o === "object") {
      if (o.value !== undefined) return String(o.value)
      if (o.id !== undefined) return String(o.id)
      if (o.label !== undefined) return String(o.label)
    }
    return String(o)
  }
  function optionLabel(o) {
    if (o === undefined || o === null) return ""
    if (typeof o === "object") {
      if (o.label !== undefined) return String(o.label)
      if (o.name !== undefined) return String(o.name)
      if (o.value !== undefined) return String(o.value)
    }
    return String(o)
  }

  Row {
    id: group
    spacing: root.spacing
    Repeater {
      model: root.options || []
      delegate: Item {
        id: option
        required property var modelData
        required property int index
        readonly property string optValue: root.optionValue(modelData)
        readonly property bool selected: String(root.value) === optValue
        readonly property bool cursorHere: root.cursorIndex === index
        width: optionLabel.implicitWidth + 14
        height: 26
        Rectangle {
          anchors.fill: parent
          radius: 4
          color: option.selected ? Util.alpha(root.accent, 0.22)
            : (option.cursorHere ? Util.alpha(root.foreground, 0.12)
              : (optMouse.containsMouse ? Util.alpha(root.foreground, 0.08) : "transparent"))
          border.width: option.selected || option.cursorHere ? 1 : 0
          border.color: option.selected || option.cursorHere ? root.accent : "transparent"
        }
        Text {
          id: optionLabel
          anchors.centerIn: parent
          text: root.optionLabel(option.modelData)
          color: option.selected ? root.accent : root.foreground
          font.family: root.fontFamily
          font.pixelSize: root.fontSize
          elide: Text.ElideRight
        }
        MouseArea {
          id: optMouse
          anchors.fill: parent
          hoverEnabled: true
          enabled: root.enabled
          cursorShape: Qt.PointingHandCursor
          onClicked: root.changed(option.optValue)
        }
      }
    }
  }
}
