import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

// Sound controls in the Vorssaint-like mixer layout: output selector, vertical
// faders for the output and every app (boost past 100%), per-app output
// picker, mic controls and an advanced drawer for outputs, priorities and
// inputs.
Item {
  id: page

  property int pickerIndex: -1
  property bool showAdvanced: false
  property bool dragging: false

  readonly property bool showOutputs: Features.isInstalled("soundOutputSwitcher")
  readonly property bool showApps: Features.isInstalled("mixer")
  readonly property bool showInputs: Features.isInstalled("micMute")
  readonly property bool showPriority: Features.isInstalled("audioPriority")

  readonly property var outputs: Sound.sinks
  readonly property var apps: Sound.streams
  readonly property var inputs: Sound.sources
  readonly property var master: {
    for (var i = 0; i < page.outputs.length; i++) if (page.outputs[i].default) return page.outputs[i]
    return page.outputs.length > 0 ? page.outputs[0] : null
  }
  readonly property var palette: ["#5865f2", "#fa2e4a", "#4c8dff", "#30d158", "#ff9f0a", "#bf5af2", "#64d2ff", "#ff375f"]

  readonly property int contentHeight: Math.min(342, Math.max(80, cards.implicitHeight))
  implicitHeight: page.contentHeight

  function appColor(name) {
    var text = String(name || "app")
    var hash = 0
    for (var i = 0; i < text.length; i++) hash = (hash * 31 + text.charCodeAt(i)) % 9973
    return page.palette[hash % page.palette.length]
  }

  function appInitial(name) {
    var text = String(name || "?").trim()
    return text === "" ? "?" : text.charAt(0).toUpperCase()
  }

  function faderVolume(track, y) {
    return Math.max(0, Math.min(150, Math.round((1 - Math.max(0, Math.min(track.height, y)) / track.height) * 150)))
  }

  function cycleOutput() {
    if (page.outputs.length >= 2) Sound.cycleSink()
  }

  onVisibleChanged: if (page.visible) Sound.refresh()
  Component.onCompleted: Sound.refresh()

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
      spacing: 10

      // ----- Output selector -----
      Item {
        width: parent.width
        height: 30
        visible: page.outputs.length > 0

        Rectangle {
          anchors.left: parent.left
          anchors.right: advancedBtn.left
          anchors.rightMargin: 8
          height: parent.height
          radius: 10
          color: outMouse.containsMouse ? Config.color("buttonHover", "#48484a") : Config.color("surface", "#2c2c2e")
          Behavior on color { ColorAnimation { duration: 120 } }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
              text: "󰕾"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 12
            }

            Text {
              Layout.fillWidth: true
              elide: Text.ElideRight
              text: page.master ? (page.master.description || page.master.name || "output") : "no output"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
              font.weight: Font.DemiBold
            }

            Text {
              visible: page.outputs.length > 1
              text: "⌄"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 13
            }
          }

          MouseArea {
            id: outMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: page.outputs.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: page.cycleOutput()
          }
        }

        Rectangle {
          id: advancedBtn
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          width: 30
          height: 30
          radius: 10
          color: page.showAdvanced ? Config.color("accent", "#4c8dff")
            : (advMouse.containsMouse ? Config.color("buttonHover", "#48484a") : Config.color("surface", "#2c2c2e"))
          border.width: 1
          border.color: page.showAdvanced ? Config.color("accent", "#4c8dff") : Config.color("border", "#3a3a3c")

          Text {
            anchors.centerIn: parent
            text: "☰"
            color: page.showAdvanced ? "#ffffff" : Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 12
          }

          MouseArea {
            id: advMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: page.showAdvanced = !page.showAdvanced
          }
        }
      }

      // ----- Vertical faders -----
      Item {
        width: parent.width
        height: page.showApps || page.master ? 222 : 0
        visible: page.showApps || page.master

        Flickable {
          anchors.fill: parent
          clip: true
          contentWidth: faderRow.implicitWidth
          contentHeight: height
          flickableDirection: Flickable.HorizontalFlick
          boundsBehavior: Flickable.StopAtBounds
          interactive: contentWidth > width

          Row {
            id: faderRow
            spacing: 2

            // Master output fader
            Column {
              visible: page.master !== null
              width: 68
              spacing: 6

              Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 36
                height: 36
                radius: 10
                color: Config.color("surface", "#2c2c2e")
                border.width: 1
                border.color: Config.color("border", "#3a3a3c")

                Text {
                  anchors.centerIn: parent
                  text: "󰕾"
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 16
                }
              }

              Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 26
                height: 126

                Rectangle {
                  id: masterTrack
                  anchors.fill: parent
                  radius: 13
                  color: Config.color("surface", "#2c2c2e")
                  border.width: 1
                  border.color: Config.color("border", "#3a3a3c")

                  Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 2
                    height: Math.max(6, Math.round((parent.height - 4)
                      * Math.min(1, (Number(page.master ? page.master.volume : 0)) / 150)))
                    radius: 11
                    color: page.master && page.master.muted
                      ? Config.color("muted", "#98989d")
                      : (Number(page.master ? page.master.volume : 0) > 100
                        ? Config.color("warning", "#ff9f0a")
                        : Config.color("foreground", "#f5f5f7"))
                  }

                  MouseArea {
                    anchors.fill: parent
                    onPressed: function(mouse) {
                      if (page.master) Sound.setSinkVolume(page.master.index, page.faderVolume(masterTrack, mouse.y))
                    }
                    onPositionChanged: function(mouse) {
                      if (pressed && page.master) Sound.setSinkVolume(page.master.index, page.faderVolume(masterTrack, mouse.y))
                    }
                  }
                }
              }

              Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (page.master ? Number(page.master.volume) : 0) + "%"
                color: page.master && Number(page.master.volume) > 100
                  ? Config.color("warning", "#ff9f0a")
                  : Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
                font.weight: Font.DemiBold
              }

              Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                Text {
                  text: page.master && page.master.muted ? "󰝟" : "󰕾"
                  color: page.master && page.master.muted
                    ? Config.color("accent", "#4c8dff")
                    : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 11
                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (page.master) Sound.toggleSinkMute(page.master)
                  }
                }
              }
            }

            // One fader per app stream
            Repeater {
              model: page.showApps ? page.apps : []

              Column {
                id: appCol
                required property var modelData
                width: 68
                spacing: 6

                Rectangle {
                  anchors.horizontalCenter: parent.horizontalCenter
                  width: 36
                  height: 36
                  radius: 10
                  color: page.appColor(appCol.modelData.app)
                  border.width: 1
                  border.color: appCol.modelData.pinned ? Config.color("accent", "#4c8dff") : "transparent"

                  Text {
                    anchors.centerIn: parent
                    text: page.appInitial(appCol.modelData.app)
                    color: "#ffffff"
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 14
                    font.weight: Font.Bold
                  }

                  MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.pickerIndex = page.pickerIndex === appCol.modelData.index ? -1 : appCol.modelData.index
                  }
                }

                Item {
                  anchors.horizontalCenter: parent.horizontalCenter
                  width: 26
                  height: 126

                  Rectangle {
                    id: appTrack
                    anchors.fill: parent
                    radius: 13
                    color: Config.color("surface", "#2c2c2e")
                    border.width: 1
                    border.color: Config.color("border", "#3a3a3c")

                    Rectangle {
                      anchors.left: parent.left
                      anchors.right: parent.right
                      anchors.bottom: parent.bottom
                      anchors.margins: 2
                      height: Math.max(6, Math.round((parent.height - 4)
                        * Math.min(1, Number(appCol.modelData.volume || 0) / 150)))
                      radius: 11
                      color: appCol.modelData.muted
                        ? Config.color("muted", "#98989d")
                        : (Number(appCol.modelData.volume || 0) > 100
                          ? Config.color("warning", "#ff9f0a")
                          : Config.color("foreground", "#f5f5f7"))
                    }

                    MouseArea {
                      anchors.fill: parent
                      onPressed: function(mouse) {
                        Sound.setStreamVolume(appCol.modelData.index, page.faderVolume(appTrack, mouse.y))
                      }
                      onPositionChanged: function(mouse) {
                        if (pressed) Sound.setStreamVolume(appCol.modelData.index, page.faderVolume(appTrack, mouse.y))
                      }
                    }
                  }
                }

                Text {
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: Number(appCol.modelData.volume || 0) + "%"
                  color: Number(appCol.modelData.volume || 0) > 100
                    ? Config.color("warning", "#ff9f0a")
                    : Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                  font.weight: Font.DemiBold
                }

                Row {
                  anchors.horizontalCenter: parent.horizontalCenter
                  spacing: 5

                  Text {
                    visible: appCol.modelData.pinned
                    text: "↑"
                    color: Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 9
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: Sound.movePin(appCol.modelData.app, "up")
                    }
                  }

                  Text {
                    visible: appCol.modelData.pinned
                    text: "↓"
                    color: Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 9
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: Sound.movePin(appCol.modelData.app, "down")
                    }
                  }

                  Text {
                    text: appCol.modelData.pinned ? "★" : "☆"
                    color: appCol.modelData.pinned
                      ? Config.color("accent", "#4c8dff")
                      : Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 10
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: Sound.togglePin(appCol.modelData.app)
                    }
                  }

                  Text {
                    text: appCol.modelData.muted ? "󰝟" : "󰕾"
                    color: appCol.modelData.muted
                      ? Config.color("accent", "#4c8dff")
                      : Config.color("muted", "#98989d")
                    font.family: Config.value(Config.font, "family", "Noto Sans")
                    font.pixelSize: 10
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: Sound.toggleStreamMute(appCol.modelData)
                    }
                  }
                }
              }
            }
          }
        }
      }

      Text {
        visible: page.showApps && page.apps.length === 0
        width: parent.width
        elide: Text.ElideRight
        text: "No apps playing — start audio to set its volume"
        color: Config.color("muted", "#98989d")
        font.family: Config.value(Config.font, "family", "Noto Sans")
        font.pixelSize: 9
      }

      // Per-app output picker
      Rectangle {
        visible: page.pickerIndex >= 0
        width: parent.width
        height: visible ? pickerCol.implicitHeight + 14 : 0
        radius: 12
        color: Config.color("surface", "#2c2c2e")
        border.width: 1
        border.color: Config.color("border", "#3a3a3c")

        Column {
          id: pickerCol
          x: 8
          y: 7
          width: parent.width - 16
          spacing: 5

          Text {
            text: "PLAY ON OUTPUT"
            color: Config.color("muted", "#98989d")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 8
            font.weight: Font.DemiBold
          }

          Row {
            spacing: 5

            Repeater {
              model: page.outputs

              HubButton {
                required property var modelData
                implicitHeight: 24
                label: modelData.description || modelData.name || "output"
                selected: modelData.default
                onClicked: {
                  if (page.pickerIndex >= 0) Sound.setStreamSink(page.pickerIndex, modelData.index)
                  page.pickerIndex = -1
                }
              }
            }
          }
        }
      }

      // Microphone
      Rectangle {
        visible: page.showInputs
        width: parent.width
        height: visible ? micRow.implicitHeight + 16 : 0
        radius: 12
        color: Config.color("surface", "#2c2c2e")
        border.width: 1
        border.color: Config.color("border", "#3a3a3c")

        RowLayout {
          id: micRow
          x: 10
          y: 8
          width: parent.width - 20
          spacing: 6

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: Sound.micMuted ? "Microphone Muted" : "Microphone"
            color: Sound.micMuted ? Config.color("accent", "#4c8dff") : Config.color("foreground", "#f5f5f7")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 10
            font.weight: Font.DemiBold
          }

          HubButton {
            implicitHeight: 24
            label: "Indicator: " + (Sound.micIndicator ? "On" : "Off")
            selected: Sound.micIndicator
            onClicked: Sound.toggleMicIndicator()
          }

          HubButton {
            implicitHeight: 24
            label: Sound.micMuted ? "Unmute" : "Mute"
            selected: Sound.micMuted
            onClicked: Sound.toggleMicMute()
          }
        }
      }

      // ----- Advanced drawer: outputs, priorities and inputs -----
      Column {
        visible: page.showAdvanced
        width: parent.width
        spacing: 8

        Column {
          visible: page.showOutputs
          width: parent.width
          spacing: 4

          Text {
            text: "OUTPUTS"
            color: Config.color("muted", "#98989d")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 8
            font.weight: Font.DemiBold
          }

          Repeater {
            model: page.outputs

            Rectangle {
              id: sinkRow
              required property var modelData
              width: parent.width
              height: 34
              radius: 9
              color: Config.color("islandSurface", "#14ffffff")
              border.width: 1
              border.color: sinkRow.modelData.default ? Config.color("accent", "#4c8dff") : "transparent"

              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (!sinkRow.modelData.default) Sound.setDefaultSink(sinkRow.modelData)
              }

              Row {
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.right: sinkButtons.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: sinkRow.modelData.default ? "●" : "○"
                  color: sinkRow.modelData.default ? Config.color("accent", "#4c8dff") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 9
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - 16
                  elide: Text.ElideRight
                  text: (sinkRow.modelData.description || sinkRow.modelData.name || "")
                    + "  " + (sinkRow.modelData.volume || 0) + "%"
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                }
              }

              Row {
                id: sinkButtons
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  visible: page.showPriority && Sound.isPreferred(sinkRow.modelData.name)
                  implicitHeight: 22
                  label: "↑"
                  onClicked: Sound.movePrefer(sinkRow.modelData.name, "up")
                }

                HubButton {
                  visible: page.showPriority && Sound.isPreferred(sinkRow.modelData.name)
                  implicitHeight: 22
                  label: "↓"
                  onClicked: Sound.movePrefer(sinkRow.modelData.name, "down")
                }

                HubButton {
                  visible: page.showPriority
                  implicitHeight: 22
                  label: Sound.isPreferred(sinkRow.modelData.name) ? "Preferred" : "Prefer"
                  selected: Sound.isPreferred(sinkRow.modelData.name)
                  onClicked: Sound.togglePrefer(sinkRow.modelData.name)
                }

                HubButton {
                  implicitHeight: 22
                  label: sinkRow.modelData.muted ? "Unmute" : "Mute"
                  selected: sinkRow.modelData.muted
                  onClicked: Sound.toggleSinkMute(sinkRow.modelData)
                }
              }
            }
          }
        }

        Column {
          visible: page.showInputs
          width: parent.width
          spacing: 4

          Text {
            text: "INPUTS"
            color: Config.color("muted", "#98989d")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 8
            font.weight: Font.DemiBold
          }

          Repeater {
            model: page.showInputs ? page.inputs : []

            Rectangle {
              id: sourceRow
              required property var modelData
              width: parent.width
              height: 34
              radius: 9
              color: Config.color("islandSurface", "#14ffffff")
              border.width: 1
              border.color: sourceRow.modelData.default ? Config.color("accent", "#4c8dff") : "transparent"

              Row {
                anchors.left: parent.left
                anchors.leftMargin: 9
                anchors.right: sourceButtons.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter

                Text {
                  width: parent.width
                  elide: Text.ElideRight
                  text: (sourceRow.modelData.description || sourceRow.modelData.name || "")
                    + "  " + (sourceRow.modelData.muted ? "muted" : (sourceRow.modelData.volume || 0) + "%")
                  color: Config.color("foreground", "#f5f5f7")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                }
              }

              Row {
                id: sourceButtons
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  implicitHeight: 22
                  label: "-"
                  onClicked: Sound.setSourceVolume(sourceRow.modelData.index, (Number(sourceRow.modelData.volume) || 0) - 5)
                }

                HubButton {
                  implicitHeight: 22
                  label: "+"
                  onClicked: Sound.setSourceVolume(sourceRow.modelData.index, (Number(sourceRow.modelData.volume) || 0) + 5)
                }

                HubButton {
                  implicitHeight: 22
                  label: sourceRow.modelData.default ? "Default" : "Use"
                  selected: sourceRow.modelData.default
                  onClicked: Sound.setDefaultSource(sourceRow.modelData.index)
                }

                HubButton {
                  implicitHeight: 22
                  label: sourceRow.modelData.muted ? "Unmute" : "Mute"
                  selected: sourceRow.modelData.muted
                  onClicked: Sound.toggleSourceMute(sourceRow.modelData)
                }
              }
            }
          }
        }
      }
    }
  }
}
