pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

// One poller for data every screen shares. Every screen instantiates the whole
// bar, Island and widget set, so polling from the widgets would run the same
// process N times per monitor. Widgets, Island pages and popups read these
// properties instead and stay stateless.
QtObject {
  id: root

  property var stats: ({ cpu: 0, ram: { percent: 0, usedMb: 0, totalMb: 0 }, gpu: { percent: null } })
  property var agents: []
  property var sandboxes: []
  property var aiProviders: []
  property string workspaceMode: "dwindle"
  property int workspaceId: -1

  readonly property bool agentsLive: root.agents.some(function(a) {
    return a && (a.status === "working" || a.status === "running" || a.status === "attention")
  })

  function refreshAgents() {
    if (!agentsProc.running) agentsProc.running = true
  }

  function refreshSandboxes() {
    if (!sandboxProc.running) sandboxProc.running = true
  }

  function refreshWorkspaceMode() {
    if (root.workspaceId < 0 || modeProc.running) return
    modeProc.command = [Config.platformDir + "/workspace-mode", "current", String(root.workspaceId)]
    modeProc.running = true
  }

  function cycleWorkspaceMode() {
    if (root.workspaceId < 0 || cycleProc.running) return
    cycleProc.command = [Config.platformDir + "/workspace-mode", "cycle", String(root.workspaceId)]
    cycleProc.running = true
  }

  // CPU/RAM/GPU for the bar widget, the Island tools page and the popup.
  // One caller also keeps the CPU sample in platform/system-stats honest.
  property Process statsProc: Process {
    command: [Config.platformDir + "/system-stats"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.stats = JSON.parse(text) } catch (e) {}
      }
    }
  }

  property Timer statsTimer: Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!root.statsProc.running) root.statsProc.running = true
  }

  // Coding agent sessions: poll fast while something is live, slow when idle.
  property Process agentsProc: Process {
    command: [Config.platformDir + "/agents"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && Array.isArray(data.agents)) root.agents = data.agents
        } catch (e) {
          console.warn("Auspex: invalid agents JSON: " + e)
        }
      }
    }
  }

  property Timer agentsTimer: Timer {
    interval: root.agentsLive ? 2000 : 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refreshAgents()
  }

  // Sandboxes are refreshed on demand (bar popup, Workbench page), not polled.
  property Process sandboxProc: Process {
    command: [Config.platformDir + "/sandbox", "list", "--json"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          if (data && Array.isArray(data.sandboxes)) root.sandboxes = data.sandboxes
        } catch (e) {
          console.warn("Auspex: invalid sandbox list: " + e)
        }
      }
    }
  }

  // Workspace layout mode, shared by every screen's workspace chip.
  property Process modeProc: Process {
    stdout: StdioCollector {
      onStreamFinished: {
        var mode = text.trim()
        if (mode) root.workspaceMode = mode
      }
    }
  }

  property Process cycleProc: Process {
    stdout: StdioCollector {
      onStreamFinished: {
        var mode = text.trim()
        if (mode) root.workspaceMode = mode
      }
    }
  }

  property Timer modeTimer: Timer {
    interval: 4000
    running: root.workspaceId >= 0
    repeat: true
    onTriggered: root.refreshWorkspaceMode()
  }

  // Provider usage for the bar chip and its popup.
  property Process aiProc: Process {
    command: [Config.platformDir + "/ai-usage"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          root.aiProviders = data && data.providers ? data.providers : []
        } catch (e) {
          root.aiProviders = []
        }
      }
    }
  }

  property Timer aiTimer: Timer {
    interval: 60000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!root.aiProc.running) root.aiProc.running = true
  }
}
