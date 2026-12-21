import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// System monitor: one card per installed monitor Feature (CPU, GPU, memory,
// network, disk, power, connected devices, fans).
Item {
  id: page

  property var stats: ({})
  property bool failed: false

  readonly property bool showCpu: Features.isInstalled("monitorCPU")
  readonly property bool showGpu: Features.isInstalled("monitorGPU")
  readonly property bool showMemory: Features.isInstalled("monitorMemory")
  readonly property bool showNetwork: Features.isInstalled("monitorNetwork")
  readonly property bool showDisk: Features.isInstalled("monitorDisk")
  readonly property bool showPower: Features.isInstalled("monitorPower")
  readonly property bool showDevices: Features.isInstalled("connectedDevices")
  readonly property bool showFans: Features.isInstalled("fanControl")

  readonly property int cardCount: (page.showCpu ? 1 : 0) + (page.showGpu ? 1 : 0)
    + (page.showMemory ? 1 : 0) + (page.showNetwork ? 1 : 0) + (page.showDisk ? 1 : 0)
    + (page.showPower ? 1 : 0) + (page.showDevices ? 1 : 0) + (page.showFans ? 1 : 0)
  readonly property int totalHeight: page.cardCount * 58 + Math.max(0, page.cardCount - 1) * 6
    + (MonitorAlerts.alerts.length > 0 ? 18 : 0)
  readonly property int contentHeight: Math.min(342, Math.max(58, page.totalHeight))

  implicitHeight: page.contentHeight

  readonly property var rows: {
    var tick = Features.revision
    var out = []
    var stats = page.stats || ({})

    if (page.showCpu) {
      var c = stats.cpu || null
      out.push({
        id: "cpu", title: "CPU",
        value: c ? Math.round(c.percent || 0) + "%" : "—",
        detail: c ? ((c.cores || 0) + " cores"
          + (c.temp !== null && c.temp !== undefined ? " · " + c.temp + "°C" : "")
          + (c.load && c.load.length ? " · load " + Number(c.load[0]).toFixed(2) : "")) : "waiting for data",
        bar: c ? (c.percent || 0) / 100 : -1
      })
    }

    if (page.showGpu) {
      var g = stats.gpu || null
      var hasGpu = g && g.percent !== null && g.percent !== undefined
      out.push({
        id: "gpu", title: "GPU",
        value: hasGpu ? Math.round(g.percent) + "%"
          + (g.usedMb !== null && g.usedMb !== undefined ? "  " + page.fmtMb(g.usedMb) + " / " + page.fmtMb(g.totalMb) : "")
          : "unavailable",
        detail: hasGpu
          ? (g.temp !== null && g.temp !== undefined ? g.temp + "°C" : "no temperature sensor")
          : "no GPU sensor found",
        bar: hasGpu ? g.percent / 100 : -1
      })
    }

    if (page.showMemory) {
      var m = stats.memory || null
      out.push({
        id: "memory", title: "Memory",
        value: m ? m.percent + "%" : "—",
        detail: m ? page.fmtMb(m.usedMb) + " / " + page.fmtMb(m.totalMb)
          + (m.swapPercent ? " · swap " + m.swapPercent + "%" : "")
          + (m.pressure !== null && m.pressure !== undefined ? " · pressure " + Number(m.pressure).toFixed(1) : "")
          : "waiting for data",
        bar: m ? m.percent / 100 : -1
      })
    }

    if (page.showNetwork) {
      var n = stats.network || null
      out.push({
        id: "network", title: "Network",
        value: n ? "↓ " + page.fmtRate(n.rxBps) + "  ↑ " + page.fmtRate(n.txBps) : "—",
        detail: n ? "total " + page.fmtBytes((n.rxTotal || 0) + (n.txTotal || 0)) + (n.ip ? " · " + n.ip : "") : "waiting for data",
        bar: -1
      })
    }

    if (page.showDisk) {
      var disks = Array.isArray(stats.disk) ? stats.disk : []
      var first = disks.length ? disks[0] : null
      var parts = []
      for (var i = 0; i < disks.length; i++) {
        parts.push(disks[i].mount + " " + disks[i].usedGb + "/" + disks[i].totalGb + " GB")
      }
      out.push({
        id: "disk", title: "Disk",
        value: first ? first.percent + "%" : "—",
        detail: parts.length ? parts.join(" · ") : "waiting for data",
        bar: first ? first.percent / 100 : -1
      })
    }

    if (page.showPower) {
      var p = stats.power || null
      var present = p && p.present
      var extra = []
      if (present && p.timeLeft !== null && p.timeLeft !== undefined) extra.push(page.fmtDuration(p.timeLeft))
      if (present && p.health !== null && p.health !== undefined) extra.push("health " + p.health + "%")
      out.push({
        id: "power", title: "Power",
        value: present ? p.percent + "% · " + p.status : "no battery",
        detail: present ? (extra.length ? extra.join(" · ") : "on battery") : "mains powered",
        bar: present ? p.percent / 100 : -1
      })
    }

    if (page.showDevices) {
      var d = stats.devices || null
      var names = d && Array.isArray(d.names) ? d.names.slice(0, 3) : []
      out.push({
        id: "devices", title: "Devices",
        value: d ? d.count + (d.count === 1 ? " device" : " devices") : "—",
        detail: names.length ? names.join(" · ") : "none connected",
        bar: -1
      })
    }

    if (page.showFans) {
      var f = Array.isArray(stats.fans) ? stats.fans : []
      var fanNames = []
      for (var j = 0; j < Math.min(f.length, 3); j++) fanNames.push(f[j].name + " " + f[j].rpm + " rpm")
      out.push({
        id: "fans", title: "Fans",
        value: f.length ? f.length + (f.length === 1 ? " fan" : " fans") : "none",
        detail: fanNames.length ? fanNames.join(" · ") : "no fan sensors found",
        bar: -1
      })
    }

    return out
  }

  function sections() {
    var out = []
    if (page.showCpu) out.push("cpu")
    if (page.showGpu) out.push("gpu")
    if (page.showMemory) out.push("memory")
    if (page.showNetwork) out.push("network")
    if (page.showDisk) out.push("disk")
    if (page.showPower) out.push("power")
    if (page.showDevices) out.push("devices")
    if (page.showFans) out.push("fans")
    return out
  }

  function refresh() {
    var list = page.sections()
    if (!list.length || monProc.running) return
    monProc.command = [Config.platformDir + "/monitor", list.join(",")]
    monProc.running = true
  }

  function fmtMb(mb) {
    if (mb === null || mb === undefined) return "—"
    if (mb >= 1024) return (mb / 1024).toFixed(1) + " GB"
    return Math.round(mb) + " MB"
  }

  function fmtRate(bytes) {
    var n = Number(bytes) || 0
    if (n < 1024) return n + " B/s"
    if (n < 1048576) return (n / 1024).toFixed(1) + " KB/s"
    if (n < 1073741824) return (n / 1048576).toFixed(1) + " MB/s"
    return (n / 1073741824).toFixed(1) + " GB/s"
  }

  function fmtBytes(bytes) {
    var n = Number(bytes) || 0
    if (n < 1048576) return (n / 1024).toFixed(0) + " KB"
    if (n < 1073741824) return (n / 1048576).toFixed(0) + " MB"
    return (n / 1073741824).toFixed(1) + " GB"
  }

  function fmtDuration(seconds) {
    if (seconds === null || seconds === undefined) return ""
    var s = Math.max(0, Math.floor(seconds))
    var h = Math.floor(s / 3600)
    var m = Math.floor((s % 3600) / 60)
    return h > 0 ? h + "h " + (m < 10 ? "0" : "") + m + "m" : m + "m"
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: page.refresh()

  Process {
    id: monProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          page.stats = JSON.parse(text)
          page.failed = false
        } catch (e) {
          page.failed = true
        }
      }
    }
  }

  Timer {
    interval: 2000
    repeat: true
    running: page.visible
    onTriggered: page.refresh()
  }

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
      spacing: 6

      Text {
        visible: MonitorAlerts.alerts.length > 0
        width: parent.width
        elide: Text.ElideRight
        text: "alert: " + MonitorAlerts.alerts.map(function(item) { return item.text }).join(" · ")
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
        font.bold: true
      }

      Repeater {
        model: page.rows

        Rectangle {
          id: card
          required property var modelData
          width: cards.width
          height: 58
          radius: 12
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Column {
            x: 12
            y: 8
            width: parent.width - 24
            spacing: 3

            Item {
              width: parent.width
              height: 14

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: card.modelData.title
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }

              Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: card.modelData.value
                color: card.modelData.bar >= 0
                  ? Config.color("accent", "#f04a32")
                  : Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 10
                font.bold: true
              }
            }

            Text {
              width: parent.width
              elide: Text.ElideRight
              text: card.modelData.detail
              color: Config.color("muted", "#8b918f")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }

            Rectangle {
              visible: card.modelData.bar >= 0
              width: parent.width
              height: 3
              radius: 1.5
              color: Config.color("border", "#2a3035")

              Rectangle {
                width: parent.width * Math.max(0, Math.min(1, Number(card.modelData.bar) || 0))
                height: parent.height
                radius: 1.5
                color: Config.color("accent", "#f04a32")
              }
            }
          }
        }
      }
    }
  }
}
