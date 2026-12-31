import QtQuick

// Agent source extension contract:
//   property var agents             array of {id, name, status, project, action, ...}
//   optional function refresh()     called when the source loads or refreshes
//   optional function reply(key, text)    deliver a reply to an agent
//   optional function interrupt(key)      stop/cancel a running agent
//   property string moduleId, extensionDir, platformDir (filled by the shell)
// Each agent object should carry a stable `key`; status is one of
// working, running, attention, idle, done. Set `agents` to a new array to notify.
Item {
  id: root

  property string moduleId: ""
  property string extensionDir: ""
  property string platformDir: ""
  property var agents: []

  function refresh() {
    // Poll or reconnect to the provider here, then assign root.agents.
  }

  function reply(key, text) {
    // Send text to the agent identified by key.
  }

  function interrupt(key) {
    // Ask the agent identified by key to stop or cancel.
  }

  Component.onCompleted: root.refresh()
}
