import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import "."

PopupCard {
  id: root

  readonly property var adapter: Bluetooth.defaultAdapter
  property var devices: []
  property bool startedScan: false

  function refresh() {
    var values = Bluetooth.devices && Bluetooth.devices.values ? Bluetooth.devices.values : []
    var out = values.filter(function(d) {
      return d && (d.name || d.deviceName)
    }).slice()
    out.sort(function(a, b) {
      if (a.connected !== b.connected) return a.connected ? -1 : 1
      return String(a.name || a.deviceName).localeCompare(String(b.name || b.deviceName))
    })
    root.devices = out
  }

  width: 320
  height: layout.implicitHeight + root.contentPadding * 2

  Component.onCompleted: {
    root.refresh()
    if (root.adapter && root.adapter.enabled && !root.adapter.discovering) {
      root.adapter.discovering = true
      root.startedScan = true
    }
  }
  Component.onDestruction: {
    if (root.startedScan && root.adapter && root.adapter.discovering) root.adapter.discovering = false
  }

  Timer {
    interval: 1500
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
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

    RowLayout {
      Layout.fillWidth: true

      Text {
        text: "Bluetooth"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "display", "DejaVu Serif")
        font.pixelSize: Config.value(Config.font, "titleSize", 16)
      }
      Item { Layout.fillWidth: true }
      Text {
        text: !root.adapter ? "no adapter" : (root.adapter.enabled ? (root.adapter.discovering ? "scanning" : "on") : "off")
        color: root.adapter && root.adapter.enabled
          ? Config.color("accent", "#f04a32")
          : Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }
    }

    MouseArea {
      Layout.fillWidth: true
      implicitHeight: root.rowHeight
      enabled: root.adapter !== null
      cursorShape: Qt.PointingHandCursor
      onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled

      RowLayout {
        anchors.fill: parent
        Text {
          text: root.adapter && root.adapter.enabled ? "Adapter on" : "Adapter off"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
        Item { Layout.fillWidth: true }
        Rectangle {
          implicitWidth: 30
          implicitHeight: 16
          radius: 8
          color: root.adapter && root.adapter.enabled
            ? Config.color("accent", "#f04a32")
            : Config.color("border", "#333333")
          Rectangle {
            width: 12
            height: 12
            radius: 6
            anchors.verticalCenter: parent.verticalCenter
            x: root.adapter && root.adapter.enabled ? parent.width - width - 2 : 2
            color: Config.color("foreground", "#ffffff")
          }
        }
      }
    }

    Text {
      visible: !root.adapter
      text: "No Bluetooth adapter found"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 12)
    }

    Rectangle {
      visible: root.adapter !== null
      Layout.fillWidth: true
      implicitHeight: 1
      color: Config.color("border", "#333333")
    }

    Repeater {
      model: root.adapter && root.adapter.enabled ? root.devices : []

      Rectangle {
        id: deviceRow
        required property var modelData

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
            text: deviceRow.modelData && deviceRow.modelData.connected ? "󰂱" : "󰂯"
            color: deviceRow.modelData && deviceRow.modelData.connected
              ? Config.color("accent", "#f04a32")
              : Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 12)
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: root.textInset
          anchors.right: parent.right
          anchors.rightMargin: 80
          elide: Text.ElideRight
          text: deviceRow.modelData ? (deviceRow.modelData.name || deviceRow.modelData.deviceName) : ""
          color: deviceRow.modelData && deviceRow.modelData.connected
            ? Config.color("accent", "#f04a32")
            : Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.right: parent.right
          anchors.rightMargin: root.rowPadding
          text: !deviceRow.modelData ? ""
            : deviceRow.modelData.connected ? "connected"
            : deviceRow.modelData.paired || deviceRow.modelData.bonded ? "paired"
            : "available"
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }

        MouseArea {
          id: hover
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            var device = deviceRow.modelData
            if (!device) return
            if (device.connected) device.disconnect()
            else if (device.paired || device.bonded) device.connect()
            else device.pair()
          }
        }
      }
    }

    Text {
      visible: root.adapter && root.adapter.enabled && root.devices.length === 0
      text: "No devices yet"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 12)
    }
  }
}
