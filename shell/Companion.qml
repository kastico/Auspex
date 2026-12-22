pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The companion's state: its mood and a short line now and then. It reacts
// when an agent finishes or a notification arrives.
QtObject {
  id: root

  property string mood: "idle"       // idle | happy | curious | sleepy
  property string line: ""
  property bool greetingsEnabled: true
  property int greetInterval: 60000

  function saveSettings() {
    settingsFile.setText(JSON.stringify({ greetings: root.greetingsEnabled, greetInterval: root.greetInterval }))
  }

  property FileView settingsFile: FileView {
    path: Config.userDir + "/companion.json"
    blockLoading: true
    printErrors: false
    onLoaded: {
      try {
        var data = JSON.parse(text() || "{}")
        root.greetingsEnabled = data.greetings !== false
        root.greetInterval = Math.max(15000, Math.min(3600000, Number(data.greetInterval) || 60000))
      } catch (e) {}
    }
  }

  readonly property var greetings: [
    "hello!", "still here.", "how is it going?", "drink some water.",
    "nice day to build something.", "keep going.", "stretch a little?"
  ]

  function pick(list) {
    if (!list || !list.length) return ""
    return list[Math.floor(Math.random() * list.length)]
  }

  function greet() {
    root.mood = "idle"
    root.line = root.pick(root.greetings)
    root.expireTimer.restart()
  }

  function react(kind, text) {
    if (!Features.isInstalled("notchMascot")) return
    root.mood = kind
    var fallback = kind === "happy"
      ? ["nice!", "that's done.", "woo!", "lovely."]
      : (kind === "excited" ? ["let's go!", "ohh, shiny!", "yes!"]
        : (kind === "sleepy" ? ["*yawn*", "maybe a break soon?"]
          : ["oh?", "look at that.", "hm?", "interesting."]))
    root.line = text && text !== "" ? text : root.pick(fallback)
    root.expireTimer.restart()
  }

  property Timer expireTimer: Timer {
    interval: 9000
    onTriggered: {
      root.line = ""
      root.mood = "idle"
    }
  }

  property Timer greetTimer: Timer {
    interval: root.greetInterval
    repeat: true
    running: Features.isInstalled("notchMascot") && root.greetingsEnabled
    onTriggered: if (root.line === "") root.greet()
  }
}
