import QtQuick
import QtQuick.Layouts
import "island"

// The Feature hub: groups from the catalog, presets and one install switch
// per Feature. An uninstalled Feature disappears from the Island and stops
// loading; installing it again restores its settings.
Item {
  id: hub

  property string groupId: Features.groups.length ? String(Features.groups[0].id) : ""
  readonly property int pad: 22
  readonly property int sidebarWidth: 190

  function pickGroup(id) { hub.groupId = String(id) }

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

  // ----- Sidebar: Feature groups -----
  Item {
    id: sidebar
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    width: hub.sidebarWidth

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
      anchors.margins: 16
      spacing: 4

      Text {
        text: "Auspex"
        bottomPadding: 12
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 14
        font.bold: true
      }

      Text {
        text: "features"
        topPadding: -12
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
          readonly property bool current: String(modelData.id) === hub.groupId
          width: parent.width
          height: 30
          radius: 8
          color: groupRow.current
            ? Config.color("selectedFill", "#26f04a32")
            : (groupMouse.containsMouse ? Config.color("hoverFill", "#14e6dfd1") : "transparent")
          Behavior on color { ColorAnimation { duration: 120 } }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: groupRow.modelData.title
            color: groupRow.current
              ? Config.color("accent", "#f04a32")
              : Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 11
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
  Item {
    anchors.left: sidebar.right
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.leftMargin: hub.pad
    anchors.rightMargin: hub.pad
    anchors.topMargin: hub.pad
    anchors.bottomMargin: hub.pad

    ColumnLayout {
      anchors.fill: parent
      spacing: 14

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          Layout.fillWidth: true
          text: Features.groupTitle(hub.groupId)
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 16
          font.bold: true
        }

        Repeater {
          model: Features.presets

          Rectangle {
            id: presetChip
            required property var modelData
            Layout.preferredHeight: 26
            Layout.preferredWidth: presetLabel.implicitWidth + 20
            radius: 8
            color: presetMouse.containsMouse
              ? Config.color("hoverFill", "#14e6dfd1")
              : "transparent"
            border.width: 1
            border.color: Config.color("border", "#2a3035")

            Text {
              id: presetLabel
              anchors.centerIn: parent
              text: presetChip.modelData.title
              color: Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
            }

            MouseArea {
              id: presetMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: Features.applyPreset(String(presetChip.modelData.id))
            }
          }
        }
      }

      Flickable {
        id: flick
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        contentWidth: width
        contentHeight: featureList.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
          id: featureList
          width: flick.width
          spacing: 8

          Repeater {
            model: Features.featuresInGroup(hub.groupId)

            Rectangle {
              id: card
              required property var modelData
              readonly property bool installed: Features.isInstalled(card.modelData.id)
              width: featureList.width
              height: cardRow.implicitHeight + 28
              radius: 14
              color: Config.color("islandSurface", "#12e6dfd1")
              border.width: 1
              border.color: card.installed
                ? Config.color("islandHairlineStrong", "#4df04a32")
                : Config.color("border", "#2a3035")
              Behavior on border.color { ColorAnimation { duration: 140 } }

              RowLayout {
                id: cardRow
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 3

                  Text {
                    Layout.fillWidth: true
                    text: card.modelData.title
                    color: Config.color("foreground", "#e6dfd1")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 12
                    font.bold: true
                  }

                  Text {
                    Layout.fillWidth: true
                    text: card.modelData.summary || ""
                    color: Config.color("muted", "#8b918f")
                    wrapMode: Text.WordWrap
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 10
                  }
                }

                Column {
                  spacing: 3
                  Layout.alignment: Qt.AlignVCenter

                  IslandToggle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    checked: card.installed
                    onToggled: Features.setInstalled(card.modelData.id, !card.installed)
                  }

                  Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: card.installed ? "installed" : "removed"
                    color: card.installed
                      ? Config.color("accent", "#f04a32")
                      : Config.color("muted", "#8b918f")
                    font.family: Config.value(Config.font, "family", "monospace")
                    font.pixelSize: 8
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
