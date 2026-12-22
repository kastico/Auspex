import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

// Clipboard history: search, previews, copy back, pin, delete; history
// settings (auto-clear, retention, lock/sleep clearing, ignored apps); plus
// paste-as-plain and clean-URL actions when those Features are installed.
Item {
  id: page

  property string query: ""
  property bool settingsOpen: false
  property string ignoredText: ""
  property string trackingText: ""

  readonly property bool showPlain: Features.isInstalled("pastePlain")
  readonly property bool showClean: Features.isInstalled("urlCleaner")
  readonly property var entries: Clipboard.entries || []
  readonly property var settings: Clipboard.settings || ({})
  readonly property var filtered: {
    var q = page.query.trim().toLowerCase()
    var out = []
    for (var i = 0; i < page.entries.length; i++) {
      var entry = page.entries[i]
      var hay = String(entry.text || "") + " " + String(entry.file || "") + " " +
        (Array.isArray(entry.files) ? entry.files.join(" ") : "") + " " + String(entry.app || "")
      if (q === "" || hay.toLowerCase().indexOf(q) >= 0) out.push(entry)
    }
    return out
  }
  readonly property int contentHeight: Math.min(342, Math.max(64, cards.implicitHeight))

  implicitHeight: page.contentHeight

  readonly property var autoClearValues: [0, 5, 15, 60]
  readonly property var retentionValues: [0, 1, 7, 30, 90]

  function fmtAge(at) {
    var seconds = Math.max(0, Date.now() / 1000 - Number(at || 0))
    if (seconds < 60) return "just now"
    if (seconds < 3600) return Math.floor(seconds / 60) + "m ago"
    if (seconds < 86400) return Math.floor(seconds / 3600) + "h ago"
    return Math.floor(seconds / 86400) + "d ago"
  }

  function fmtAuto(value) {
    return value === 0 ? "off" : (value >= 60 ? (value / 60) + "h" : value + "m")
  }

  function fmtRetention(value) {
    return value === 0 ? "forever" : value + "d"
  }

  function cycleSetting(key, values, current) {
    var idx = values.indexOf(Number(current))
    var next = values[(idx + 1) % values.length]
    Clipboard.setSetting(key, next)
  }

  function entryTitle(entry) {
    if (entry.kind === "image") return "image · " + String(entry.file || "").split("/").pop()
    if (entry.kind === "file") {
      var names = []
      var files = Array.isArray(entry.files) ? entry.files : []
      for (var i = 0; i < files.length; i++) names.push(String(files[i]).split("/").pop())
      return names.length ? names.join(", ") : "file"
    }
    return String(entry.text || "").replace(/\n/g, " ")
  }

  onVisibleChanged: if (page.visible) Clipboard.refresh()
  onSettingsOpenChanged: {
    if (page.settingsOpen) {
      page.ignoredText = (page.settings.ignoredApps || []).join(", ")
      page.trackingText = (page.settings.trackingParams || []).join(", ")
    }
  }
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
          text: "CLIPBOARD · " + page.entries.length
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
            implicitHeight: 24
            label: "Plain Text"
            onClicked: Clipboard.makePlain()
          }

          HubButton {
            visible: Clipboard.backup
            implicitHeight: 24
            label: "Restore Rich"
            selected: true
            onClicked: Clipboard.restoreRich()
          }

          HubButton {
            visible: page.showClean
            implicitHeight: 24
            label: "Clean Link"
            onClicked: Clipboard.cleanNow()
          }

          HubButton {
            implicitHeight: 24
            label: "Clear"
            enabled: page.entries.length > 0
            onClicked: Clipboard.clear()
          }

          HubButton {
            implicitHeight: 24
            label: "⚙"
            selected: page.settingsOpen
            onClicked: page.settingsOpen = !page.settingsOpen
          }
        }
      }

      Rectangle {
        visible: page.settingsOpen
        width: parent.width
        height: visible ? settingsCol.implicitHeight + 16 : 0
        radius: 10
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          id: settingsCol
          x: 8
          y: 8
          width: parent.width - 16
          spacing: 6

          Row {
            spacing: 5

            HubButton {
              implicitHeight: 22
              label: "clear: " + page.fmtAuto(Number(page.settings.autoClearMinutes || 0))
              onClicked: page.cycleSetting("autoClearMinutes", page.autoClearValues,
                                           Number(page.settings.autoClearMinutes || 0))
            }

            HubButton {
              implicitHeight: 22
              label: "keep: " + page.fmtRetention(Number(page.settings.retentionDays || 0))
              onClicked: page.cycleSetting("retentionDays", page.retentionValues,
                                           Number(page.settings.retentionDays || 0))
            }

            HubButton {
              implicitHeight: 22
              label: "lock: " + (page.settings.clearOnLock !== false ? "on" : "off")
              selected: page.settings.clearOnLock !== false
              onClicked: Clipboard.setSetting("clearOnLock", page.settings.clearOnLock === false ? "on" : "off")
            }

            HubButton {
              implicitHeight: 22
              label: "sleep: " + (page.settings.clearOnSleep !== false ? "on" : "off")
              selected: page.settings.clearOnSleep !== false
              onClicked: Clipboard.setSetting("clearOnSleep", page.settings.clearOnSleep === false ? "on" : "off")
            }

            HubButton {
              implicitHeight: 22
              label: "images: " + (page.settings.imageHistory !== false ? "on" : "off")
              selected: page.settings.imageHistory !== false
              onClicked: Clipboard.setSetting("imageHistory", page.settings.imageHistory === false ? "on" : "off")
            }

            HubButton {
              implicitHeight: 22
              label: "clean: " + (page.settings.urlCleanerAuto !== false ? "auto" : "manual")
              selected: page.settings.urlCleanerAuto !== false
              onClicked: Clipboard.setSetting("urlCleanerAuto", page.settings.urlCleanerAuto === false ? "on" : "off")
            }
          }

          Row {
            spacing: 6

            Rectangle {
              width: parent.width - saveApps.width - 6
              height: 26
              radius: 8
              color: Config.color("islandBackground", "#0b0f12")
              border.width: 1
              border.color: Config.color("border", "#2a3035")

              TextInput {
                id: ignoredInput
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                verticalAlignment: TextInput.AlignVCenter
                text: page.ignoredText
                color: Config.color("foreground", "#e6dfd1")
                selectionColor: Config.color("accent", "#f04a32")
                selectedTextColor: Config.color("ink", "#0e1114")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
                clip: true
                onTextEdited: page.ignoredText = ignoredInput.text

                Text {
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  visible: ignoredInput.text === ""
                  text: "Ignored apps (comma separated)"
                  color: Config.color("muted", "#8b918f")
                  opacity: 0.7
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                }
              }
            }

            HubButton {
              id: saveApps
              implicitHeight: 22
              label: "Save Apps"
              onClicked: Clipboard.setSetting("ignoredApps", page.ignoredText)
            }
          }

          Row {
            spacing: 6

            Rectangle {
              width: parent.width - saveTracking.width - 6
              height: 26
              radius: 8
              color: Config.color("islandBackground", "#0b0f12")
              border.width: 1
              border.color: Config.color("border", "#2a3035")

              TextInput {
                id: trackingInput
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 6
                verticalAlignment: TextInput.AlignVCenter
                text: page.trackingText
                color: Config.color("foreground", "#e6dfd1")
                selectionColor: Config.color("accent", "#f04a32")
                selectedTextColor: Config.color("ink", "#0e1114")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
                clip: true
                onTextEdited: page.trackingText = trackingInput.text

                Text {
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  visible: trackingInput.text === ""
                  text: "Tracking params (comma separated)"
                  color: Config.color("muted", "#8b918f")
                  opacity: 0.7
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                }
              }
            }

            HubButton {
              id: saveTracking
              implicitHeight: 22
              label: "Save Params"
              onClicked: Clipboard.setSetting("trackingParams", page.trackingText)
            }
          }

          Text {
            width: parent.width
            wrapMode: Text.WordWrap
            text: "pinned entries are always kept · lock/sleep also clears the system clipboard"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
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
            text: "Search clipboard history"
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
            text: page.query.trim() === "" ? "No clipboard history yet" : "No matches"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 12
          }

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: page.query.trim() === "" ? "text, images and files you copy show up here" : "try another search"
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
          height: 54
          radius: 10
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: clipRow.modelData.pinned
            ? Config.color("islandHairlineStrong", "#4df04a32")
            : Config.color("islandHairline", "#26f04a32")

          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Clipboard.copyEntry(clipRow.modelData.id)
          }

          Item {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8

            Rectangle {
              id: preview
              x: 0
              anchors.verticalCenter: parent.verticalCenter
              width: 42
              height: 38
              radius: 8
              color: Config.color("islandTile", "#0dffffff")
              clip: true

              Image {
                visible: clipRow.modelData.kind === "image"
                anchors.fill: parent
                anchors.margins: 2
                source: clipRow.modelData.kind === "image" && clipRow.modelData.file
                  ? "file://" + String(clipRow.modelData.file).split("/").map(function(p) { return encodeURIComponent(p) }).join("/")
                  : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
              }

              Text {
                visible: clipRow.modelData.kind !== "image"
                anchors.centerIn: parent
                text: clipRow.modelData.kind === "file" ? "▤" : "T"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 13
                font.bold: true
              }
            }

            Column {
              anchors.left: preview.right
              anchors.leftMargin: 9
              anchors.right: rowButtons.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              spacing: 2

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: page.entryTitle(clipRow.modelData)
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: page.fmtAge(clipRow.modelData.at)
                  + (clipRow.modelData.pinned ? " · pinned" : "")
                  + (clipRow.modelData.app ? " · " + clipRow.modelData.app : "")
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
                implicitHeight: 24
                label: clipRow.modelData.pinned ? "pinned" : "pin"
                selected: clipRow.modelData.pinned
                onClicked: Clipboard.pin(clipRow.modelData.id)
              }

              HubButton {
                implicitHeight: 24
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
