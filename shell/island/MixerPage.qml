import QtQuick
import ".."

// Sound controls: outputs (switcher + preference), per-app mixer with pinning
// and boost past 100%, and microphone inputs with one master mute.
Item {
  id: page

  property int pickerIndex: -1

  readonly property bool showOutputs: Features.isInstalled("soundOutputSwitcher")
  readonly property bool showApps: Features.isInstalled("mixer")
  readonly property bool showInputs: Features.isInstalled("micMute")
  readonly property bool showPriority: Features.isInstalled("audioPriority")

  readonly property var outputs: Sound.sinks
  readonly property var apps: Sound.streams
  readonly property var inputs: Sound.sources

  readonly property int blocks: (page.showOutputs ? 1 : 0) + (page.showApps ? 1 : 0) + (page.showInputs ? 1 : 0)
  readonly property int outputsHeight: page.showOutputs
    ? 20 + 6 + (page.outputs.length === 0 ? 16 : page.outputs.length * 36 + (page.outputs.length - 1) * 6)
    : 0
  readonly property int appsHeight: page.showApps
    ? 20 + 6 + (page.apps.length === 0 ? 16 : page.apps.length * 80 + (page.apps.length - 1) * 6)
    : 0
  readonly property int inputsHeight: page.showInputs
    ? 28 + 6 + (page.inputs.length === 0 ? 16 : page.inputs.length * 36 + (page.inputs.length - 1) * 6)
    : 0
  readonly property int totalHeight: page.outputsHeight + page.appsHeight + page.inputsHeight
    + Math.max(0, page.blocks - 1) * 8
  readonly property int contentHeight: Math.min(342, Math.max(64, page.totalHeight))

  implicitHeight: page.contentHeight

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
      spacing: 8

      // ----- Outputs -----
      Column {
        visible: page.showOutputs
        width: cards.width
        spacing: 6

        Item {
          width: parent.width
          height: 20

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "outputs"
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
              label: "drop " + Sound.dropVolume + "%"
              onClicked: {
                var values = [0, 10, 20, 30, 50]
                var idx = values.indexOf(Number(Sound.dropVolume))
                Sound.setDropVolume(values[(idx + 1) % values.length])
              }
            }

            HubButton {
              label: "cycle"
              onClicked: Sound.cycleSink()
            }
          }
        }

        Text {
          visible: page.outputs.length === 0
          width: parent.width
          elide: Text.ElideRight
          text: "no audio outputs found"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: page.outputs

          Rectangle {
            id: sinkRow
            required property var modelData
            width: cards.width
            height: 36
            radius: 10
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: sinkRow.modelData.default
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : Config.color("islandHairline", "#26f04a32")

            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (!sinkRow.modelData.default) Sound.setDefaultSink(sinkRow.modelData)
            }

            Item {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 8

              Text {
                id: sinkDot
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: sinkRow.modelData.default ? "●" : "○"
                color: sinkRow.modelData.default
                  ? Config.color("accent", "#f04a32")
                  : Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
              }

              Text {
                anchors.left: sinkDot.right
                anchors.leftMargin: 8
                anchors.right: sinkButtons.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: sinkRow.modelData.description || sinkRow.modelData.name || ""
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: sinkRow.modelData.default
              }

              Row {
                id: sinkButtons
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                HubButton {
                  visible: page.showPriority && Sound.isPreferred(sinkRow.modelData.name)
                  label: "↑"
                  onClicked: Sound.movePrefer(sinkRow.modelData.name, "up")
                }

                HubButton {
                  visible: page.showPriority && Sound.isPreferred(sinkRow.modelData.name)
                  label: "↓"
                  onClicked: Sound.movePrefer(sinkRow.modelData.name, "down")
                }

                HubButton {
                  visible: page.showPriority
                  label: Sound.isPreferred(sinkRow.modelData.name) ? "preferred" : "prefer"
                  selected: Sound.isPreferred(sinkRow.modelData.name)
                  onClicked: Sound.togglePrefer(sinkRow.modelData.name)
                }

                HubButton {
                  label: sinkRow.modelData.muted ? "unmute" : "mute"
                  selected: sinkRow.modelData.muted
                  onClicked: Sound.toggleSinkMute(sinkRow.modelData)
                }
              }
            }
          }
        }
      }

      // ----- Applications -----
      Column {
        visible: page.showApps
        width: cards.width
        spacing: 6

        Text {
          text: "applications"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Text {
          visible: page.apps.length === 0
          width: parent.width
          elide: Text.ElideRight
          text: "no apps playing · start audio to set its volume"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: page.apps

          Rectangle {
            id: appRow
            required property var modelData
            width: cards.width
            height: 80 + (page.pickerIndex === appRow.modelData.index ? 30 : 0)
            radius: 10
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: Config.color("islandHairline", "#26f04a32")

            Column {
              x: 10
              y: 8
              width: parent.width - 20
              spacing: 5

              Item {
                width: parent.width
                height: 16

                Text {
                  anchors.left: parent.left
                  anchors.right: percentText.left
                  anchors.rightMargin: 8
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                  text: appRow.modelData.app || "Application"
                  color: Config.color("foreground", "#e6dfd1")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 10
                  font.bold: true
                }

                Text {
                  id: percentText
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  text: (appRow.modelData.volume || 0) + "%"
                  color: Number(appRow.modelData.volume) > 100
                    ? Config.color("accent", "#f04a32")
                    : (appRow.modelData.muted
                      ? Config.color("muted", "#8b918f")
                      : Config.color("foreground", "#e6dfd1"))
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 10
                  font.bold: true
                }
              }

              Item {
                width: parent.width
                height: 10

                Rectangle {
                  anchors.fill: parent
                  anchors.topMargin: 2
                  anchors.bottomMargin: 2
                  radius: 3
                  color: Config.color("border", "#2a3035")

                  Rectangle {
                    height: parent.height
                    radius: 3
                    width: parent.width * Math.max(0, Math.min(1, (Number(appRow.modelData.volume) || 0) / 150))
                    color: appRow.modelData.muted
                      ? Config.color("muted", "#8b918f")
                      : Config.color("accent", "#f04a32")
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: Sound.setStreamVolume(
                    appRow.modelData.index,
                    Math.round(Math.max(0, Math.min(1, mouseX / width)) * 150))
                }
              }

              Item {
                width: parent.width
                height: 28

                Text {
                  anchors.left: parent.left
                  anchors.right: appButtons.left
                  anchors.rightMargin: 8
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                  text: appRow.modelData.media && appRow.modelData.media !== appRow.modelData.app
                    ? appRow.modelData.media
                    : (appRow.modelData.muted ? "muted" : "playing")
                  color: Config.color("muted", "#8b918f")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 8
                }

                Row {
                  id: appButtons
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 6

                  HubButton {
                    label: "-"
                    onClicked: Sound.setStreamVolume(appRow.modelData.index, (Number(appRow.modelData.volume) || 0) - 5)
                  }

                  HubButton {
                    label: "+"
                    onClicked: Sound.setStreamVolume(appRow.modelData.index, (Number(appRow.modelData.volume) || 0) + 5)
                  }

                  HubButton {
                    label: "out"
                    selected: page.pickerIndex === appRow.modelData.index
                    onClicked: page.pickerIndex = page.pickerIndex === appRow.modelData.index ? -1 : appRow.modelData.index
                  }

                  HubButton {
                    label: appRow.modelData.muted ? "unmute" : "mute"
                    selected: appRow.modelData.muted
                    onClicked: Sound.toggleStreamMute(appRow.modelData)
                  }

                  HubButton {
                    visible: Sound.isPinned(appRow.modelData.app)
                    label: "↑"
                    onClicked: Sound.movePin(appRow.modelData.app, "up")
                  }

                  HubButton {
                    visible: Sound.isPinned(appRow.modelData.app)
                    label: "↓"
                    onClicked: Sound.movePin(appRow.modelData.app, "down")
                  }

                  HubButton {
                    label: Sound.isPinned(appRow.modelData.app) ? "pinned" : "pin"
                    selected: Sound.isPinned(appRow.modelData.app)
                    onClicked: Sound.togglePin(appRow.modelData.app)
                  }
                }
              }

              Row {
                visible: page.pickerIndex === appRow.modelData.index
                spacing: 5

                Repeater {
                  model: page.pickerIndex === appRow.modelData.index ? page.outputs : []

                  HubButton {
                    required property var modelData
                    implicitHeight: 22
                    label: modelData.description || modelData.name || "output"
                    selected: String(modelData.index) === String(appRow.modelData.sink)
                    onClicked: {
                      Sound.setStreamSink(appRow.modelData.index, modelData.index)
                      page.pickerIndex = -1
                    }
                  }
                }
              }
            }
          }
        }
      }

      // ----- Microphone -----
      Column {
        visible: page.showInputs
        width: cards.width
        spacing: 6

        Item {
          width: parent.width
          height: 28

          Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Sound.micMuted ? "microphone · muted" : "microphone"
            color: Sound.micMuted
              ? Config.color("accent", "#f04a32")
              : Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            HubButton {
              label: "indicator " + (Sound.micIndicator ? "on" : "off")
              selected: Sound.micIndicator
              onClicked: Sound.toggleMicIndicator()
            }

            HubButton {
              label: Sound.micMuted ? "unmute mic" : "mute mic"
              selected: Sound.micMuted
              onClicked: Sound.toggleMicMute()
            }
          }
        }

        Text {
          visible: page.inputs.length === 0
          width: parent.width
          elide: Text.ElideRight
          text: "no microphone inputs found"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
        }

        Repeater {
          model: page.inputs

          Rectangle {
            id: sourceRow
            required property var modelData
            width: cards.width
            height: 36
            radius: 10
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: Config.color("islandHairline", "#26f04a32")

            Item {
              anchors.fill: parent
              anchors.leftMargin: 10
              anchors.rightMargin: 8

              Text {
                anchors.left: parent.left
                anchors.right: sourceButtons.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: (sourceRow.modelData.description || sourceRow.modelData.name || "")
                  + "  " + (sourceRow.modelData.muted ? "muted" : (sourceRow.modelData.volume || 0) + "%")
                color: sourceRow.modelData.muted
                  ? Config.color("muted", "#8b918f")
                  : Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: !!sourceRow.modelData.default
              }

              Row {
                id: sourceButtons
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                HubButton {
                  label: "-"
                  onClicked: Sound.setSourceVolume(sourceRow.modelData.index, (Number(sourceRow.modelData.volume) || 0) - 5)
                }

                HubButton {
                  label: "+"
                  onClicked: Sound.setSourceVolume(sourceRow.modelData.index, (Number(sourceRow.modelData.volume) || 0) + 5)
                }

                HubButton {
                  label: sourceRow.modelData.default ? "default" : "use"
                  selected: sourceRow.modelData.default
                  onClicked: Sound.setDefaultSource(sourceRow.modelData.index)
                }

                HubButton {
                  label: sourceRow.modelData.muted ? "unmute" : "mute"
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
