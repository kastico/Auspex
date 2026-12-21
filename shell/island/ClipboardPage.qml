import QtQuick
import QtQuick.Layouts
import ".."

// Clipboard history: search, copy back, pin, delete; plus the paste-as-plain
// and clean-URL actions when those Features are installed.
Item {
  id: page

  property string query: ""
  readonly property bool showPlain: Features.isInstalled("pastePlain")
  readonly property bool showClean: Features.isInstalled("urlCleaner")
  readonly property var entries: Clipboard.entries || []
  readonly property var filtered: {
    var q = page.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < page.entries.length; i++) {
      if (q === "" || String(page.entries[i].text).toLowerCase().indexOf(q) >= 0) out.push(page.entries[i])
    }
    return out
  }
  readonly property int contentHeight: {
    var block = page.filtered.length === 0 ? 96 : page.filtered.length * 48 + Math.max(0, page.filtered.length - 1) * 6
    return Math.min(342, Math.max(64, 70 + block))
  }

  implicitHeight: page.contentHeight

  function fmtAge(at) {
    var seconds = Math.max(0, Date.now() / 1000 - Number(at || 0))
    if (seconds < 60) return "just now"
    if (seconds < 3600) return Math.floor(seconds / 60) + "m ago"
    if (seconds < 86400) return Math.floor(seconds / 3600) + "h ago"
    return Math.floor(seconds / 86400) + "d ago"
  }

  onVisibleChanged: if (page.visible) Clipboard.refresh()
  Component.onCompleted: Clipboard.refresh()

  Flickable {
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: cards.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: cards
      width: parent.width
      spacing: 6

      Item {
        width: parent.width
        height: 28

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "history · " + page.entries.length
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          HubButton {
            visible: page.showPlain
            label: "plain text"
            onClicked: Clipboard.makePlain()
          }

          HubButton {
            visible: page.showClean
            label: "clean link"
            onClicked: Clipboard.cleanNow()
          }

          HubButton {
            label: "clear"
            enabled: page.entries.length > 0
            onClicked: Clipboard.clear()
          }
        }
      }

      Rectangle {
        width: parent.width
        height: 30
        radius: 9
        color: Config.color("surface", "#171d21")
        border.width: 1
        border.color: Config.color("border", "#2a3035")

        Text {
          id: searchGlyph
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: "󰍉"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }

        TextInput {
          id: searchInput
          anchors.left: searchGlyph.right
          anchors.leftMargin: 7
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          selectedTextColor: Config.color("ink", "#0e1114")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          clip: true
          onTextEdited: page.query = searchInput.text

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: searchInput.text === ""
            text: "search clipboard history"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      RowLayout {
        visible: page.filtered.length === 0
        width: parent.width
        height: 96
        spacing: 14

        Rectangle {
          Layout.preferredWidth: 44
          Layout.preferredHeight: 44
          radius: 14
          color: Config.color("islandTile", "#0dffffff")

          Text {
            anchors.centerIn: parent
            text: "▣"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 18
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 4

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.query.trim() === "" ? "no clipboard history yet" : "no matches"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.query.trim() === "" ? "text you copy shows up here" : "try another search"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }

      Repeater {
        model: page.filtered

        Rectangle {
          id: clipRow
          required property var modelData
          width: cards.width
          height: 48
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: clipRow.modelData.pinned
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Clipboard.copy(clipRow.modelData.text)
          }

          Item {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8

            Column {
              anchors.left: parent.left
              anchors.right: rowButtons.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: String(clipRow.modelData.text).replace(/\n/g, " ")
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: page.fmtAge(clipRow.modelData.at) + (clipRow.modelData.pinned ? " · pinned" : "")
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 8
              }
            }

            Row {
              id: rowButtons
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              HubButton {
                label: clipRow.modelData.pinned ? "pinned" : "pin"
                selected: clipRow.modelData.pinned
                onClicked: Clipboard.pin(clipRow.modelData.id)
              }

              HubButton {
                label: "×"
                onClicked: Clipboard.remove(clipRow.modelData.id)
              }
            }
          }
        }
      }
    }
  }
}
