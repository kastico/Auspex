pragma Singleton
import QtQuick

// The companion's state: its mood and a short line now and then. It reacts
// when an agent finishes or a notification arrives.
QtObject {
  id: root

  property string mood: "idle"       // idle | happy | curious | sleepy
  property string line: ""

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
      ? ["nice!", "that's done.", "woo!"]
      : ["oh?", "look at that.", "hm?"]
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
    interval: 60000
    repeat: true
    running: Features.isInstalled("notchMascot")
    onTriggered: if (root.line === "") root.greet()
  }
}
