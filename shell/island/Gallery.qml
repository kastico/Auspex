import QtQuick
import ".."

// The Island's home: grouped grids of module tiles. Auspex-style gallery,
// but purely presentational: the Island decides what each tile opens.
// Scrolls when the sections are taller than the panel.
Item {
  id: gallery

  property var sections: []
  property string query: ""
  property int columns: 5
  property int tileHeight: 62
  property int gap: 8
  property int selected: 0
  property var tileYs: ({})
  signal open(string id)

  readonly property int headerHeight: 20
  readonly property int sectionGap: 12

  // Flat list of what the search left, in section order, so keyboard
  // selection is a single index even though the grid is drawn per section.
  readonly property var filtered: {
    var q = String(gallery.query || "").trim().toLowerCase()
    var out = []
    for (var s = 0; s < gallery.sections.length; s++) {
      var tiles = gallery.sections[s].tiles || []
      for (var i = 0; i < tiles.length; i++) {
        var tile = tiles[i]
        if (q === "" || String(tile.title).toLowerCase().indexOf(q) >= 0
            || String(tile.id).toLowerCase().indexOf(q) >= 0) {
          out.push({ tile: tile, section: s, index: out.length })
        }
      }
    }
    return out
  }

  readonly property var visibleSections: {
    var out = []
    for (var s = 0; s < gallery.sections.length; s++) {
      var items = []
      for (var i = 0; i < gallery.filtered.length; i++) {
        if (gallery.filtered[i].section === s) items.push(gallery.filtered[i])
      }
      if (items.length > 0) out.push({ label: gallery.sections[s].label || "", items: items })
    }
    return out
  }

  readonly property int contentHeight: {
    if (gallery.filtered.length === 0) return 108
    var height = 0
    for (var s = 0; s < gallery.visibleSections.length; s++) {
      var section = gallery.visibleSections[s]
      var rows = Math.ceil(section.items.length / gallery.columns)
      if (s > 0) height += gallery.sectionGap
      if (section.label !== "") height += gallery.headerHeight
      height += rows * gallery.tileHeight + (rows - 1) * gallery.gap
    }
    return height
  }

  implicitHeight: gallery.contentHeight

  onFilteredChanged: {
    if (gallery.selected >= gallery.filtered.length) {
      gallery.selected = Math.max(0, gallery.filtered.length - 1)
    }
    gallery.tileYs = ({})
    Qt.callLater(gallery.ensureVisible)
  }

  onSelectedChanged: gallery.ensureVisible()

  function track(tile, index) {
    gallery.tileYs[index] = tile.mapToItem(sectionColumn, 0, 0).y
  }

  function ensureVisible() {
    var y = gallery.tileYs[gallery.selected]
    if (y === undefined) return
    var top = flick.contentY
    var bottom = top + flick.height
    if (y - 6 < top) {
      flick.contentY = Math.max(0, y - 6)
    } else if (y + gallery.tileHeight + 6 > bottom) {
      var maxY = Math.max(0, flick.contentHeight - flick.height)
      flick.contentY = Math.min(maxY, y + gallery.tileHeight + 6 - flick.height)
    }
  }

  function move(dx, dy) {
    var count = gallery.filtered.length
    if (count === 0) return
    var next = gallery.selected + dx + dy * gallery.columns
    gallery.selected = Math.max(0, Math.min(count - 1, next))
  }

  function openSelected() {
    if (gallery.selected >= 0 && gallery.selected < gallery.filtered.length) {
      gallery.open(gallery.filtered[gallery.selected].tile.id)
    }
  }

  Flickable {
    id: flick
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: sectionColumn.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: sectionColumn
      x: 0
      y: 0
      width: flick.width
      spacing: gallery.sectionGap

      Repeater {
        model: gallery.visibleSections

        Column {
          required property var modelData
          width: sectionColumn.width
          spacing: 6

          Text {
            visible: modelData.label !== ""
            height: 14
            text: modelData.label
            color: Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            font.bold: true
            font.letterSpacing: 0.6
          }

          Grid {
            width: parent.width
            columns: gallery.columns
            spacing: gallery.gap
            rowSpacing: gallery.gap

            Repeater {
              model: modelData.items

              Rectangle {
                id: tile
                required property var modelData
                readonly property var entry: tile.modelData.tile
                readonly property bool hovered: tileMouse.containsMouse
                readonly property bool current: gallery.selected === tile.modelData.index
                width: (parent.width - (gallery.columns - 1) * gallery.gap) / gallery.columns
                height: gallery.tileHeight
                radius: 16
                color: tile.hovered || tile.current
                  ? Config.color("islandSurfaceHover", "#1affffff")
                  : Config.color("islandSurface", "#12ffffff")
                border.width: 1
                border.color: tile.current
                  ? Config.color("accent", "#f04a32")
                  : (tile.hovered
                    ? Config.color("islandHairlineStrong", "#40ffffff")
                    : Config.color("islandHairline", "#1fffffff"))

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }

                Component.onCompleted: gallery.track(tile, tile.modelData.index)
                onYChanged: gallery.track(tile, tile.modelData.index)

                Column {
                  anchors.centerIn: parent
                  width: parent.width - 12
                  spacing: 5

                  Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: tile.entry.glyph || "◆"
                    color: tile.hovered || tile.current
                      ? Config.color("accent", "#f04a32")
                      : Config.color("foreground", "#ffffff")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 19
                  }

                  Text {
                    width: parent.width
                    text: tile.entry.title || tile.entry.id
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    color: Config.color("muted", "#9a9a9a")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 9
                  }
                }

                MouseArea {
                  id: tileMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    gallery.selected = tile.modelData.index
                    gallery.open(tile.entry.id)
                  }
                }
              }
            }
          }
        }
      }
    }
  }

  Text {
    visible: gallery.filtered.length === 0
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: 108
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: "nothing matches “" + gallery.query + "”"
    color: Config.color("muted", "#9a9a9a")
    font.family: Config.value(Config.font, "family", "monospace")
    font.pixelSize: 11
  }
}
