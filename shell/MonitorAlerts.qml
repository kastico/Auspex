pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Threshold alerts for the System monitor Features: sustained CPU load, high
// CPU/GPU temperatures, memory pressure, low disk space and low battery. Polls
// the monitor adapter in the background and notifies on new alerts.
QtObject {
  id: root

  property var alerts: []
  property var lastAlertIds: ({})
  property var lastFired: ({})
  property var latest: ({})
  property int cpuStreak: 0
  property var config: ({
    "cpuPercent": 90,
    "cpuTemp": 88,
    "gpuTemp": 88,
    "memoryPercent": 90,
    "memoryPressure": 10,
    "diskPercent": 90,
    "batteryPercent": 15,
    "cooldownSeconds": 300,
    "notify": true,
    "enabled": ["cpu", "gpu", "memory", "disk", "power"],
    "pillReadout": "off"
  })

  readonly property bool wanted: Features.isInstalled("monitorCPU") || Features.isInstalled("monitorGPU")
    || Features.isInstalled("monitorMemory") || Features.isInstalled("monitorDisk")
    || Features.isInstalled("monitorNetwork") || Features.isInstalled("monitorPower")
    || root.readoutMode !== "off"
  readonly property string readoutMode: String(root.config.pillReadout || "off")
  readonly property string readoutText: root.computeReadout()

  function computeReadout() {
    var mode = root.readoutMode
    var data = root.latest || ({})
    if (mode === "cpu" && data.cpu) return "CPU " + Math.round(Number(data.cpu.percent) || 0) + "%"
    if (mode === "memory" && data.memory) return "RAM " + Math.round(Number(data.memory.percent) || 0) + "%"
    if (mode === "power" && data.power && data.power.present) {
      return Math.round(Number(data.power.percent) || 0) + "%"
    }
    if (mode === "network" && data.network) {
      var bps = Number(data.network.rxBps) || 0
      var text = bps < 1024 ? bps + " B/s"
        : (bps < 1048576 ? (bps / 1024).toFixed(0) + " KB/s"
          : (bps < 1073741824 ? (bps / 1048576).toFixed(1) + " MB/s" : (bps / 1073741824).toFixed(1) + " GB/s"))
      return "↓ " + text
    }
    return ""
  }

  function metricEnabled(name) {
    var list = root.config.enabled || []
    if (!Array.isArray(list) || list.length === 0) return true
    return list.indexOf(name) >= 0
  }

  function sections() {
    var out = []
    if (Features.isInstalled("monitorCPU") || root.readoutMode === "cpu") out.push("cpu")
    if (Features.isInstalled("monitorGPU")) out.push("gpu")
    if (Features.isInstalled("monitorMemory") || root.readoutMode === "memory") out.push("memory")
    if (Features.isInstalled("monitorNetwork") || root.readoutMode === "network") out.push("network")
    if (Features.isInstalled("monitorDisk")) out.push("disk")
    if (Features.isInstalled("monitorPower") || root.readoutMode === "power") out.push("power")
    return out
  }

  function refresh() {
    var list = root.sections()
    if (!list.length || proc.running) return
    proc.command = [Config.platformDir + "/monitor", list.join(",")]
    proc.running = true
  }

  function ensure() {
    if (root.wanted) root.refresh()
  }

  function loadConfig() {
    if (!configProc.running) configProc.running = true
  }

  function setSetting(key, value) {
    var next = {}
    for (var k in root.config) next[k] = root.config[k]
    if (key === "enabled") next.enabled = value
    else next[key] = value
    root.config = next
    configSetProc.command = [Config.platformDir + "/monitor", "config", "set", String(key),
                             Array.isArray(value) ? value.join(",") : String(value)]
    if (!configSetProc.running) configSetProc.running = true
  }

  function toggleMetric(name) {
    var list = (root.config.enabled || []).slice()
    var idx = list.indexOf(name)
    if (idx >= 0) list.splice(idx, 1)
    else list.push(name)
    root.setSetting("enabled", list)
  }

  function fire(alert) {
    var now = Date.now()
    var cooldown = Number(root.config.cooldownSeconds || 0) * 1000
    var last = Number(root.lastFired[alert.id] || 0)
    if (cooldown > 0 && now - last < cooldown) return
    root.lastFired[alert.id] = now
    Companion.react("curious", alert.text)
    if (root.config.notify !== false) {
      Quickshell.execDetached(["notify-send", "-a", "Auspex", "System monitor", alert.text])
    }
  }

  function handle(data) {
    root.latest = data || ({})
    var cfg = root.config
    var active = []
    if (Features.isInstalled("monitorCPU") && root.metricEnabled("cpu")) {
      var cpu = data.cpu || {}
      if (Number(cpu.percent) >= Number(cfg.cpuPercent)) root.cpuStreak += 1
      else root.cpuStreak = 0
      if (root.cpuStreak >= 2) {
        active.push({ id: "cpu", text: "CPU at " + Math.round(Number(cpu.percent)) + "% · sustained load" })
      }
      if (cpu.temp !== null && cpu.temp !== undefined && Number(cpu.temp) >= Number(cfg.cpuTemp)) {
        active.push({ id: "cpu-temp", text: "CPU hot: " + cpu.temp + "°C" })
      }
    }
    if (Features.isInstalled("monitorGPU") && root.metricEnabled("gpu")) {
      var gpu = data.gpu || {}
      if (gpu.temp !== null && gpu.temp !== undefined && Number(gpu.temp) >= Number(cfg.gpuTemp)) {
        active.push({ id: "gpu-temp", text: "GPU hot: " + gpu.temp + "°C" })
      }
    }
    if (Features.isInstalled("monitorMemory") && root.metricEnabled("memory")) {
      var memory = data.memory || {}
      var pressure = memory.pressure !== null && memory.pressure !== undefined ? Number(memory.pressure) : 0
      if (Number(memory.percent) >= Number(cfg.memoryPercent) || pressure >= Number(cfg.memoryPressure)) {
        active.push({ id: "memory", text: "Memory pressure high · " + Number(memory.percent) + "% used" })
      }
    }
    if (Features.isInstalled("monitorDisk") && root.metricEnabled("disk")) {
      var disks = Array.isArray(data.disk) ? data.disk : []
      for (var i = 0; i < disks.length; i++) {
        if (Number(disks[i].percent) >= Number(cfg.diskPercent)) {
          active.push({ id: "disk:" + disks[i].mount, text: "Disk " + disks[i].mount + " at " + disks[i].percent + "%" })
        }
      }
    }
    if (Features.isInstalled("monitorPower") && root.metricEnabled("power")) {
      var power = data.power || {}
      if (power.present && Number(power.percent) <= Number(cfg.batteryPercent)
          && String(power.status || "").toLowerCase().indexOf("discharg") >= 0) {
        active.push({ id: "battery", text: "Battery at " + power.percent + "%" })
      }
    }

    var seen = {}
    for (var k = 0; k < active.length; k++) {
      seen[active[k].id] = true
      if (!root.lastAlertIds[active[k].id]) root.fire(active[k])
    }
    root.lastAlertIds = seen
    root.alerts = active
  }

  property Process proc: Process {
    id: proc
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.handle(JSON.parse(text))
        } catch (e) {}
      }
    }
  }

  property Process configProc: Process {
    command: [Config.platformDir + "/monitor", "config", "get"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && typeof data === "object") root.config = data
        } catch (e) {}
      }
    }
  }

  property Process configSetProc: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && typeof data === "object") root.config = data
        } catch (e) {}
      }
    }
  }

  property Timer poll: Timer {
    interval: 8000
    repeat: true
    running: root.wanted
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Component.onCompleted: root.loadConfig()

  onWantedChanged: if (!root.wanted) {
    root.alerts = []
    root.lastAlertIds = ({})
    root.cpuStreak = 0
    root.latest = ({})
    root.loadConfig()
  }

  property Connections featuresWatch: Connections {
    target: Features
    function onRevisionChanged() { root.ensure() }
  }
}
