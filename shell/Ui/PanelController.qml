import QtQuick

QtObject {
  id: root
  property bool open: false
  signal openedChanged()
  onOpenChanged: root.openedChanged()
  function show() { if (!root.open) root.open = true }
  function hide() { if (root.open) root.open = false }
  function toggle() { root.open = !root.open }
}
