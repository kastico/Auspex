import QtQuick
import QtQuick.Layouts
import ".."

// Volume mixer with Vorssaint-style horizontal sliders: output, system sounds
// and microphone selectors, one card per app with its output selector, slider,
// percentage, reset and mute controls, and a collapsed Options drawer for
// outputs, priorities, inputs, microphone indicator and drop volume.
Item {
  id: page

  property bool showAdvanced: false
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
  readonly property var defaultInput: {
    for (var i = 0; i < page.inputs.length; i++) if (page.inputs[i].default) return page.inputs[i]
    return page.inputs.length > 0 ? page.inputs[0] : null
  }
  readonly property var palette: ["#5865f2", "#fa2e4a", "#ff453a", "#bf5af2", "#64d2ff", "#30d158", "#ff9f0a", "#4c8dff"]

  readonly property int contentHeight: Math.max(120, col.implicitHeight + 8)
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

  function outputLabel(sink) {
    if (!sink) return "No Output"
    return sink.description || sink.name || "Output"
  }

  function streamOutputLabel(app) {
    for (var i = 0; i < page.outputs.length; i++) {
      if (page.outputs[i].index === app.sink) {
        return page.outputs[i].default ? "Default" : page.outputs[i].description
      }
    }
    return "Default"
  }

  function inputLabel(source) {
    if (!source) return "Default"
    return source.description || source.name || "Default"
  }

  function cycleOutput() {
    if (page.outputs.length >= 2) Sound.cycleSink()
  }

  onVisibleChanged: if (page.visible) Sound.refresh()
  Component.onCompleted: Sound.refresh()

  component MixerSlider: Item {
    id: slider
    property real value: 0
    property real maxValue: 150
    property color accent: Config.color("accent", "#4c8dff")
    property bool dragging: false
    property real shown: value
    signal committed(real percent)

    height: 18
    implicitHeight: 18
    onValueChanged: if (!slider.dragging) slider.shown = slider.value

    readonly property real ratio: Math.max(0, Math.min(1, slider.shown / slider.maxValue))
    readonly property color currentColor: slider.shown > 100
      ? Config.color("warning", "#ff9f0a")
      : slider.accent

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: 4
      radius: 2
      color: Config.color("border", "#3a3a3c")

      Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * slider.ratio
        radius: 2
        color: slider.currentColor
      }
    }

    Rectangle {
      width: 14
      height: 14
      radius: 7
      anchors.verticalCenter: parent.verticalCenter
      x: Math.round((slider.width - width) * slider.ratio)
      color: "#f5f5f7"
      border.width: 1
      border.color: "#33000000"
    }

    MouseArea {
      anchors.fill: parent
      anchors.topMargin: -6
      anchors.bottomMargin: -6
      cursorShape: Qt.PointingHandCursor
      preventStealing: true
      function applyX(x) {
        var ratio = Math.max(0, Math.min(1, x / slider.width))
        slider.shown = Math.round(ratio * slider.maxValue)
      }
      onPressed: function(mouse) {
        slider.dragging = true
        applyX(mouse.x)
      }
      onPositionChanged: function(mouse) {
        if (slider.dragging) applyX(mouse.x)
      }
      onCanceled: { slider.dragging = false }
      onReleased: function(mouse) {
        if (!slider.dragging) return
        applyX(mouse.x)
        slider.dragging = false
        slider.committed(slider.shown)
      }
      onWheel: function(wheel) {
        var delta = wheel.angleDelta.y > 0 ? 5 : -5
        slider.shown = Math.max(0, Math.min(slider.maxValue, slider.shown + delta))
        slider.committed(slider.shown)
      }
    }
  }

  component OutputPill: Rectangle {
    id: pill
    property string label: ""
    property bool interactive: true
    signal clicked()
    implicitWidth: Math.min(150, pillLabel.implicitWidth + 26)
    width: implicitWidth
    height: 22
    radius: 6
    color: pillMouse.containsMouse && interactive
      ? Config.color("buttonHover", "#48484a")
      : Config.color("button", "#3a3a3c")
    opacity: interactive ? 1 : 0.75

    Text {
      id: pillLabel
      anchors.left: parent.left
      anchors.leftMargin: 8
      anchors.right: chevron.left
      anchors.rightMargin: 4
      anchors.verticalCenter: parent.verticalCenter
      elide: Text.ElideRight
      text: pill.label
      color: Config.color("foreground", "#f5f5f7")
      font.family: Config.value(Config.font, "family", "Noto Sans")
      font.pixelSize: 9
      font.weight: Font.DemiBold
    }

    Text {
      id: chevron
      anchors.right: parent.right
      anchors.rightMargin: 7
      anchors.verticalCenter: parent.verticalCenter
      text: "⇕"
      color: Config.color("muted", "#98989d")
      font.family: Config.value(Config.font, "family", "Noto Sans")
      font.pixelSize: 7
    }

    MouseArea {
      id: pillMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: pill.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: pill.clicked()
    }
  }

  Flickable {
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight + 4
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: col
      width: parent.width
      spacing: 10

      Rectangle {
        width: parent.width
        height: mixerCol.implicitHeight + 8
        radius: 14
        color: Config.color("surface", "#2c2c2e")
        border.width: 1
        border.color: Config.color("islandHairline", "#1fffffff")

        Column {
          id: mixerCol
          x: 0
          y: 4
          width: parent.width
          spacing: 0

          // ----- Output selector -----
          Item {
            width: parent.width
            height: 32
            visible: page.outputs.length > 0

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: "󰕾"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 12
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: outputPill.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              elide: Text.ElideRight
              text: "Output"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 10
              font.weight: Font.DemiBold
            }

            OutputPill {
              id: outputPill
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              label: page.outputLabel(page.master)
              interactive: page.outputs.length > 1
              onClicked: page.cycleOutput()
            }
          }

          // ----- Output fader -----
          Item {
            width: parent.width
            height: 26
            visible: page.master !== null

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: page.master && page.master.muted ? "󰖁" : "󱄡"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 12
            }

            MixerSlider {
              id: masterSlider
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: masterPct.left
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              value: page.master ? Number(page.master.volume) : 0
              onCommitted: function(percent) {
                if (page.master) Sound.setSinkVolume(page.master.index, percent)
              }
            }

            Text {
              id: masterPct
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              width: 34
              horizontalAlignment: Text.AlignRight
              text: Math.round(masterSlider.shown) + "%"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 9
            }
          }

          // ----- System sounds selector -----
          Item {
            width: parent.width
            height: 30
            visible: page.outputs.length > 0

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: "󰂚"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 11
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: sysPill.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              elide: Text.ElideRight
              text: "System sounds"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 10
              font.weight: Font.DemiBold
            }

            OutputPill {
              id: sysPill
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              label: page.outputLabel(page.master) + (page.master && page.master.default ? " (current)" : "")
              interactive: page.outputs.length > 1
              onClicked: page.cycleOutput()
            }
          }

          // ----- Microphone selector + fader -----
          Item {
            width: parent.width
            height: 30
            visible: page.inputs.length > 0

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: "󰍬"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 12
            }

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: micPill.left
              anchors.rightMargin: 8
              anchors.verticalCenter: parent.verticalCenter
              text: "Microphone"
              color: Config.color("foreground", "#f5f5f7")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 10
              font.weight: Font.DemiBold
            }

            OutputPill {
              id: micPill
              anchors.right: parent.right
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              label: page.defaultInput && page.defaultInput.default ? "Default" : page.inputLabel(page.defaultInput)
              interactive: page.inputs.length > 1
              onClicked: {
                if (page.inputs.length < 2) return
                var current = 0
                for (var i = 0; i < page.inputs.length; i++) {
                  if (page.inputs[i].default) current = i
                }
                var next = page.inputs[(current + 1) % page.inputs.length]
                if (next) Sound.setDefaultSource(next.index)
              }
            }
          }

          Item {
            width: parent.width
            height: 26
            visible: page.defaultInput !== null

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: page.defaultInput && page.defaultInput.muted ? "󰖁" : "󰍬"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 12
            }

            MixerSlider {
              id: micSlider
              anchors.left: parent.left
              anchors.leftMargin: 40
              anchors.right: micPct.left
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              value: page.defaultInput ? Number(page.defaultInput.volume) : 0
              onCommitted: function(percent) {
                if (page.defaultInput) Sound.setSourceVolume(page.defaultInput.index, percent)
              }
            }

            Text {
              id: micPct
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              width: 34
              horizontalAlignment: Text.AlignRight
              text: Math.round(micSlider.shown) + "%"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 9
            }
          }

          Rectangle {
            width: parent.width - 20
            x: 10
            height: 1
            color: Config.color("islandHairline", "#1fffffff")
            visible: page.showApps && page.apps.length > 0
          }

          // ----- Per-app rows -----
          Repeater {
            model: page.showApps ? page.apps : []

            Item {
              id: appRow
              required property var modelData
              required property int index
              readonly property color tileColor: page.appColor(appRow.modelData.app)
              readonly property string outputLabel: page.streamOutputLabel(appRow.modelData)
              readonly property bool boosted: Math.round(Number(appRow.modelData.volume)) > 100
              width: mixerCol.width
              height: 58

              Rectangle {
                id: appIcon
                x: 12
                y: 7
                width: 30
                height: 30
                radius: 8
                color: appRow.tileColor

                Text {
                  anchors.centerIn: parent
                  text: page.appInitial(appRow.modelData.app)
                  color: "#ffffff"
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 13
                  font.weight: Font.Bold
                }

                Rectangle {
                  anchors.right: parent.right
                  anchors.bottom: parent.bottom
                  anchors.rightMargin: -2
                  anchors.bottomMargin: -2
                  width: 9
                  height: 9
                  radius: 4.5
                  color: appRow.modelData.muted ? "#8e8e93" : Config.color("success", "#30d158")
                  border.width: 1.5
                  border.color: Config.color("surface", "#2c2c2e")
                }
              }

              Text {
                anchors.left: appIcon.right
                anchors.leftMargin: 10
                anchors.right: appPill.left
                anchors.rightMargin: 8
                anchors.verticalCenter: appIcon.verticalCenter
                elide: Text.ElideRight
                text: appRow.modelData.app
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 11
                font.weight: Font.DemiBold
              }

              OutputPill {
                id: appPill
                anchors.right: appMore.left
                anchors.rightMargin: 4
                anchors.verticalCenter: appIcon.verticalCenter
                label: appRow.outputLabel
                onClicked: Sound.cycleStreamSink(appRow.modelData)
              }

              Text {
                id: appMore
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: appIcon.verticalCenter
                text: "⋯"
                color: Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 13
              }

              MixerSlider {
                id: appSlider
                anchors.left: parent.left
                anchors.leftMargin: 52
                anchors.right: appPct.left
                anchors.rightMargin: 6
                y: 34
                value: Number(appRow.modelData.volume)
                onCommitted: function(percent) { Sound.setStreamVolume(appRow.modelData.index, percent) }
              }

              Row {
                id: appPct
                anchors.right: parent.right
                anchors.rightMargin: 10
                y: 35
                spacing: 4

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: (appSlider.shown > 100 ? "⚡ " : "") + Math.round(appSlider.shown) + "%"
                  color: appSlider.shown > 100 ? Config.color("warning", "#ff9f0a") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 9
                  font.weight: appRow.boosted ? Font.DemiBold : Font.Normal
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  visible: Math.round(appSlider.shown) !== 100
                  text: "↺"
                  color: appSlider.shown > 100 ? Config.color("warning", "#ff9f0a") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 11

                  MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Sound.setStreamVolume(appRow.modelData.index, 100)
                  }
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  text: appRow.modelData.muted ? "󰖁" : "󰕾"
                  color: appRow.modelData.muted ? Config.color("accent", "#4c8dff") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 11

                  MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Sound.toggleStreamMute(appRow.modelData)
                  }
                }
              }
            }
          }

          Text {
            visible: page.showApps ? page.apps.length === 0 : true
            width: parent.width
            topPadding: 6
            bottomPadding: 12
            horizontalAlignment: Text.AlignHCenter
            text: "No apps playing — start audio to set its volume"
            color: Config.color("muted", "#98989d")
            font.family: Config.value(Config.font, "family", "Noto Sans")
            font.pixelSize: 9
          }

          Rectangle {
            width: parent.width - 20
            x: 10
            height: 1
            color: Config.color("islandHairline", "#1fffffff")
          }

          // ----- Options drawer -----
          Item {
            width: parent.width
            height: 32

            Text {
              anchors.left: parent.left
              anchors.leftMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: (page.showAdvanced ? "⌄" : "›") + "  Options"
              color: Config.color("muted", "#98989d")
              font.family: Config.value(Config.font, "family", "Noto Sans")
              font.pixelSize: 10
              font.weight: Font.DemiBold
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: page.showAdvanced = !page.showAdvanced
            }
          }

          Column {
            visible: page.showAdvanced
            width: parent.width
            spacing: 0
            bottomPadding: 8

            // Outputs
            Repeater {
              model: page.showOutputs ? page.outputs : []
              Item {
                required property var modelData
                width: mixerCol.width
                height: 30

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: 12
                  anchors.right: parent.right
                  anchors.rightMargin: 160
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                  text: (modelData.default ? "● " : "○ ") + modelData.description
                  color: modelData.default ? Config.color("foreground", "#f5f5f7") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                }

                Row {
                  anchors.right: parent.right
                  anchors.rightMargin: 10
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 4

                  HubButton {
                    implicitHeight: 22
                    label: Sound.isPreferred(modelData.name) ? "Preferred" : "Prefer"
                    selected: Sound.isPreferred(modelData.name)
                    onClicked: Sound.togglePrefer(modelData.name)
                  }
                  HubButton {
                    implicitHeight: 22
                    label: modelData.muted ? "Unmute" : "Mute"
                    onClicked: Sound.toggleSinkMute(modelData)
                  }
                }
              }
            }

            // Inputs
            Repeater {
              model: page.showInputs ? page.inputs : []
              Item {
                required property var modelData
                width: mixerCol.width
                height: 30

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: 12
                  anchors.right: parent.right
                  anchors.rightMargin: 100
                  anchors.verticalCenter: parent.verticalCenter
                  elide: Text.ElideRight
                  text: (modelData.default ? "● " : "○ ") + modelData.description
                  color: modelData.default ? Config.color("foreground", "#f5f5f7") : Config.color("muted", "#98989d")
                  font.family: Config.value(Config.font, "family", "Noto Sans")
                  font.pixelSize: 10
                }

                Row {
                  anchors.right: parent.right
                  anchors.rightMargin: 10
                  anchors.verticalCenter: parent.verticalCenter
                  spacing: 4

                  HubButton {
                    implicitHeight: 22
                    label: modelData.default ? "Default" : "Use"
                    selected: modelData.default
                    onClicked: Sound.setDefaultSource(modelData.index)
                  }
                  HubButton {
                    implicitHeight: 22
                    label: modelData.muted ? "Unmute" : "Mute"
                    onClicked: Sound.toggleSourceMute(modelData)
                  }
                }
              }
            }

            // Microphone controls
            Item {
              width: mixerCol.width
              height: 32

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Microphone control"
                color: Config.color("foreground", "#f5f5f7")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 10
              }

              Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton {
                  implicitHeight: 22
                  label: "Indicator: " + (Sound.micIndicator ? "On" : "Off")
                  selected: Sound.micIndicator
                  onClicked: Sound.toggleMicIndicator()
                }
                HubButton {
                  implicitHeight: 22
                  label: Sound.micMuted ? "Unmute Mic" : "Mute Mic"
                  selected: Sound.micMuted
                  onClicked: Sound.toggleMicMute()
                }
              }
            }

            // Drop volume
            Item {
              width: mixerCol.width
              height: 30

              Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "Lower volume when headphones disconnect · " + Sound.dropVolume + "%"
                color: Config.color("muted", "#98989d")
                font.family: Config.value(Config.font, "family", "Noto Sans")
                font.pixelSize: 9
              }

              Row {
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                HubButton { implicitHeight: 22; label: "−"; onClicked: Sound.setDropVolume(Math.max(0, Sound.dropVolume - 5)) }
                HubButton { implicitHeight: 22; label: "+"; onClicked: Sound.setDropVolume(Math.min(100, Sound.dropVolume + 5)) }
              }
            }
          }
        }
      }
    }
  }
}
