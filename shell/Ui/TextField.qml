import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property alias text: input.text
  property alias font: input.font
  property color foreground: Commons.Color.foreground
  property color color: foreground
  property string placeholderText: ""
  property color placeholderTextColor: Util.alpha(foreground, 0.45)
  property real horizontalPadding: 8
  property real verticalPadding: 6
  property real trailingPadding: 0
  property Item background: null
  property bool hasError: false
  signal accepted()
  signal editingFinished()
  signal textEdited()

  implicitWidth: 180
  implicitHeight: Math.max(28, input.font.pixelSize + verticalPadding * 2 + 8)

  onBackgroundChanged: attachBackground()
  Component.onCompleted: attachBackground()

  function attachBackground() {
    if (!root.background) return
    try {
      root.background.parent = root
      root.background.z = -1
      root.background.anchors.fill = root
    } catch (e) {}
  }

  Rectangle {
    visible: root.background === null
    anchors.fill: parent
    radius: 4
    color: "#0e1114"
    border.width: 1
    border.color: root.activeFocus || input.activeFocus
      ? Commons.Color.accent
      : (root.hasError ? Commons.Color.urgent : Util.alpha(root.foreground, 0.18))
  }

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: root.horizontalPadding
    anchors.rightMargin: root.horizontalPadding + root.trailingPadding
    anchors.topMargin: root.verticalPadding
    anchors.bottomMargin: root.verticalPadding
    enabled: root.enabled
    color: root.color
    selectionColor: Commons.Color.accent
    selectedTextColor: "#0e1114"
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    clip: true
    selectByMouse: true
    onTextChanged: if (input.activeFocus) root.textEdited()
    onAccepted: root.accepted()
    onEditingFinished: root.editingFinished()
  }

  Text {
    visible: input.text === "" && root.placeholderText !== ""
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.horizontalPadding
    anchors.rightMargin: root.horizontalPadding + root.trailingPadding
    anchors.verticalCenter: parent.verticalCenter
    text: root.placeholderText
    color: root.placeholderTextColor
    font.family: input.font.family
    font.pixelSize: input.font.pixelSize
    elide: Text.ElideRight
  }
}
