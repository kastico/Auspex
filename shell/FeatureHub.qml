import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "island"

// The Feature hub. Layout follows the reference app: search in a left
// sidebar, a 760px content column with Features/Access tabs, a summary card
// with Install all / Uninstall all, preset cards, and one group card per
// Feature group whose rows carry an Install or Uninstall button. All colours
// and type come from Auspex tokens.
Item {
  id: hub

  property var ui
  property string requestedSpecial: ""
  property string special: ""
  property string groupId: Features.groups.length ? String(Features.groups[0].id) : ""
  property string tab: "features"
  property string query: ""
  property bool hideUnavailable: true
  readonly property bool firstRun: Features.stateText === ""
  property var caps: []
  property var capFeatures: []
  property var featureMissing: ({})
  property var shortcuts: []
  property bool shortcutHyprland: false
  property bool shortcutAutostart: false
  property bool shortcutMouseDrag: true
  property bool shortcutIncluded: false
  property string shortcutFile: ""

  readonly property int sidebarWidth: 248
  readonly property int contentMaxWidth: 760
  readonly property int pad: 22

  readonly property int stateTick: Features.revision
  readonly property int totalCount: {
    var tick = hub.stateTick
    return Features.features.length
  }
  readonly property int installedCount: {
    var tick = hub.stateTick
    var n = 0
    for (var i = 0; i < Features.features.length; i++) {
      if (Features.isInstalled(Features.features[i].id)) n++
    }
    return n
  }
  readonly property var installedFeatures: {
    var tick = hub.stateTick
    var out = []
    for (var i = 0; i < Features.features.length; i++) {
      if (Features.isInstalled(Features.features[i].id)) out.push(Features.features[i])
    }
    return out
  }
  readonly property var filteredCaps: {
    var q = hub.query.trim().toLowerCase()
    if (q === "") return hub.caps
    var out = []
    for (var i = 0; i < hub.caps.length; i++) {
      var item = hub.caps[i]
      var hay = String(item.title || "") + " " + String(item.detail || "") + " " + String(item.fix || "")
      if (hay.toLowerCase().indexOf(q) >= 0) out.push(item)
    }
    return out
  }
  readonly property var filteredShortcuts: {
    var q = hub.query.trim().toLowerCase()
    if (q === "") return hub.shortcuts
    var out = []
    for (var i = 0; i < hub.shortcuts.length; i++) {
      var item = hub.shortcuts[i]
      var hay = String(item.title || "") + " " + String(item.command || "") + " " + String(item.binding || "")
      if (hay.toLowerCase().indexOf(q) >= 0) out.push(item)
    }
    return out
  }
  readonly property var visibleGroups: {
    var tick = hub.stateTick
    var q = hub.query.toLowerCase()
    var out = []
    for (var i = 0; i < Features.groups.length; i++) {
      var group = Features.groups[i]
      if (q === "" && String(group.id) !== hub.groupId) continue
      var all = Features.featuresInGroup(group.id)
      var list = []
      for (var j = 0; j < all.length; j++) {
        if (hub.hideUnavailable && hub.missingFor(all[j].id).length > 0) continue
        if (q === "" || hub.matches(all[j])) list.push(all[j])
      }
      if (list.length) out.push({ id: group.id, title: group.title, glyph: group.glyph, features: list })
    }
    return out
  }

  function matches(item) {
    var haystack = String(item.title || "") + " " + String(item.summary || "") + " " + String(item.chip || "")
    return haystack.toLowerCase().indexOf(hub.query.toLowerCase()) >= 0
  }

  function installedIn(list) {
    var tick = hub.stateTick
    var n = 0
    for (var i = 0; i < list.length; i++) {
      if (Features.isInstalled(list[i].id)) n++
    }
    return n
  }

  function keyName(key, text) {
    if (key >= Qt.Key_A && key <= Qt.Key_Z) return String.fromCharCode(key)
    if (key >= Qt.Key_0 && key <= Qt.Key_9) return String.fromCharCode(key)
    if (key >= Qt.Key_F1 && key <= Qt.Key_F12) return "F" + (key - Qt.Key_F1 + 1)
    var map = {
      "^": null
    }
    switch (key) {
    case Qt.Key_Space: return "SPACE"
    case Qt.Key_Return: case Qt.Key_Enter: return "RETURN"
    case Qt.Key_Escape: return "ESCAPE"
    case Qt.Key_Tab: return "TAB"
    case Qt.Key_Backspace: return "BACKSPACE"
    case Qt.Key_Delete: return "DELETE"
    case Qt.Key_Left: return "LEFT"
    case Qt.Key_Right: return "RIGHT"
    case Qt.Key_Up: return "UP"
    case Qt.Key_Down: return "DOWN"
    case Qt.Key_Print: return "PRINT"
    case Qt.Key_Home: return "HOME"
    case Qt.Key_End: return "END"
    case Qt.Key_PageUp: return "PAGE_UP"
    case Qt.Key_PageDown: return "PAGE_DOWN"
    }
    if (text && String(text).trim().length === 1) return String(text).trim().toUpperCase()
    return ""
  }

  function conflictCount(binding) {
    var value = String(binding || "").trim().toLowerCase()
    if (value === "") return 0
    var count = 0
    for (var i = 0; i < hub.shortcuts.length; i++) {
      if (String(hub.shortcuts[i].binding || "").trim().toLowerCase() === value) count += 1
    }
    return count
  }

  function pickGroup(id) {
    hub.groupId = String(id)
    hub.query = ""
  }

  function refreshAccess() {
    if (!accessProc.running) accessProc.running = true
  }

  function refreshShortcuts() {
    if (!shortcutsProc.running) shortcutsProc.running = true
  }

  function applyShortcutsData(data) {
    if (!data || typeof data !== "object") return
    hub.shortcuts = Array.isArray(data.actions) ? data.actions : []
    hub.shortcutHyprland = !!data.hyprland
    hub.shortcutAutostart = !!data.autostart
    hub.shortcutMouseDrag = data.mouseDrag !== false
    hub.shortcutIncluded = !!data.included
    hub.shortcutFile = String(data.file || "")
  }

  function setShortcut(id, binding) {
    if (shortcutsProc.running) return
    var command = [Config.platformDir + "/shortcuts", "set", String(id)]
    var value = String(binding || "").trim()
    if (value !== "") command.push(value)
    shortcutsProc.command = command
    shortcutsProc.running = true
  }

  function toggleAutostart() {
    if (shortcutsProc.running) return
    shortcutsProc.command = [Config.platformDir + "/shortcuts", "autostart", hub.shortcutAutostart ? "off" : "on"]
    shortcutsProc.running = true
  }

  function resetShortcuts() {
    if (shortcutsProc.running) return
    shortcutsProc.command = [Config.platformDir + "/shortcuts", "reset"]
    shortcutsProc.running = true
  }

  function toggleMouseDrag() {
    if (shortcutsProc.running) return
    shortcutsProc.command = [Config.platformDir + "/shortcuts", "mouse-drag",
                             hub.shortcutMouseDrag ? "off" : "on"]
    shortcutsProc.running = true
  }

  function applyShortcuts() {
    if (shortcutsProc.running) return
    shortcutsProc.command = [Config.platformDir + "/shortcuts", "apply"]
    shortcutsProc.running = true
  }

  onRequestedSpecialChanged: if (hub.requestedSpecial !== hub.special) hub.special = hub.requestedSpecial
  onSpecialChanged: if (hub.ui && hub.requestedSpecial !== hub.special) hub.ui.settingsSection = hub.special

  onTabChanged: {
    if (hub.tab === "access") hub.refreshAccess()
    else if (hub.tab === "shortcuts") hub.refreshShortcuts()
  }

  function missingFor(id) {
    var list = hub.featureMissing[String(id)]
    return Array.isArray(list) ? list : []
  }

  Component.onCompleted: {
    if (hub.requestedSpecial !== "") hub.special = hub.requestedSpecial
    hub.refreshAccess()
    if (hub.tab === "shortcuts") hub.refreshShortcuts()
  }

  property Process accessProc: Process {
    command: [Config.platformDir + "/access", "report"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          hub.caps = Array.isArray(data.capabilities) ? data.capabilities : []
          hub.capFeatures = Array.isArray(data.features) ? data.features : []
          var map = {}
          var list = Array.isArray(data.allFeatures) ? data.allFeatures : []
          for (var i = 0; i < list.length; i++) {
            if (Array.isArray(list[i].missing) && list[i].missing.length) map[String(list[i].id)] = list[i].missing
          }
          hub.featureMissing = map
        } catch (e) {}
      }
    }
  }

  property Process shortcutsProc: Process {
    command: [Config.platformDir + "/shortcuts", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          hub.applyShortcutsData(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  Connections {
    target: Features
    function onRevisionChanged() {
      var known = false
      for (var i = 0; i < Features.groups.length; i++) {
        if (String(Features.groups[i].id) === hub.groupId) known = true
      }
      if (!known) hub.groupId = Features.groups.length ? String(Features.groups[0].id) : ""
    }
  }

  // ----- Sidebar: search and Feature groups -----
  Rectangle {
    id: sidebar
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: hub.sidebarWidth
    color: Config.color("surface", "#2c2c2e")

    Rectangle {
      anchors.right: parent.right
      width: 1
      height: parent.height
      color: Config.color("islandHairline", "#1fffffff")
    }

    Column {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.leftMargin: 14
      anchors.rightMargin: 14
      anchors.topMargin: 16
      spacing: 0

      Rectangle {
        width: parent.width
        height: 30
        radius: 7
        color: Config.color("background", "#1c1c1e")
        border.width: 1
        border.color: Config.color("border", "#3a3a3c")

        Text {
          id: searchGlyph
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: "󰍉"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 12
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
          onTextChanged: {
            hub.query = searchInput.text
            if (searchInput.text !== "" && hub.special !== "") {
              hub.special = ""
              hub.tab = "features"
            }
          }

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: searchInput.text === ""
            text: "Search settings"
            color: Config.color("muted", "#8b918f")
            font.family: searchInput.font.family
            font.pixelSize: searchInput.font.pixelSize
          }
        }
      }

      Item { width: 1; height: 14 }

      Text {
        text: "Essentials"
        leftPadding: 4
        bottomPadding: 5
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 9
        font.weight: Font.DemiBold
      }

      Repeater {
        model: [
          { id: "island", title: "Dynamic Island", glyph: "▣" },
          { id: "mixer", title: "Volume mixer", glyph: "󰕾" }
        ]

        Rectangle {
          id: specialRow
          required property var modelData
          readonly property bool current: hub.special === String(modelData.id)
          width: parent.width
          height: 32
          radius: 7
          color: specialRow.current
            ? Config.color("accent", "#4c8dff")
            : (specialMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
          Behavior on color { ColorAnimation { duration: 120 } }

          Text {
            id: specialGlyph
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            horizontalAlignment: Text.AlignHCenter
            text: specialRow.modelData.glyph
            color: specialRow.current ? "#ffffff" : Config.color("accent", "#4c8dff")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 13
          }

          Text {
            anchors.left: specialGlyph.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: specialRow.modelData.title
            color: specialRow.current ? "#ffffff" : Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          MouseArea {
            id: specialMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              hub.query = ""
              searchInput.text = ""
              hub.special = String(specialRow.modelData.id)
            }
          }
        }
      }

      Item { width: 1; height: 12 }

      Text {
        text: "Features"
        leftPadding: 4
        bottomPadding: 5
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 9
        font.weight: Font.DemiBold
      }

      Repeater {
        model: Features.groups

        Rectangle {
          id: groupRow
          required property var modelData
          readonly property bool current: String(modelData.id) === hub.groupId && hub.query === "" && hub.special === ""
          width: parent.width
          height: 32
          radius: 7
          color: groupRow.current
            ? Config.color("accent", "#4c8dff")
            : (groupMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
          Behavior on color { ColorAnimation { duration: 120 } }

          Text {
            id: groupGlyph
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            horizontalAlignment: Text.AlignHCenter
            text: groupRow.modelData.glyph || "◆"
            color: groupRow.current ? "#ffffff" : Config.color("accent", "#4c8dff")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 13
          }

          Text {
            anchors.left: groupGlyph.right
            anchors.leftMargin: 8
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: groupRow.modelData.title
            elide: Text.ElideRight
            color: groupRow.current ? "#ffffff" : Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 11
          }

          MouseArea {
            id: groupMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              hub.special = ""
              hub.pickGroup(groupRow.modelData.id)
            }
          }
        }
      }
    }
  }

  // ----- Main pane -----
  Flickable {
    id: flick
    visible: hub.special === ""
    anchors.left: sidebar.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    clip: true
    contentWidth: width
    contentHeight: content.implicitHeight + hub.pad * 2
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: content
      x: Math.round((flick.width - width) / 2)
      y: hub.pad
      width: Math.min(hub.contentMaxWidth, flick.width - hub.pad * 2)
      spacing: 16

      // Page title and intro
      Column {
        width: parent.width
        spacing: 4

        Text {
          text: hub.tab === "features" ? "Features" : (hub.tab === "access" ? "Access" : "Shortcuts")
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 18
          font.bold: true
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: hub.tab === "features"
            ? "Install only what you use. Whatever you uninstall disappears from the whole app and stops loading."
            : (hub.tab === "access"
              ? "What the installed features need from the system; missing capabilities show the fix."
              : "Shortcuts apply live in Hyprland and are written to hyprland-binds.lua for persistence.")
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }
      }

      // Segmented tabs
      Rectangle {
        width: parent.width
        height: 26
        radius: 8
        color: Config.color("surface", "#2c2c2e")

        Row {
          id: tabRow
          anchors.fill: parent
          anchors.margins: 2
          spacing: 2

          Repeater {
            model: [
              { id: "features", title: "Features" },
              { id: "access", title: "Permissions" },
              { id: "shortcuts", title: "Shortcuts" }
            ]

            Rectangle {
              id: tabItem
              required property var modelData
              readonly property bool active: hub.tab === tabItem.modelData.id
              width: (tabRow.width - 4) / 3
              height: parent.height
              radius: 6
              color: tabItem.active
                ? Config.color("buttonHover", "#48484a")
                : (tabMouse.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent")
              Behavior on color { ColorAnimation { duration: 120 } }

              Text {
                anchors.centerIn: parent
                text: tabItem.modelData.title
                color: tabItem.active
                  ? Config.color("foreground", "#f5f5f7")
                  : Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: tabItem.active ? Font.DemiBold : Font.Normal
              }

              MouseArea {
                id: tabMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: hub.tab = tabItem.modelData.id
              }
            }
          }
        }
      }

      // ----- Features tab -----
      Column {
        id: featuresTab
        visible: hub.tab === "features"
        width: parent.width
        spacing: 14

        // First-run welcome
        Rectangle {
          visible: hub.firstRun && hub.query === ""
          width: featuresTab.width
          height: welcomeCol.implicitHeight + 24
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("islandHairlineStrong", "#4df04a32")

          Column {
            id: welcomeCol
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 8

            Text {
              text: "Welcome to Auspex"
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 13
              font.bold: true
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "Every Feature is installable and removable in one click. Pick a starting preset below, or install only the recommended set and add more later. The Access tab shows anything the system still needs."
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
            }

            Row {
              spacing: 6

              HubButton {
                label: "Recommended"
                selected: true
                onClicked: Features.installRecommended()
              }

              HubButton {
                label: "Essentials"
                onClicked: Features.applyPreset("essentials")
              }

              HubButton {
                label: "Tools"
                onClicked: Features.applyPreset("tools")
              }
            }
          }
        }

        // Summary: tally, bulk actions and share bar
        Rectangle {
          visible: hub.query === ""
          width: featuresTab.width
          height: summaryCol.implicitHeight + 24
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          Column {
            id: summaryCol
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 10

            RowLayout {
              width: parent.width
              spacing: 8

              Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                elide: Text.ElideRight
                text: hub.installedCount + " of " + hub.totalCount + " features installed"
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
                font.bold: true
              }

              HubButton {
                Layout.alignment: Qt.AlignVCenter
                label: "Install Recommended"
                enabled: hub.installedCount < hub.totalCount
                onClicked: Features.run(["all", "on"])
              }

              HubButton {
                Layout.alignment: Qt.AlignVCenter
                label: "Uninstall All"
                enabled: hub.installedCount > 0
                onClicked: Features.run(["all", "off"])
              }
            }

            Rectangle {
              width: parent.width
              height: 6
              radius: 3
              color: Config.color("border", "#2a3035")

              Rectangle {
                width: hub.totalCount > 0
                  ? parent.width * hub.installedCount / hub.totalCount
                  : 0
                height: parent.height
                radius: 3
                color: Config.color("accent", "#f04a32")
                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
              }
            }
          }
        }

        // Presets
        Rectangle {
          visible: hub.query === ""
          width: featuresTab.width
          height: presetsCol.implicitHeight + 24
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          Column {
            id: presetsCol
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 10

            RowLayout {
              width: parent.width
              spacing: 8

              Text {
                Layout.fillWidth: true
                text: "Start with a preset"
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
                font.bold: true
              }

              HubButton {
                label: hub.hideUnavailable ? "Hide Unavailable" : "Show Unavailable"
                onClicked: hub.hideUnavailable = !hub.hideUnavailable
              }
            }

            Flow {
              width: parent.width
              spacing: 10

              Repeater {
                model: Features.presets

                Rectangle {
                  id: presetCard
                  required property var modelData
                  width: (parent.width - 20) / 3
                  height: 102
                  radius: 12
                  color: Config.color("islandSurface", "#14ffffff")
                  border.width: 1
                  border.color: Config.color("islandHairline", "#1fffffff")

                  Item {
                    x: 10
                    y: 10
                    width: parent.width - 20
                    height: 26

                    Rectangle {
                      id: presetIcon
                      width: 26
                      height: 26
                      radius: 8
                      color: Config.color("selectedFill", "#264c8dff")

                      Text {
                        anchors.centerIn: parent
                        text: presetCard.modelData.glyph || "◆"
                        color: Config.color("accent", "#4c8dff")
                        font.family: Config.value(Config.font, "family", "Noto Sans")
                        font.pixelSize: 13
                      }
                    }

                    Text {
                      anchors.left: presetIcon.right
                      anchors.leftMargin: 8
                      anchors.right: parent.right
                      anchors.verticalCenter: parent.verticalCenter
                      elide: Text.ElideRight
                      text: presetCard.modelData.title
                      color: Config.color("foreground", "#f5f5f7")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 11
                      font.weight: Font.DemiBold
                    }
                  }

                  Text {
                    x: 10
                    y: 40
                    width: parent.width - 20
                    height: 26
                    elide: Text.ElideRight
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    text: presetCard.modelData.summary || ""
                    color: Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 8
                  }

                  HubButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 10
                    implicitHeight: 22
                    label: "Apply"
                    onClicked: Features.applyPreset(String(presetCard.modelData.id))
                  }
                }
              }
            }

            Text {
              width: parent.width
              wrapMode: Text.WordWrap
              text: "One click sets the suite up for how you work. Everything else stays one click away."
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }
          }
        }

        // Feature groups
        Repeater {
          model: hub.visibleGroups

          Rectangle {
            id: groupCard
            required property var modelData
            width: featuresTab.width
            height: groupCol.implicitHeight
            radius: 14
            color: Config.color("surface", "#171d21")
            border.width: 1
            border.color: Config.color("border", "#2a3035")
            clip: true

            Column {
              id: groupCol
              width: parent.width

              Item {
                width: parent.width
                height: 46

                RowLayout {
                  anchors.fill: parent
                  anchors.leftMargin: 14
                  anchors.rightMargin: 14
                  spacing: 10

                  Rectangle {
                    Layout.preferredWidth: 26
                    Layout.preferredHeight: 26
                    radius: 7
                    color: Config.color("selectedFill", "#26f04a32")

                    Text {
                      anchors.centerIn: parent
                      text: groupCard.modelData.glyph || "◆"
                      color: Config.color("accent", "#f04a32")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 12
                    }
                  }

                  Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: groupCard.modelData.title
                    color: Config.color("foreground", "#e6dfd1")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 12
                    font.bold: true
                  }

                  Text {
                    text: hub.installedIn(groupCard.modelData.features)
                      + " of " + groupCard.modelData.features.length
                    color: Config.color("muted", "#8b918f")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 9
                  }
                }
              }

              Repeater {
                model: groupCard.modelData.features

                Item {
                  id: featureRow
                  required property var modelData
                  required property int index
                  readonly property bool installed: {
                    var tick = hub.stateTick
                    return Features.isInstalled(featureRow.modelData.id)
                  }
                  width: groupCol.width
                  height: 58 + (hub.missingFor(featureRow.modelData.id).length > 0 ? 14 : 0)

                  HoverHandler { id: rowHover }

                  Rectangle {
                    anchors.fill: parent
                    anchors.margins: 4
                    radius: 10
                    color: rowHover.hovered
                      ? Config.color("hoverFill", "#14e6dfd1")
                      : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                  }

                  Rectangle {
                    id: rowIcon
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 9
                    color: Config.color("background", "#1c1c1e")

                    Text {
                      anchors.centerIn: parent
                      text: featureRow.modelData.glyph || "◆"
                      color: Config.color("accent", "#4c8dff")
                      font.family: Config.value(Config.font, "family", "Noto Sans")
                      font.pixelSize: 14
                    }
                  }

                  Column {
                    anchors.left: rowIcon.right
                    anchors.leftMargin: 12
                    anchors.right: installToggle.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Item {
                      width: parent.width
                      height: 20

                      Text {
                        id: rowTitle
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - chip.width - 7)
                        text: featureRow.modelData.title
                        color: featureRow.installed
                          ? Config.color("foreground", "#e6dfd1")
                          : Config.color("muted", "#8b918f")
                        font.family: Config.value(Config.font, "family", "monospace")
                        font.pixelSize: 11
                        font.bold: true
                      }

                      Rectangle {
                        id: chip
                        visible: String(featureRow.modelData.chip || "") !== ""
                        anchors.left: rowTitle.right
                        anchors.leftMargin: 7
                        anchors.verticalCenter: parent.verticalCenter
                        width: chipLabel.implicitWidth + 12
                        height: 17
                        radius: 8
                        color: Config.color("islandSurface", "#12e6dfd1")
                        border.width: 1
                        border.color: Config.color("border", "#2a3035")

                        Text {
                          id: chipLabel
                          anchors.centerIn: parent
                          text: String(featureRow.modelData.chip || "").toUpperCase()
                          color: Config.color("muted", "#8b918f")
                          font.family: Config.value(Config.font, "family", "monospace")
                          font.pixelSize: 8
                        }
                      }
                    }

                    Text {
                      width: parent.width
                      elide: Text.ElideRight
                      text: featureRow.modelData.summary || ""
                      color: Config.color("muted", "#8b918f")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 10
                    }

                    Text {
                      width: parent.width
                      visible: hub.missingFor(featureRow.modelData.id).length > 0
                      elide: Text.ElideRight
                      text: "Needs: " + hub.missingFor(featureRow.modelData.id).join(" · ")
                      color: Config.color("accent", "#f04a32")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 9
                    }
                  }

                  IslandToggle {
                    id: installToggle
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    checked: featureRow.installed
                    onToggled: Features.setInstalled(featureRow.modelData.id, !featureRow.installed)
                  }

                  Rectangle {
                    visible: featureRow.index < groupCard.modelData.features.length - 1
                    anchors.bottom: parent.bottom
                    x: 14
                    width: parent.width - 28
                    height: 1
                    color: Config.color("border", "#2a3035")
                  }
                }
              }
            }
          }
        }

        Text {
          visible: hub.visibleGroups.length === 0
          width: featuresTab.width
          horizontalAlignment: Text.AlignHCenter
          topPadding: 30
          bottomPadding: 30
          text: "No features match \"" + hub.query + "\""
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }
      }

      // ----- Access tab -----
      Column {
        visible: hub.tab === "access"
        width: parent.width
        spacing: 12

        RowLayout {
          width: parent.width
          spacing: 8

          Text {
            Layout.fillWidth: true
            text: "CAPABILITIES · " + hub.caps.length
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          HubButton {
            label: "Re-check"
            onClicked: hub.refreshAccess()
          }
        }

        Repeater {
          model: hub.filteredCaps

          Rectangle {
            id: capCard
            required property var modelData
            readonly property bool fixShown: !capCard.modelData.available
              && String(capCard.modelData.fix || "") !== ""
            width: parent.width
            height: capRow.implicitHeight + 20
            radius: 12
            color: Config.color("surface", "#171d21")
            border.width: 1
            border.color: capCard.modelData.available
              ? Config.color("border", "#2a3035")
              : Config.color("islandHairlineStrong", "#4df04a32")

            Column {
              id: capRow
              x: 12
              y: 10
              width: parent.width - 24
              spacing: 3

              Row {
                spacing: 8

                Text {
                  text: capCard.modelData.available ? "●" : "○"
                  color: capCard.modelData.available
                    ? Config.color("success", "#56b7a5")
                    : Config.color("accent", "#f04a32")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                }

                Text {
                  text: capCard.modelData.title
                  color: Config.color("foreground", "#e6dfd1")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 11
                  font.bold: true
                }
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: capCard.modelData.detail || ""
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }

              Text {
                visible: capCard.fixShown
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Fix: " + (capCard.modelData.fix || "")
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }
          }
        }

        Text {
          width: parent.width
          text: "INSTALLED FEATURES AND WHAT THEY NEED"
          topPadding: 10
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Rectangle {
          visible: hub.capFeatures.length > 0
          width: parent.width
          height: needsCol.implicitHeight
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")
          clip: true

          Column {
            id: needsCol
            width: parent.width

            Repeater {
              model: hub.capFeatures

              Item {
                id: needRow
                required property var modelData
                required property int index
                width: needsCol.width
                height: 54

                Column {
                  anchors.left: parent.left
                  anchors.leftMargin: 14
                  anchors.right: parent.right
                  anchors.rightMargin: 14
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 2

                  Text {
                    text: needRow.modelData.title
                    color: Config.color("foreground", "#e6dfd1")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 11
                    font.bold: true
                  }

                  Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: {
                      var list = needRow.modelData.capabilities || []
                      var parts = []
                      for (var i = 0; i < list.length; i++) {
                        parts.push((list[i].ok ? "" : "missing ") + list[i].title)
                      }
                      return parts.join(" · ")
                    }
                    color: Config.color("muted", "#8b918f")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 9
                  }
                }

                Rectangle {
                  visible: needRow.index < hub.capFeatures.length - 1
                  anchors.bottom: parent.bottom
                  x: 14
                  width: parent.width - 28
                  height: 1
                  color: Config.color("border", "#2a3035")
                }
              }
            }
          }
        }

        Text {
          visible: hub.capFeatures.length === 0
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          topPadding: 16
          text: "No installed features need extra capabilities."
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }
      }

      // ----- Shortcuts tab -----
      Column {
        visible: hub.tab === "shortcuts"
        width: parent.width
        spacing: 12

        RowLayout {
          width: parent.width
          spacing: 8

          Text {
            Layout.fillWidth: true
            text: "SHORTCUTS" + (hub.shortcutHyprland ? " · HYPRLAND" : " · BIND MANUALLY")
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          HubButton {
            label: hub.shortcutMouseDrag ? "SUPER+Drag: On" : "SUPER+Drag: Off"
            selected: hub.shortcutMouseDrag
            onClicked: hub.toggleMouseDrag()
          }

          HubButton {
            label: hub.shortcutAutostart ? "Autostart: On" : "Autostart: Off"
            selected: hub.shortcutAutostart
            onClicked: hub.toggleAutostart()
          }

          HubButton {
            label: "Apply"
            onClicked: hub.applyShortcuts()
          }

          HubButton {
            label: "Reset"
            onClicked: hub.resetShortcuts()
          }
        }

        Rectangle {
          width: parent.width
          height: shortCol.implicitHeight
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")
          clip: true

          Column {
            id: shortCol
            width: parent.width

            Repeater {
              model: hub.filteredShortcuts

              Item {
                id: shortRow
                required property var modelData
                required property int index
                readonly property bool duplicate: hub.conflictCount(shortRow.modelData.binding) > 1
                width: shortCol.width
                height: 58

                Column {
                  anchors.left: parent.left
                  anchors.leftMargin: 14
                  anchors.right: keyBox.left
                  anchors.rightMargin: 12
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 2

                  Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: shortRow.modelData.title
                    color: Config.color("foreground", "#e6dfd1")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 11
                    font.bold: true
                  }

                  Text {
                    width: parent.width
                    elide: Text.ElideMiddle
                    text: (shortRow.duplicate ? "duplicate · " : "") + shortRow.modelData.command
                    color: shortRow.duplicate
                      ? Config.color("accent", "#f04a32")
                      : Config.color("muted", "#8b918f")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 8
                  }
                }

                Rectangle {
                  id: keyBox
                  anchors.right: parent.right
                  anchors.rightMargin: 14
                  anchors.verticalCenter: parent.verticalCenter
                  width: 200
                  height: 28
                  radius: 8
                  color: Config.color("islandBackground", "#0b0f12")
                  border.width: 1
                  border.color: Config.color("border", "#2a3035")

                  TextInput {
                    id: shortcutInput
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    text: shortRow.modelData.binding
                    color: Config.color("foreground", "#e6dfd1")
                    selectionColor: Config.color("accent", "#f04a32")
                    selectedTextColor: Config.color("ink", "#0e1114")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 9
                    clip: true
                    onEditingFinished: hub.setShortcut(shortRow.modelData.id, text)
                    Keys.onPressed: function(event) {
                      event.accepted = true
                      if (event.isAutoRepeat) return
                      if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete
                          || event.key === Qt.Key_Escape) {
                        shortcutInput.text = ""
                        if (event.key !== Qt.Key_Escape) hub.setShortcut(shortRow.modelData.id, "")
                        return
                      }
                      if (event.key === Qt.Key_Control || event.key === Qt.Key_Shift
                          || event.key === Qt.Key_Alt || event.key === Qt.Key_Meta) return
                      var parts = []
                      if (event.modifiers & Qt.ControlModifier) parts.push("CTRL")
                      if (event.modifiers & Qt.ShiftModifier) parts.push("SHIFT")
                      if (event.modifiers & Qt.AltModifier) parts.push("ALT")
                      if (event.modifiers & Qt.MetaModifier) parts.push("SUPER")
                      var name = hub.keyName(event.key, event.text)
                      if (name === "") return
                      parts.push(name)
                      shortcutInput.text = parts.join(" + ")
                      hub.setShortcut(shortRow.modelData.id, shortcutInput.text)
                    }
                  }
                }

                Rectangle {
                  visible: shortRow.index < hub.shortcuts.length - 1
                  anchors.bottom: parent.bottom
                  x: 14
                  width: parent.width - 28
                  height: 1
                  color: Config.color("border", "#2a3035")
                }
              }
            }
          }
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: hub.shortcutHyprland
            ? "Type a binding like SUPER + SHIFT + I and press Enter to apply it live. Written to "
              + hub.shortcutFile + (hub.shortcutIncluded
                ? " (included from hyprland.lua)."
                : ". Add  dofile(os.getenv(\"HOME\") .. \"/.config/auspex/hyprland-binds.lua\")  to hyprland.lua to keep binds after a config reload.")
            : "Not running Hyprland: bind each command above in your compositor."
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }
      }
    }
  }

  // ----- Embedded settings pages: Dynamic Island and Volume mixer -----
  Item {
    id: specialArea
    visible: hub.special !== ""
    anchors.left: sidebar.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    clip: true

    readonly property real contentWidth: Math.min(hub.contentMaxWidth, width - hub.pad * 2)
    readonly property real contentX: Math.round((width - contentWidth) / 2)

    Column {
      id: specialHeader
      x: specialArea.contentX
      y: 18
      width: specialArea.contentWidth
      spacing: 4

      Text {
        text: hub.special === "island" ? "Dynamic Island" : "Volume mixer"
        color: Config.color("foreground", "#f5f5f7")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 18
        font.weight: Font.Bold
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: hub.special === "island"
          ? "Your music, controls and everyday tools, together at the top of your screen. Optional. Turn it off to keep using the separate panels."
          : "Volume of each app, one slider each. Choose outputs, microphone and per-app mixes."
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 10
      }
    }

    Loader {
      id: specialLoader
      anchors.left: specialHeader.left
      anchors.right: specialHeader.right
      anchors.top: specialHeader.bottom
      anchors.topMargin: 12
      anchors.bottom: parent.bottom
      anchors.bottomMargin: 16
      sourceComponent: hub.special === "island" ? islandSettingsComp
        : (hub.special === "mixer" ? mixerSettingsComp : null)
    }
  }

  Component {
    id: islandSettingsComp
    SettingsPage {
      ui: hub.ui
    }
  }

  Component {
    id: mixerSettingsComp
    MixerPage {
    }
  }
}
