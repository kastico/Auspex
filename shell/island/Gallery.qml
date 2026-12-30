import QtQuick
import ".."

// The Island's home: a grid of module tiles. Auspex-style gallery, but purely
// presentational: the Island decides what each tile opens.
//
// The grid always fills its width: every row stretches its tiles to share the
// space, even the last partial row. It shows two rows by default (the
// favourites), with an arrow at the bottom to reveal the rest. Favourite
// module ids come first and are edited in Island Layout settings.
Item {
  id: gallery

  property var sections: []
  property string query: ""
  property int columns: 5
  property int tileHeight: 62
  property int gap: 8
  property bool listMode: false
  property int selected: 0
  property var tileYs: ({})
  property var favorites: []
  property bool expanded: false
  property int collapsedRows: 2
  signal open(string id)

  readonly property int arrowHeight: 22
  readonly property bool searching: String(gallery.query || "").trim() !== ""

  // Flat list of what the search left and what the favourites reorder, so
  // keyboard selection is a single index even though the grid is drawn per row.
  readonly property var filtered: {
    var q = String(gallery.query || "").trim().toLowerCase()
    var out = []
    for (var s = 0; s < gallery.sections.length; s++) {
      var tiles = gallery.sections[s].tiles || []
      for (var i = 0; i < tiles.length; i++) {
        var tile = tiles[i]
        if (q === "" || String(tile.title).toLowerCase().indexOf(q) >= 0
            || String(tile.id).toLowerCase().indexOf(q) >= 0) {
          out.push({ tile: tile, index: out.length })
        }
      }
    }
    var fav = gallery.favorites || []
    if (fav.length === 0) return out
    var picked = []
    var rest = []
    for (var j = 0; j < out.length; j++) {
      var key = String(out[j].tile.moduleId || out[j].tile.id)
      var pos = fav.indexOf(key)
      if (pos >= 0) picked.push({ item: out[j], pos: pos })
      else rest.push(out[j])
    }
    picked.sort(function(a, b) { return a.pos - b.pos })
    var ordered = []
    for (var k = 0; k < picked.length; k++) ordered.push(picked[k].item)
    ordered = ordered.concat(rest)
    for (var n = 0; n < ordered.length; n++) ordered[n].index = n
    return ordered
  }

  readonly property int gridColumns: Math.max(1, gallery.columns)
  readonly property bool showAll: gallery.expanded || gallery.searching
  readonly property int visibleItemCount: gallery.showAll ? gallery.filtered.length
    : Math.min(gallery.filtered.length, gallery.gridColumns * gallery.collapsedRows)
  readonly property int rowCount: gallery.visibleItemCount === 0 ? 0
    : Math.ceil(gallery.visibleItemCount / gallery.gridColumns)

  // Balance the visible tiles over their rows (e.g. 5 -> 3+2, not 4+1) so
  // every row can stretch to the full width instead of leaving holes.
  readonly property var rows: {
    var n = gallery.visibleItemCount
    var r = gallery.rowCount
    if (r === 0) return []
    var base = Math.floor(n / r)
    var extra = n % r
    var out = []
    var at = 0
    for (var i = 0; i < r; i++) {
      var size = base + (i < extra ? 1 : 0)
      out.push(gallery.filtered.slice(at, at + size))
      at += size
    }
    return out
  }
  readonly property bool hasMore: gallery.filtered.length > gallery.gridColumns * gallery.collapsedRows

  readonly property int contentHeight: {
    if (gallery.filtered.length === 0) return 108
    if (gallery.listMode) return gallery.filtered.length * 40 + Math.max(0, gallery.filtered.length - 1) * 4
    var rowsShown = gallery.rowCount
    var height = rowsShown * gallery.tileHeight + Math.max(0, rowsShown - 1) * gallery.gap
    if (gallery.hasMore && !gallery.searching) height += gallery.arrowHeight + gallery.gap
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
    gallery.tileYs[index] = tile.mapToItem(rowsColumn, 0, 0).y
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
    var next = gallery.selected + dx + dy * gallery.gridColumns
    gallery.selected = Math.max(0, Math.min(count - 1, next))
  }

  function openSelected() {
    if (gallery.selected >= 0 && gallery.selected < gallery.filtered.length) {
      gallery.open(gallery.filtered[gallery.selected].tile.id)
    }
  }

  Flickable {
    id: flick
    visible: !gallery.listMode
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: rowsColumn.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: rowsColumn
      x: 0
      y: 0
      width: flick.width
      spacing: gallery.gap

      Repeater {
        model: gallery.rows

        Row {
          id: gridRow
          required property var modelData
          width: rowsColumn.width
          spacing: gallery.gap

          Repeater {
            model: gridRow.modelData

            Rectangle {
              id: tile
              required property var modelData
              readonly property var entry: tile.modelData.tile
              readonly property bool hovered: tileMouse.containsMouse
              readonly property bool current: gallery.selected === tile.modelData.index
              width: (gridRow.width - (gridRow.modelData.length - 1) * gallery.gap) / gridRow.modelData.length
              height: gallery.tileHeight
              radius: 13
              color: tile.hovered || tile.current
                ? Config.color("surface", "#2c2c2e")
                : Config.color("islandSurface", "#18ffffff")
              border.width: 1
              border.color: tile.current
                ? Config.color("accent", "#4c8dff")
                : "transparent"

              Behavior on color { ColorAnimation { duration: 120 } }
              Behavior on border.color { ColorAnimation { duration: 120 } }

              Component.onCompleted: gallery.track(tile, tile.modelData.index)
              onYChanged: gallery.track(tile, tile.modelData.index)

              Column {
                anchors.centerIn: parent
                width: parent.width - 12
                spacing: 5

                Glyph {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: tile.entry.glyph || "◆"
                  color: tile.hovered || tile.current
                    ? Config.color("accent", "#4c8dff")
                    : Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 19
                }

                Text {
                  width: parent.width
                  text: tile.entry.title || tile.entry.id
                  horizontalAlignment: Text.AlignHCenter
                  elide: Text.ElideRight
                  color: Config.color("muted", "#98989d")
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

      // Show more / show less: the two visible rows are the favourites.
      Rectangle {
        visible: gallery.hasMore && !gallery.searching
        width: 64
        height: gallery.arrowHeight
        x: (parent.width - width) / 2
        radius: height / 2
        color: arrowMouse.containsMouse
          ? Config.color("surface", "#2c2c2e")
          : Config.color("islandSurface", "#18ffffff")
        Behavior on color { ColorAnimation { duration: 120 } }

        Glyph {
          anchors.centerIn: parent
          text: gallery.expanded ? "⌃" : "⌄"
          color: Config.color("muted", "#98989d")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
        }

        MouseArea {
          id: arrowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: gallery.expanded = !gallery.expanded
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

  Flickable {
    visible: gallery.listMode
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: listColumn.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: listColumn
      width: parent.width
      spacing: 4

      Repeater {
        model: gallery.listMode ? gallery.filtered : []

        Rectangle {
          id: listRow
          required property var modelData
          readonly property bool hovered: listMouse.containsMouse
          readonly property bool current: gallery.selected === listRow.modelData.index
          width: listColumn.width
          height: 40
          radius: 10
          color: listRow.hovered || listRow.current
            ? Config.color("surface", "#2c2c2e")
            : Config.color("islandSurface", "#14ffffff")
          border.width: 1
          border.color: listRow.current ? Config.color("accent", "#4c8dff") : "transparent"

          Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Item {
              anchors.verticalCenter: parent.verticalCenter
              width: 18
              height: 18

              Glyph {
                anchors.centerIn: parent
                text: listRow.modelData.tile.glyph || "◆"
                color: listRow.hovered || listRow.current
                  ? Config.color("accent", "#4c8dff")
                  : Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 15
              }
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 28
              elide: Text.ElideRight
              text: listRow.modelData.tile.title || listRow.modelData.tile.id
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
            }
          }

          MouseArea {
            id: listMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: gallery.selected = listRow.modelData.index
            onClicked: gallery.open(listRow.modelData.tile.id)
          }
        }
      }
    }
  }
}
