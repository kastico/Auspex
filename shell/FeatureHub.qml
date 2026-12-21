import QtQuick
import QtQuick.Layouts

// The Feature hub. Layout follows the reference app: search in a left
// sidebar, a 760px content column with Features/Access tabs, a summary card
// with Install all / Uninstall all, preset cards, and one group card per
// Feature group whose rows carry an Install or Uninstall button. All colours
// and type come from Auspex tokens.
Item {
  id: hub

  property string groupId: Features.groups.length ? String(Features.groups[0].id) : ""
  property string tab: "features"
  property string query: ""

  readonly property int sidebarWidth: 240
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
  readonly property var visibleGroups: {
    var tick = hub.stateTick
    var q = hub.query.toLowerCase()
    var out = []
    for (var i = 0; i < Features.groups.length; i++) {
      var group = Features.groups[i]
      var all = Features.featuresInGroup(group.id)
      var list = []
      for (var j = 0; j < all.length; j++) {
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

  function pickGroup(id) {
    hub.groupId = String(id)
    hub.query = ""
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
    color: Config.color("cardBackground", "#f514191d")

    Rectangle {
      anchors.right: parent.right
      width: 1
      height: parent.height
      color: Config.color("border", "#2a3035")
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
        height: 32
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
          onTextChanged: hub.query = searchInput.text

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

      Item { width: 1; height: 18 }

      Text {
        text: "Feature groups"
        bottomPadding: 6
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      Repeater {
        model: Features.groups

        Rectangle {
          id: groupRow
          required property var modelData
          readonly property bool current: String(modelData.id) === hub.groupId && hub.query === ""
          width: parent.width
          height: 32
          radius: 8
          color: groupRow.current
            ? Config.color("selectedFill", "#26f04a32")
            : (groupMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
          Behavior on color { ColorAnimation { duration: 120 } }

          Text {
            id: groupGlyph
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            horizontalAlignment: Text.AlignHCenter
            text: groupRow.modelData.glyph || "◆"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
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
            color: groupRow.current
              ? Config.color("accent", "#f04a32")
              : Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
            font.bold: groupRow.current
          }

          MouseArea {
            id: groupMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hub.pickGroup(groupRow.modelData.id)
          }
        }
      }
    }
  }

  // ----- Main pane -----
  Flickable {
    id: flick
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
          text: hub.tab === "features" ? "Features" : "Access"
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
            : "What the installed features need from the system."
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }
      }

      // Segmented tabs
      Rectangle {
        width: tabRow.implicitWidth + 8
        height: 36
        radius: 10
        color: Config.color("surface", "#171d21")
        border.width: 1
        border.color: Config.color("border", "#2a3035")

        Row {
          id: tabRow
          x: 4
          y: 4
          spacing: 2

          Repeater {
            model: [{ id: "features", title: "Features" }, { id: "access", title: "Access" }]

            Rectangle {
              id: tabItem
              required property var modelData
              readonly property bool active: hub.tab === tabItem.modelData.id
              width: tabLabel.implicitWidth + 26
              height: 28
              radius: 8
              color: tabItem.active
                ? Config.color("accent", "#f04a32")
                : (tabMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
              Behavior on color { ColorAnimation { duration: 120 } }

              Text {
                id: tabLabel
                anchors.centerIn: parent
                text: tabItem.modelData.title
                color: tabItem.active
                  ? Config.color("ink", "#0e1114")
                  : Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 11
                font.bold: tabItem.active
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
                label: "Install all"
                enabled: hub.installedCount < hub.totalCount
                onClicked: Features.run(["all", "on"])
              }

              HubButton {
                Layout.alignment: Qt.AlignVCenter
                label: "Uninstall all"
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

            Text {
              text: "Start with a preset"
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 12
              font.bold: true
            }

            RowLayout {
              width: parent.width
              spacing: 10

              Repeater {
                model: Features.presets

                Rectangle {
                  id: presetCard
                  required property var modelData
                  Layout.fillWidth: true
                  Layout.preferredHeight: 138
                  radius: 12
                  color: Config.color("islandSurface", "#12e6dfd1")
                  border.width: 1
                  border.color: Config.color("border", "#2a3035")

                  ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 12
                    spacing: 6

                    Rectangle {
                      Layout.preferredWidth: 34
                      Layout.preferredHeight: 34
                      radius: 9
                      color: Config.color("selectedFill", "#26f04a32")

                      Text {
                        anchors.centerIn: parent
                        text: presetCard.modelData.glyph || "◆"
                        color: Config.color("accent", "#f04a32")
                        font.family: Config.value(Config.font, "family", "monospace")
                        font.pixelSize: 15
                      }
                    }

                    Text {
                      Layout.fillWidth: true
                      elide: Text.ElideRight
                      text: presetCard.modelData.title
                      color: Config.color("foreground", "#e6dfd1")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 12
                      font.bold: true
                    }

                    Text {
                      Layout.fillWidth: true
                      wrapMode: Text.WordWrap
                      text: presetCard.modelData.summary || ""
                      color: Config.color("muted", "#8b918f")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 9
                    }

                    Item { Layout.fillHeight: true }

                    HubButton {
                      label: "Apply"
                      onClicked: Features.applyPreset(String(presetCard.modelData.id))
                    }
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
                  height: 66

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
                    width: 38
                    height: 38
                    radius: 10
                    color: Config.color("islandBackground", "#0b0f12")
                    border.width: 1
                    border.color: Config.color("islandHairline", "#26f04a32")

                    Text {
                      anchors.centerIn: parent
                      text: featureRow.modelData.glyph || "◆"
                      color: Config.color("accent", "#f04a32")
                      font.family: Config.value(Config.font, "family", "monospace")
                      font.pixelSize: 15
                    }
                  }

                  Column {
                    anchors.left: rowIcon.right
                    anchors.leftMargin: 12
                    anchors.right: installBtn.left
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
                          text: featureRow.modelData.chip || ""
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
                  }

                  HubButton {
                    id: installBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    label: featureRow.installed ? "Uninstall" : "Install"
                    onClicked: Features.setInstalled(featureRow.modelData.id, !featureRow.installed)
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
        spacing: 14

        Rectangle {
          visible: hub.installedFeatures.length > 0
          width: parent.width
          height: accessCol.implicitHeight
          radius: 14
          color: Config.color("surface", "#171d21")
          border.width: 1
          border.color: Config.color("border", "#2a3035")
          clip: true

          Column {
            id: accessCol
            width: parent.width

            Repeater {
              model: hub.installedFeatures

              Item {
                id: accessRow
                required property var modelData
                required property int index
                width: accessCol.width
                height: 58

                Rectangle {
                  id: accessIcon
                  x: 14
                  anchors.verticalCenter: parent.verticalCenter
                  width: 34
                  height: 34
                  radius: 9
                  color: Config.color("islandBackground", "#0b0f12")
                  border.width: 1
                  border.color: Config.color("islandHairline", "#26f04a32")

                  Text {
                    anchors.centerIn: parent
                    text: accessRow.modelData.glyph || "◆"
                    color: Config.color("accent", "#f04a32")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 13
                  }
                }

                Column {
                  anchors.left: accessIcon.right
                  anchors.leftMargin: 12
                  anchors.right: parent.right
                  anchors.rightMargin: 14
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 2

                  Text {
                    text: accessRow.modelData.title
                    color: Config.color("foreground", "#e6dfd1")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 11
                    font.bold: true
                  }

                  Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: "Needs: " + (accessRow.modelData.chip || "nothing extra")
                    color: Config.color("muted", "#8b918f")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 10
                  }
                }

                Rectangle {
                  visible: accessRow.index < hub.installedFeatures.length - 1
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
          visible: hub.installedFeatures.length === 0
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          topPadding: 30
          text: "No features installed."
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }

        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: "Capability detection and fixes arrive as features land."
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }
      }
    }
  }
}
