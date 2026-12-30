import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "."

PopupCard {
  id: root

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property real outputVolume: root.sink && root.sink.audio ? Math.max(0, Math.min(1, root.sink.audio.volume)) : 0
  readonly property bool outputMuted: !root.sink || !root.sink.audio || root.sink.audio.muted
  readonly property real inputVolume: root.source && root.source.audio ? Math.max(0, Math.min(1, root.source.audio.volume)) : 0
  readonly property bool inputMuted: !root.source || !root.source.audio || root.source.audio.muted

  property var sinkNodes: []
  property var sourceNodes: []

  function refreshNodes() {
    var nodes = Pipewire.nodes && Pipewire.nodes.values ? Pipewire.nodes.values : []
    var sinks = []
    var sources = []
    for (var i = 0; i < nodes.length; i++) {
      var node = nodes[i]
      if (!node || node.isStream) continue
      if (node.isSink) {
        sinks.push(node)
      } else if (node.audio) {
        sources.push(node)
      }
    }
    root.sinkNodes = sinks
    root.sourceNodes = sources
  }

  width: 340
  height: layout.implicitHeight + root.contentPadding * 2

  PwObjectTracker { objects: root.sinkNodes }
  PwObjectTracker { objects: root.sourceNodes }

  Timer {
    interval: 1000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refreshNodes()
  }

  ColumnLayout {
    id: layout
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.contentPadding
    anchors.leftMargin: root.contentPadding
    anchors.rightMargin: root.contentPadding
    spacing: 10

    Text {
      text: "Sound"
      color: Config.color("foreground", "#e6dfd1")
      font.family: Config.value(Config.font, "display", "DejaVu Serif")
      font.pixelSize: Config.value(Config.font, "titleSize", 16)
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 6

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          text: "Output"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }
        Item { Layout.fillWidth: true }
        Text {
          text: root.sink ? (root.sink.description || root.sink.name || "") : "No output"
          Layout.maximumWidth: 170
          elide: Text.ElideRight
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        BarButton {
          glyph: root.outputMuted ? "󰝟" : "󰕾"
          textColor: root.outputMuted ? Config.color("muted", "#9a9a9a") : Config.color("foreground", "#ffffff")
          onClicked: if (root.sink && root.sink.audio) root.sink.audio.muted = !root.sink.audio.muted
        }

        MiniSlider {
          Layout.fillWidth: true
          value: root.outputVolume
          onMoved: function(v) {
            if (root.sink && root.sink.audio) root.sink.audio.volume = v
          }
        }

        Text {
          Layout.preferredWidth: 36
          horizontalAlignment: Text.AlignRight
          text: Math.round(root.outputVolume * 100) + "%"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }

      Text {
        text: "Output devices"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }

      Repeater {
        model: root.sinkNodes

        Rectangle {
          id: sinkRow
          required property var modelData
          readonly property bool current: sinkRow.modelData === root.sink

          Layout.fillWidth: true
          implicitHeight: root.rowHeight
          radius: Config.value(Config.bar, "chipRadius", 3)
          color: hover.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent"

          Item {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.rowPadding
            width: root.iconSize
            height: root.iconSize

            Glyph {
              anchors.centerIn: parent
              text: sinkRow.current ? "󰄬" : ""
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 11)
            }
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.textInset
            anchors.right: parent.right
            anchors.rightMargin: root.rowPadding
            elide: Text.ElideRight
            text: sinkRow.modelData ? (sinkRow.modelData.description || sinkRow.modelData.name || "Output") : ""
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 12)
          }

          MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (sinkRow.modelData) Pipewire.preferredDefaultAudioSink = sinkRow.modelData
          }
        }
      }

      Text {
        visible: root.sinkNodes.length === 0
        text: "No audio outputs"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 12)
      }
    }

    Rectangle {
      Layout.fillWidth: true
      implicitHeight: 1
      color: Config.color("border", "#333333")
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 6

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          text: "Input"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }
        Item { Layout.fillWidth: true }
        Text {
          text: root.source ? (root.source.description || root.source.name || "") : "No input"
          Layout.maximumWidth: 170
          elide: Text.ElideRight
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        BarButton {
          glyph: "󰍬"
          textColor: root.inputMuted ? Config.color("muted", "#9a9a9a") : Config.color("foreground", "#ffffff")
          onClicked: if (root.source && root.source.audio) root.source.audio.muted = !root.source.audio.muted
        }

        MiniSlider {
          Layout.fillWidth: true
          value: root.inputVolume
          onMoved: function(v) {
            if (root.source && root.source.audio) root.source.audio.volume = v
          }
        }

        Text {
          Layout.preferredWidth: 36
          horizontalAlignment: Text.AlignRight
          text: Math.round(root.inputVolume * 100) + "%"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }

      Text {
        text: "Input devices"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }

      Repeater {
        model: root.sourceNodes

        Rectangle {
          id: sourceRow
          required property var modelData
          readonly property bool current: sourceRow.modelData === root.source

          Layout.fillWidth: true
          implicitHeight: root.rowHeight
          radius: Config.value(Config.bar, "chipRadius", 3)
          color: sourceHover.containsMouse ? Config.color("hoverFill", "#14ffffff") : "transparent"

          Item {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.rowPadding
            width: root.iconSize
            height: root.iconSize

            Glyph {
              anchors.centerIn: parent
              text: sourceRow.current ? "󰄬" : ""
              color: Config.color("accent", "#f04a32")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: Config.value(Config.font, "size", 11)
            }
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.textInset
            anchors.right: parent.right
            anchors.rightMargin: root.rowPadding
            elide: Text.ElideRight
            text: sourceRow.modelData ? (sourceRow.modelData.description || sourceRow.modelData.name || "Input") : ""
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 12)
          }

          MouseArea {
            id: sourceHover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (sourceRow.modelData) Pipewire.preferredDefaultAudioSource = sourceRow.modelData
          }
        }
      }

      Text {
        visible: root.sourceNodes.length === 0
        text: "No audio inputs"
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 12)
      }
    }
  }
}
