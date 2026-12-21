import QtQuick
import qs.Commons

FocusScope {
  id: root

  property bool blocked: false
  signal closeRequested()
  signal tabRequested(int direction)
  signal moveRequested(int dx, int dy)
  signal activateRequested()
  signal returnRequested()
  signal deleteRequested()
  signal textKey(string text, int modifiers)

  activeFocusOnTab: true

  Keys.onPressed: function(event) {
    if (root.blocked) return
    var handled = true
    if (event.key === Qt.Key_Escape) {
      root.closeRequested()
    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
      var direction = (event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier)) ? -1 : 1
      root.tabRequested(direction)
    } else if (event.key === Qt.Key_Up) {
      root.moveRequested(0, -1)
    } else if (event.key === Qt.Key_Down) {
      root.moveRequested(0, 1)
    } else if (event.key === Qt.Key_Left) {
      root.moveRequested(-1, 0)
    } else if (event.key === Qt.Key_Right) {
      root.moveRequested(1, 0)
    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
      root.returnRequested()
      root.activateRequested()
    } else if (event.key === Qt.Key_Space) {
      root.activateRequested()
    } else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
      root.deleteRequested()
    } else if (event.text && event.text.length > 0) {
      if (root.textKey.length > 0) root.textKey(event.text, event.modifiers)
    } else {
      handled = false
    }
    if (handled) event.accepted = true
  }
}
