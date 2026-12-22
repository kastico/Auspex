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
  property bool settingsOpen: false
  property string speedTest: ""
  property string speedNote: ""
  property bool speedRunning: false
  property string fanNote: ""
  readonly property var controllableFans: {
    var list = page.stats && Array.isArray(page.stats.fans) ? page.stats.fans : []
    var out = []
    for (var i = 0; i < list.length; i++) {
      if (list[i] && list[i].hwmon && list[i].index !== undefined && list[i].pwm !== undefined) out.push(list[i])
    }
    return out
  }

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
  readonly property int contentHeight: Math.min(342, Math.max(58, cards.implicitHeight))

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
          + (Array.isArray(c.corePercent) && c.corePercent.length > 1
            ? " · peak " + Math.max.apply(null, c.corePercent) + "%" : "")
          + (c.temp !== null && c.temp !== undefined ? " · " + c.temp + "°C" : "")
          + (c.load && c.load.length ? " · load " + Number(c.load[0]).toFixed(2) : "")) : "waiting for data",
        bar: c ? (c.percent || 0) / 100 : -1,
        hist: stats.history && Array.isArray(stats.history.cpu) ? stats.history.cpu : []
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
        bar: m ? m.percent / 100 : -1,
        hist: stats.history && Array.isArray(stats.history.memory) ? stats.history.memory : []
      })
    }

    if (page.showNetwork) {
      var n = stats.network || null
      out.push({
        id: "network", title: "Network",
        value: n ? "↓ " + page.fmtRate(n.rxBps) + "  ↑ " + page.fmtRate(n.txBps) : "—",
        detail: n ? "total " + page.fmtBytes((n.rxTotal || 0) + (n.txTotal || 0)) + (n.ip ? " · " + n.ip : "")
          + (page.speedTest !== "" ? " · speed " + page.speedTest : "")
          + (page.speedNote !== "" ? " · " + page.speedNote : "") : "waiting for data",
        bar: -1,
        hist: stats.history && Array.isArray(stats.history.netRx) ? stats.history.netRx : []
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
        detail: (parts.length ? parts.join(" · ") : "waiting for data")
          + (first && first.ioReadBps !== undefined
            ? " · R " + page.fmtRate(first.ioReadBps) + " W " + page.fmtRate(first.ioWriteBps) : ""),
        bar: first ? first.percent / 100 : -1
      })
    }

    if (page.showPower) {
      var p = stats.power || null
      var present = p && p.present
      var extra = []
      if (present && p.timeLeft !== null && p.timeLeft !== undefined) extra.push(page.fmtDuration(p.timeLeft))
      if (present && p.health !== null && p.health !== undefined) extra.push("health " + p.health + "%")
      var hungry = stats.energy && Array.isArray(stats.energy.apps) ? stats.energy.apps : []
      if (hungry.length) extra.push("top " + hungry[0].name + " " + hungry[0].percent + "%")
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
      for (var j = 0; j < Math.min(f.length, 3); j++) {
        fanNames.push(f[j].name + " " + f[j].rpm + " rpm"
          + (f[j].pwm !== undefined ? " (" + f[j].pwm + "%)" : ""))
      }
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
    if (page.showPower) {
      out.push("power")
      out.push("energy")
    }
    if (page.showDevices) out.push("devices")
    if (page.showFans) out.push("fans")
    out.push("history")
    return out
  }

  function setFan(fan, value) {
    if (!fan || !fan.hwmon) return
    if (fanProc.running) return
    page.fanNote = "setting fan…"
    fanProc.command = [Config.platformDir + "/monitor", "fan", "set", String(fan.hwmon),
                       String(fan.index), String(value)]
    fanProc.running = true
  }

  function runSpeedTest() {
    if (page.speedRunning) return
    page.speedRunning = true
    page.speedNote = "testing…"
    speedProc.command = [Config.platformDir + "/monitor", "speedtest"]
    speedProc.running = true
  }

  function cycleSetting(key, values) {
    var current = MonitorAlerts.config[key]
    var idx = values.indexOf(current)
    var next = values[(idx + 1) % values.length]
    MonitorAlerts.setSetting(key, next)
  }

  function fmtCooldown(seconds) {
    var s = Number(seconds || 0)
    if (s === 0) return "off"
    if (s < 60) return s + "s"
    return Math.round(s / 60) + "m"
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

  Process {
    id: fanProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.fanNote = data.ok ? "fan updated" : (data.error || "could not set fan")
        } catch (e) {
          page.fanNote = "could not set fan"
        }
        page.refresh()
      }
    }
  }

  Process {
    id: speedProc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        page.speedRunning = false
        try {
          var data = JSON.parse(text)
          if (data.ok) {
            page.speedTest = data.mbps + " Mbps"
            page.speedNote = ""
          } else {
            page.speedNote = data.error || "speed test failed"
          }
        } catch (e) {
          page.speedNote = "speed test failed"
        }
      }
    }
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

      Item {
        width: parent.width
        height: 24

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "SYSTEM MONITOR"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        HubButton {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          implicitHeight: 22
          label: "Alerts"
          selected: page.settingsOpen
          onClicked: page.settingsOpen = !page.settingsOpen
        }
      }

      Rectangle {
        visible: page.settingsOpen
        width: parent.width
        height: visible ? alertSettings.implicitHeight + 16 : 0
        radius: 10
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          id: alertSettings
          x: 8
          y: 8
          width: parent.width - 16
          spacing: 5

          Row {
            spacing: 5

            HubButton {
              implicitHeight: 22
              label: "CPU " + MonitorAlerts.config.cpuPercent + "%"
              onClicked: page.cycleSetting("cpuPercent", [50, 70, 80, 90, 95])
            }

            HubButton {
              implicitHeight: 22
              label: "CPU temp " + MonitorAlerts.config.cpuTemp + "°"
              onClicked: page.cycleSetting("cpuTemp", [60, 70, 80, 88, 95])
            }

            HubButton {
              implicitHeight: 22
              label: "GPU temp " + MonitorAlerts.config.gpuTemp + "°"
              onClicked: page.cycleSetting("gpuTemp", [60, 70, 80, 88, 95])
            }

            HubButton {
              implicitHeight: 22
              label: "RAM " + MonitorAlerts.config.memoryPercent + "%"
              onClicked: page.cycleSetting("memoryPercent", [60, 70, 80, 90, 95])
            }
          }

          Row {
            spacing: 5

            HubButton {
              implicitHeight: 22
              label: "Disk " + MonitorAlerts.config.diskPercent + "%"
              onClicked: page.cycleSetting("diskPercent", [75, 80, 90, 95])
            }

            HubButton {
              implicitHeight: 22
              label: "Battery " + MonitorAlerts.config.batteryPercent + "%"
              onClicked: page.cycleSetting("batteryPercent", [5, 10, 15, 20])
            }

            HubButton {
              implicitHeight: 22
              label: "cooldown " + page.fmtCooldown(MonitorAlerts.config.cooldownSeconds)
              onClicked: page.cycleSetting("cooldownSeconds", [0, 60, 300, 600, 1800])
            }

            HubButton {
              implicitHeight: 22
              label: "notify " + (MonitorAlerts.config.notify !== false ? "on" : "off")
              selected: MonitorAlerts.config.notify !== false
              onClicked: MonitorAlerts.setSetting("notify", MonitorAlerts.config.notify === false ? "on" : "off")
            }
          }

          Row {
            spacing: 5

            HubButton {
              implicitHeight: 22
              label: "pill: " + String(MonitorAlerts.config.pillReadout || "off")
              onClicked: page.cycleSetting("pillReadout", ["off", "cpu", "memory", "network", "power"])
            }

            Repeater {
              model: [
                { id: "cpu", label: "cpu" },
                { id: "gpu", label: "gpu" },
                { id: "memory", label: "ram" },
                { id: "disk", label: "disk" },
                { id: "power", label: "batt" }
              ]

              HubButton {
                required property var modelData
                implicitHeight: 22
                label: modelData.label
                selected: (MonitorAlerts.config.enabled || []).indexOf(modelData.id) >= 0
                onClicked: MonitorAlerts.toggleMetric(modelData.id)
              }
            }
          }
        }
      }

      Text {
        visible: MonitorAlerts.alerts.length > 0
        width: parent.width
        elide: Text.ElideRight
        text: "Alert: " + MonitorAlerts.alerts.map(function(item) { return item.text }).join(" · ")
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
          height: 62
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

              HubButton {
                visible: card.modelData.id === "network"
                anchors.right: valueText.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                implicitHeight: 18
                label: page.speedRunning ? "Testing…" : "Test Speed"
                enabled: !page.speedRunning
                onClicked: page.runSpeedTest()
              }

              Text {
                id: valueText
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

            Canvas {
              id: spark
              readonly property var hist: Array.isArray(card.modelData.hist) ? card.modelData.hist : []
              visible: hist.length > 1
              width: parent.width
              height: 12
              onHistChanged: requestPaint()
              onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (hist.length < 2) return
                var maxValue = 1
                for (var i = 0; i < hist.length; i++) if (Number(hist[i]) > maxValue) maxValue = Number(hist[i])
                ctx.strokeStyle = Config.color("accent", "#f04a32")
                ctx.lineWidth = 1.5
                ctx.beginPath()
                for (var j = 0; j < hist.length; j++) {
                  var x = width * j / (hist.length - 1)
                  var y = height - 1 - (height - 2) * (Number(hist[j]) / maxValue)
                  if (j === 0) ctx.moveTo(x, y)
                  else ctx.lineTo(x, y)
                }
                ctx.stroke()
              }
            }

            Rectangle {
              visible: spark.visible === false && card.modelData.bar >= 0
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

      Rectangle {
        visible: page.showFans && page.controllableFans.length > 0
        width: parent.width
        height: visible ? fansCol.implicitHeight + 16 : 0
        radius: 10
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          id: fansCol
          x: 10
          y: 8
          width: parent.width - 20
          spacing: 5

          Text {
            text: "FAN CONTROL" + (page.fanNote !== "" ? " · " + page.fanNote : "")
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          Repeater {
            model: page.controllableFans.slice(0, 2)

            Row {
              required property var modelData
              width: fansCol.width
              spacing: 6

              Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 150
                elide: Text.ElideRight
                text: (modelData.name || "fan") + " · " + modelData.pwm + "%"
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }

              HubButton {
                implicitHeight: 22
                label: "−"
                onClicked: page.setFan(modelData, Math.max(0, Number(modelData.pwm) - 10))
              }

              HubButton {
                implicitHeight: 22
                label: "+"
                onClicked: page.setFan(modelData, Math.min(100, Number(modelData.pwm) + 10))
              }

              HubButton {
                implicitHeight: 22
                label: "auto"
                onClicked: page.setFan(modelData, "auto")
              }
            }
          }
        }
      }
    }
  }
}
