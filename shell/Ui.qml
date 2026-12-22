import QtQuick

// Shell-local UI state shared by the bar, menus and popups.
QtObject {
  id: root

  property string popup: ""
  property real popupAnchorX: -1
  property real popupAnchorY: -1
  property bool islandPinned: false
  property bool settingsOpen: false
  property string settingsSection: ""
  property bool commandOpen: false
  property bool scratchpadOpen: false
  property bool quickOpen: false
  property bool radialOpen: false
  property bool cleaningOpen: false
  property bool switcherOpen: false
  property bool editorOpen: false
  property string editorPath: ""
  property int editorRevision: 0
  property var pins: []
  property var island: null
  property var workbench: null
  readonly property bool popupOpen: root.popup !== ""

  function togglePopup(name, x, y) {
    if (root.popup === name) {
      root.popup = ""
      return
    }
    root.openPopup(name, x, y)
  }

  function openPopup(name, x, y) {
    root.popup = name
    root.popupAnchorX = (x === undefined || x === null) ? -1 : x
    root.popupAnchorY = (y === undefined || y === null) ? -1 : y
  }

  function closePopup() {
    root.popup = ""
  }

  function unpin(path) {
    root.pins = root.pins.filter(function(item) { return item !== path })
  }

  function toggleIsland() {
    root.islandPinned = !root.islandPinned
  }
}
