import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

// Wireless accessories and their battery from UPower, with a one-time low
// battery alert at 20%.
Item {
  id: page

  property var devices: []
  property var warned: ({})
  readonly property var lowDevices: {
    var out = []
    for (var i = 0; i < page.devices.length; i++) {
      if (Number(page.devices[i].percent) <= 20) out.push(page.devices[i])
    }
    return out
  }

  readonly property int shown: Math.min(page.devices.length, 4)
  readonly property int warningHeight: page.lowDevices.length > 0 ? 34 + page.lowDevices.length * 20 : 0
  readonly property int contentHeight: page.devices.length === 0
    ? 108
    : 26 + page.warningHeight + page.shown * 48 + 8

  implicitHeight: page.contentHeight

  function refresh() {
    if (!accProc.running) accProc.running = true
  }

  function stateText(state) {
    switch (Number(state)) {
    case 1: return "charging"
    case 2: return "discharging"
    case 4: return "full"
    default: return "battery"
    }
  }

  function checkWarnings() {
    var next = {}
    for (var key in page.warned) next[key] = page.warned[key]
    var changed = false
    for (var i = 0; i < page.devices.length; i++) {
      var device = page.devices[i]
      if (!device || Number(device.percent) > 20) continue
      if (next[device.key]) continue
      next[device.key] = true
      changed = true
      Companion.react("curious", device.name + " battery " + device.percent + "%")
      Quickshell.execDetached(["notify-send", "-a", "Auspex", "Low accessory battery",
                               device.name + " at " + device.percent + "%"])
    }
    if (changed) page.warned = next
  }

  onDevicesChanged: page.checkWarnings()
  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: accProc
    command: [Config.platformDir + "/accessories"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.devices = Array.isArray(data.devices) ? data.devices : []
        } catch (e) {
          page.devices = []
        }
      }
    }
  }

  Timer {
    interval: 15000
    repeat: true
    running: page.visible
    onTriggered: page.refresh()
  }

  // Empty state
  RowLayout {
    visible: page.devices.length === 0
    anchors.fill: parent
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Text {
        anchors.centerIn: parent
        text: "󰁹"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 17
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: "no accessories"
        color: Config.color("foreground", "#e6dfd1")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: "wireless mice, keyboards and headsets show up here"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  // List
  Column {
    visible: page.devices.length > 0
    width: parent.width
    spacing: 6

    Rectangle {
      visible: page.lowDevices.length > 0
      width: parent.width
      height: page.warningHeight
      radius: 12
      color: Config.color("islandSurface", "#12e6dfd1")
      border.width: 1
      border.color: Config.color("islandHairlineStrong", "#4df04a32")

      Column {
        x: 10
        y: 8
        width: parent.width - 20
        spacing: 4

        Text {
          text: "low battery"
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }

        Repeater {
          model: page.lowDevices

          Text {
            required property var modelData
            width: parent.width
            elide: Text.ElideRight
            text: modelData.name + " · " + modelData.percent + "%"
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
          }
        }
      }
    }

    Text {
      width: parent.width
      text: "accessories · " + page.devices.length
      color: Config.color("muted", "#8b918f")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: 9
      font.bold: true
    }

    Flickable {
      width: parent.width
      height: page.shown * 48
      clip: true
      contentWidth: width
      contentHeight: deviceColumn.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height

      Column {
        id: deviceColumn
        width: parent.width
        spacing: 6

        Repeater {
          model: page.devices

          Rectangle {
            id: deviceRow
            required property var modelData
            readonly property bool low: Number(deviceRow.modelData.percent) <= 20
            width: deviceColumn.width - 8
            height: 42
            radius: 10
            color: Config.color("islandSurface", "#12e6dfd1")
            border.width: 1
            border.color: deviceRow.low
              ? Config.color("islandHairlineStrong", "#4df04a32")
              : Config.color("islandHairline", "#26f04a32")

            Rectangle {
              id: deviceIcon
              anchors.left: parent.left
              anchors.leftMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              width: 28
              height: 28
              radius: 8
              color: Config.color("islandTile", "#0dffffff")

              Text {
                anchors.centerIn: parent
                text: "󰁹"
                color: Config.color("accent", "#f04a32")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 12
              }
            }

            Column {
              anchors.left: deviceIcon.right
              anchors.leftMargin: 10
              anchors.right: percentText.left
              anchors.rightMargin: 10
              anchors.verticalCenter: parent.verticalCenter
              spacing: 1

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: deviceRow.modelData.name || ""
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                width: parent.width
                elide: Text.ElideRight
                text: page.stateText(deviceRow.modelData.state)
                color: Config.color("muted", "#8b918f")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }

            Text {
              id: percentText
              anchors.right: parent.right
              anchors.rightMargin: 12
              anchors.verticalCenter: parent.verticalCenter
              text: deviceRow.modelData.percent + "%"
              color: deviceRow.low
                ? Config.color("accent", "#f04a32")
                : Config.color("foreground", "#e6dfd1")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 11
              font.bold: true
            }
          }
        }
      }
    }
  }
}
