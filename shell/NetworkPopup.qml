import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import "."

PopupCard {
  id: root

  property var devices: []
  property var wifiDevice: null
  property var networks: []
  property var pendingNetwork: null
  property bool startedScan: false

  function refresh() {
    var values = Networking.devices && Networking.devices.values ? Networking.devices.values : []
    root.devices = values.slice()

    var wd = null
    for (var i = 0; i < values.length; i++) {
      if (values[i] && values[i].type === DeviceType.Wifi) {
        wd = values[i]
        break
      }
    }
    root.wifiDevice = wd
    if (wd && Networking.wifiEnabled && !wd.scannerEnabled) {
      wd.scannerEnabled = true
      root.startedScan = true
    }

    var nets = wd && wd.networks && wd.networks.values ? wd.networks.values.slice() : []
    nets.sort(function(a, b) {
      if (a.connected !== b.connected) return a.connected ? -1 : 1
      return (b.signalStrength || 0) - (a.signalStrength || 0)
    })
    root.networks = nets
  }

  function activate(network) {
    if (!network) return
    if (network.connected) {
      network.disconnect()
    } else if (network.known || network.security === WifiSecurityType.Open) {
      network.connect()
    } else {
      root.pendingNetwork = network
      passwordInput.text = ""
      passwordInput.forceActiveFocus()
    }
  }

  function submitPassword() {
    var network = root.pendingNetwork
    if (!network) return
    var psk = passwordInput.text
    passwordInput.text = ""
    root.pendingNetwork = null
    network.connectWithPsk(psk)
  }

  width: 340
  height: layout.implicitHeight + root.contentPadding * 2

  Component.onCompleted: root.refresh()
  Component.onDestruction: {
    if (root.startedScan && root.wifiDevice && root.wifiDevice.scannerEnabled) root.wifiDevice.scannerEnabled = false
  }

  Timer {
    interval: 2000
    running: true
    repeat: true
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
        text: "Network"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "display", "DejaVu Serif")
        font.pixelSize: Config.value(Config.font, "titleSize", 16)
      }
      Item { Layout.fillWidth: true }
      Text {
        text: Networking.connectivity === NetworkConnectivity.Full ? "online" : "offline"
        color: Networking.connectivity === NetworkConnectivity.Full
          ? Config.color("success", "#67b26f")
          : Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }
    }

    Text {
      text: "Ethernet"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 11)
    }

    Repeater {
      model: root.devices.filter(function(d) { return d && d.type === DeviceType.Wired })

      Item {
        id: wiredRow
        required property var modelData

        Layout.fillWidth: true
        implicitHeight: root.rowHeight

        Item {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: root.rowPadding
          width: root.iconSize
          height: root.iconSize

          Glyph {
            anchors.centerIn: parent
            text: wiredRow.modelData && wiredRow.modelData.connected ? "󰈀" : "󰈂"
            color: wiredRow.modelData && wiredRow.modelData.connected
              ? Config.color("success", "#67b26f")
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
          anchors.rightMargin: root.rowPadding
          elide: Text.ElideRight
          text: wiredRow.modelData
            ? (wiredRow.modelData.name + "  " + (wiredRow.modelData.connected ? (wiredRow.modelData.address || "connected") : "disconnected"))
            : ""
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
      }
    }

    Item {
      Layout.fillWidth: true
      implicitHeight: root.rowHeight
      visible: root.devices.filter(function(d) { return d && d.type === DeviceType.Wired }).length === 0

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "No wired device"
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

    MouseArea {
      Layout.fillWidth: true
      implicitHeight: root.rowHeight
      cursorShape: Qt.PointingHandCursor
      onClicked: Networking.wifiEnabled = !Networking.wifiEnabled

      RowLayout {
        anchors.fill: parent
        Text {
          text: "Wi-Fi"
          color: Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }
        Item { Layout.fillWidth: true }
        Rectangle {
          implicitWidth: 30
          implicitHeight: 16
          radius: 8
          color: Networking.wifiEnabled ? Config.color("accent", "#f04a32") : Config.color("border", "#333333")
          Rectangle {
            width: 12
            height: 12
            radius: 6
            anchors.verticalCenter: parent.verticalCenter
            x: Networking.wifiEnabled ? parent.width - width - 2 : 2
            color: Config.color("foreground", "#ffffff")
          }
        }
      }
    }

    Text {
      visible: !Networking.wifiEnabled
      text: "Wi-Fi is off"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 12)
    }

    Text {
      visible: Networking.wifiEnabled && root.wifiDevice === null
      text: "No Wi-Fi device"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 12)
    }

    Repeater {
      model: Networking.wifiEnabled ? root.networks : []

      Rectangle {
        id: netRow
        required property var modelData
        readonly property bool connected: netRow.modelData && netRow.modelData.connected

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
            text: netRow.modelData && netRow.modelData.security === WifiSecurityType.Open ? "󰌿" : "󰌾"
            color: netRow.connected ? Config.color("accent", "#f04a32") : Config.color("muted", "#9a9a9a")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 10)
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: root.textInset
          anchors.right: parent.right
          anchors.rightMargin: 74
          elide: Text.ElideRight
          text: netRow.modelData ? (netRow.modelData.name || "Hidden network") : ""
          color: netRow.connected ? Config.color("accent", "#f04a32") : Config.color("foreground", "#ffffff")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 12)
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          anchors.right: parent.right
          anchors.rightMargin: root.rowPadding
          text: netRow.modelData && netRow.modelData.stateChanging
            ? (netRow.connected ? "leaving" : "joining")
            : (netRow.connected ? "connected" : Math.round((netRow.modelData && netRow.modelData.signalStrength) || 0) + "%")
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 11)
        }

        MouseArea {
          id: hover
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.activate(netRow.modelData)
        }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      visible: root.pendingNetwork !== null
      spacing: 8

      Text {
        text: root.pendingNetwork ? "Password" : ""
        color: Config.color("muted", "#9a9a9a")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)
      }

      TextInput {
        id: passwordInput
        Layout.fillWidth: true
        color: Config.color("foreground", "#ffffff")
        echoMode: TextInput.Password
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 12)
        onAccepted: root.submitPassword()
      }

      Text {
        text: "Connect"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: Config.value(Config.font, "size", 11)

        MouseArea {
          anchors.fill: parent
          anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: root.submitPassword()
        }
      }
    }
  }
}
