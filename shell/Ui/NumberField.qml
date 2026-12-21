import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property alias input: inputField
  property string label: ""
  property real value: 0
  property real from: 0
  property real to: 100
  property real fieldWidth: Style.space(104)
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body
  signal modified(real value)

  implicitWidth: fieldWidth
  implicitHeight: labelText.implicitHeight + 4 + box.height

  function fmt(v) { return Math.abs(v - Math.round(v)) < 0.00001 ? String(Math.round(v)) : String(v) }
  function commit() {
    var n = Number(inputField.text)
    if (!isFinite(n)) n = root.value
    n = Math.max(root.from, Math.min(root.to, n))
    inputField.text = fmt(n)
    root.modified(n)
  }

  onValueChanged: if (!inputField.activeFocus) inputField.text = fmt(value)
  Component.onCompleted: inputField.text = fmt(value)

  Text {
    id: labelText
    width: parent.width
    visible: root.label !== ""
    text: root.label
    color: Util.alpha(root.foreground, 0.68)
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    elide: Text.ElideRight
  }

  Rectangle {
    id: box
    width: root.fieldWidth
    height: Math.max(26, inputField.font.pixelSize + 12)
    anchors.top: labelText.bottom
    anchors.topMargin: 4
    radius: 4
    color: "#0e1114"
    border.width: 1
    border.color: inputField.activeFocus ? Commons.Color.accent : Util.alpha(root.foreground, 0.18)

  TextInput {
    id: inputField
    anchors.fill: parent
    anchors.leftMargin: 8
    anchors.rightMargin: 8
    verticalAlignment: TextInput.AlignVCenter
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: root.fontSize
    selectionColor: Commons.Color.accent
    selectedTextColor: "#0e1114"
    validator: DoubleValidator { bottom: root.from; top: root.to; decimals: 2; notation: DoubleValidator.StandardNotation }
    onAccepted: root.commit()
    onEditingFinished: root.commit()
  }
  }
}
