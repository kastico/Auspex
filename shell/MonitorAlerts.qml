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
  property int cpuStreak: 0

  readonly property bool wanted: Features.isInstalled("monitorCPU") || Features.isInstalled("monitorGPU")
    || Features.isInstalled("monitorMemory") || Features.isInstalled("monitorDisk")
    || Features.isInstalled("monitorPower")

  function sections() {
    var out = []
    if (Features.isInstalled("monitorCPU")) out.push("cpu")
    if (Features.isInstalled("monitorGPU")) out.push("gpu")
    if (Features.isInstalled("monitorMemory")) out.push("memory")
    if (Features.isInstalled("monitorDisk")) out.push("disk")
    if (Features.isInstalled("monitorPower")) out.push("power")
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

  function handle(data) {
    var active = []
    if (Features.isInstalled("monitorCPU")) {
      var cpu = data.cpu || {}
      if (Number(cpu.percent) >= 90) root.cpuStreak += 1
      else root.cpuStreak = 0
      if (root.cpuStreak >= 2) {
        active.push({ id: "cpu", text: "CPU at " + Math.round(Number(cpu.percent)) + "% · sustained load" })
      }
      if (cpu.temp !== null && cpu.temp !== undefined && Number(cpu.temp) >= 88) {
        active.push({ id: "cpu-temp", text: "CPU hot: " + cpu.temp + "°C" })
      }
    }
    if (Features.isInstalled("monitorGPU")) {
      var gpu = data.gpu || {}
      if (gpu.temp !== null && gpu.temp !== undefined && Number(gpu.temp) >= 88) {
        active.push({ id: "gpu-temp", text: "GPU hot: " + gpu.temp + "°C" })
      }
    }
    if (Features.isInstalled("monitorMemory")) {
      var memory = data.memory || {}
      var pressure = memory.pressure !== null && memory.pressure !== undefined ? Number(memory.pressure) : 0
      if (Number(memory.percent) >= 90 || pressure >= 10) {
        active.push({ id: "memory", text: "Memory pressure high · " + Number(memory.percent) + "% used" })
      }
    }
    if (Features.isInstalled("monitorDisk")) {
      var disks = Array.isArray(data.disk) ? data.disk : []
      for (var i = 0; i < disks.length; i++) {
        if (Number(disks[i].percent) >= 90) {
          active.push({ id: "disk:" + disks[i].mount, text: "Disk " + disks[i].mount + " at " + disks[i].percent + "%" })
        }
      }
    }
    if (Features.isInstalled("monitorPower")) {
      var power = data.power || {}
      if (power.present && Number(power.percent) <= 15
          && String(power.status || "").toLowerCase().indexOf("discharg") >= 0) {
        active.push({ id: "battery", text: "Battery at " + power.percent + "%" })
      }
    }

    var seen = {}
    for (var k = 0; k < active.length; k++) {
      seen[active[k].id] = true
      if (!root.lastAlertIds[active[k].id]) Companion.react("curious", active[k].text)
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

  property Timer poll: Timer {
    interval: 8000
    repeat: true
    running: root.wanted
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  onWantedChanged: if (!root.wanted) {
    root.alerts = []
    root.lastAlertIds = ({})
    root.cpuStreak = 0
  }

  property Connections featuresWatch: Connections {
    target: Features
    function onRevisionChanged() { root.ensure() }
  }
}
