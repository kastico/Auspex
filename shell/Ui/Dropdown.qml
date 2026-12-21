import QtQuick
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property var options: []
  property var value: ""
  property bool showLabel: true
  property color foreground: Commons.Color.foreground
  property color background: "#14191d"
  property color accent: Commons.Color.accent
  property string fontFamily: Style.font.family
  property real fontSize: Style.font.body
  property real rowHeight: Style.spacing.controlHeight + 2
  property real popupRowHeight: 28
  property bool hasCursor: false
  property bool focusable: false
  property bool popupOpen: false
  property color color: foreground

  signal changed(var value)
  signal hovered(bool hovered)

  function optionValue(o) {
    if (o === undefined || o === null) return ""
    if (typeof o === "object") {
      if (o.value !== undefined) return String(o.value)
      if (o.id !== undefined) return String(o.id)
      if (o.key !== undefined) return String(o.key)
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
      if (o.id !== undefined) return String(o.id)
    }
    return String(o)
  }
  function selectedIndex() {
    if (!options) return -1
    var target = String(root.value)
    for (var i = 0; i < options.length; i++)
      if (optionValue(options[i]) === target) return i
    return options.length > 0 ? 0 : -1
  }
  function currentLabel() {
    var idx = selectedIndex()
    return idx >= 0 ? optionLabel(options[idx]) : String(root.value === undefined ? "" : root.value)
  }
  function open() { if (root.enabled) root.popupOpen = true }
  function close() { root.popupOpen = false }
  function toggle() { root.popupOpen = !root.popupOpen }
  function choose(v) {
    root.value = v
    root.changed(v)
    root.popupOpen = false
  }

  enabled: true
  activeFocusOnTab: focusable
  implicitWidth: Style.spacing.dropdownWidth
  implicitHeight: rowHeight

  Rectangle {
    id: trigger
    width: parent.width
    height: root.rowHeight
    radius: Style.cornerRadius
    color: root.activeFocus || root.hasCursor || hover.containsMouse
      ? Util.alpha(root.foreground, 0.10) : root.background
    border.width: 1
    border.color: root.activeFocus || root.popupOpen ? root.accent : Util.alpha(root.foreground, 0.22)

    Text {
      anchors.left: parent.left
      anchors.right: arrow.left
      anchors.leftMargin: 8
      anchors.rightMargin: 4
      anchors.verticalCenter: parent.verticalCenter
      text: root.currentLabel()
      color: root.color
      font.family: root.fontFamily
      font.pixelSize: root.fontSize
      elide: Text.ElideRight
      textFormat: Text.PlainText
    }
    Text {
      id: arrow
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      text: "󰅂"
      color: Util.alpha(root.foreground, 0.6)
      font.family: root.fontFamily
      font.pixelSize: Math.max(9, root.fontSize - 1)
      rotation: root.popupOpen ? -90 : 90
    }
    MouseArea {
      id: hover
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: root.hovered(true)
      onExited: root.hovered(false)
      onClicked: {
        if (root.focusable) root.forceActiveFocus()
        root.toggle()
      }
    }
  }

  Rectangle {
    id: popup
    visible: root.popupOpen
    z: 1000
    x: 0
    y: root.rowHeight + 2
    width: Math.max(root.width, 160)
    height: menu.implicitHeight + 8
    radius: Style.cornerRadius
    color: "#14191d"
    border.width: 1
    border.color: root.accent

    Column {
      id: menu
      x: 4
      y: 4
      width: parent.width - 8
      Repeater {
        id: menuRepeater
        model: root.options || []
        delegate: Rectangle {
          id: option
          required property var modelData
          required property int index
          readonly property string optValue: root.optionValue(modelData)
          readonly property bool selected: String(root.value) === optValue
          width: menu.width
          height: root.popupRowHeight
          radius: 4
          color: selected ? Util.alpha(root.accent, 0.18)
            : (optMouse.containsMouse ? Util.alpha(root.foreground, 0.10) : "transparent")
          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.optionLabel(option.modelData)
            color: option.selected ? root.accent : root.foreground
            font.family: root.fontFamily
            font.pixelSize: root.fontSize
          }
          MouseArea {
            id: optMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: root.choose(option.optValue)
          }
        }
      }
    }
  }

  Keys.onUpPressed: if (root.options.length > 0) {
    var i = root.selectedIndex()
    root.choose(root.optionValue(root.options[(i - 1 + root.options.length) % root.options.length]))
  }
  Keys.onDownPressed: if (root.options.length > 0) {
    var j = root.selectedIndex()
    root.choose(root.optionValue(root.options[(j + 1) % root.options.length]))
  }
  Keys.onReturnPressed: root.toggle()
  Keys.onEnterPressed: root.toggle()
  Keys.onSpacePressed: root.toggle()
  Keys.onEscapePressed: root.close()
}
