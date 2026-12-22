import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// Input Features: helper access status, scroll speed and text snippets.
Item {
  id: page

  property bool available: Input.available
  property string reason: Input.reason
  property real scrollSpeed: 1.25
  property string superKey: "CAPSLOCK"
  property int keyDebounce: 30
  property int clickDebounce: 45
  property string excludedAppsText: ""
  property var snippets: []
  property string newTrigger: ""
  property string newText: ""

  readonly property int contentHeight: Math.min(342, Math.max(120, cards.implicitHeight))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!statusProc.running) statusProc.running = true
    if (!configProc.running) configProc.running = true
  }

  function applyConfig(data) {
    if (!data || typeof data !== "object") return
    if (data.scrollSpeed !== undefined) page.scrollSpeed = Number(data.scrollSpeed) || 1.25
    if (data.superKey) page.superKey = String(data.superKey)
    if (data.keyboardDebounceMs !== undefined) page.keyDebounce = Number(data.keyboardDebounceMs) || 30
    if (data.mouseClickDebounceMs !== undefined) page.clickDebounce = Number(data.mouseClickDebounceMs) || 45
    if (Array.isArray(data.excludedApps)) page.excludedAppsText = data.excludedApps.join(", ")
  }

  function setConfig(key, value) {
    if (configSet.running) return
    configSet.command = [Config.platformDir + "/input", "config", "set", String(key), String(value)]
    configSet.running = true
  }

  function changeScrollSpeed(delta) {
    var next = Math.max(0.75, Math.min(2.0, Math.round((page.scrollSpeed + delta) * 20) / 20))
    page.scrollSpeed = next
    page.setConfig("scrollSpeed", next)
  }

  function cycleValue(values, current) {
    var idx = values.indexOf(current)
    return values[(idx + 1) % values.length]
  }

  function loadSnippets() {
    try {
      var data = JSON.parse(snippetsFile.text() || "{}")
      var triggers = data && data.triggers && typeof data.triggers === "object" ? data.triggers : {}
      var out = []
      for (var key in triggers) out.push({ trigger: String(key), text: String(triggers[key]) })
      out.sort(function(a, b) { return a.trigger.localeCompare(b.trigger) })
      page.snippets = out
    } catch (e) {
      page.snippets = []
    }
  }

  function saveSnippets() {
    var triggers = {}
    for (var i = 0; i < page.snippets.length; i++) triggers[page.snippets[i].trigger] = page.snippets[i].text
    snippetsFile.setText(JSON.stringify({ triggers: triggers }, null, 2) + "\n")
  }

  function addSnippet() {
    var trigger = page.newTrigger.trim()
    if (trigger === "" || page.newText === "") return
    var kept = page.snippets.filter(function(item) { return item.trigger !== trigger })
    kept.push({ trigger: trigger, text: page.newText })
    kept.sort(function(a, b) { return a.trigger.localeCompare(b.trigger) })
    page.snippets = kept
    page.newTrigger = ""
    page.newText = ""
    page.saveSnippets()
  }

  function removeSnippet(trigger) {
    page.snippets = page.snippets.filter(function(item) { return item.trigger !== trigger })
    page.saveSnippets()
  }

  onVisibleChanged: if (page.visible) page.refresh()
  Component.onCompleted: {
    page.refresh()
    page.loadSnippets()
  }

  property FileView snippetsFile: FileView {
    path: Config.userDir + "/snippets.json"
    blockLoading: true
    printErrors: false
    onLoaded: page.loadSnippets()
    onLoadFailed: page.snippets = []
  }

  property Process statusProc: Process {
    command: [Config.platformDir + "/input", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.available = !!data.available
          page.reason = String(data.reason || "")
        } catch (e) {}
      }
    }
  }

  property Process configProc: Process {
    command: [Config.platformDir + "/input", "config", "get"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { page.applyConfig(JSON.parse(text)) } catch (e) {}
      }
    }
  }

  property Process configSet: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try { page.applyConfig(JSON.parse(text)) } catch (e) {}
        Input.sync()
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
      spacing: 10

      Rectangle {
        width: parent.width
        height: 86
        radius: 14
        color: Config.color("islandSurface", "#12e6dfd1")
        border.width: 1
        border.color: Config.color("islandHairline", "#26f04a32")

        Column {
          x: 12
          y: 10
          width: parent.width - 24
          spacing: 4

          Text {
            text: "INPUT HELPER"
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          Text {
            width: parent.width
            elide: Text.ElideRight
            text: page.available ? "access ok · helper available" : "needs access"
            color: page.available
              ? Config.color("success", "#56b7a5")
              : Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          Text {
            width: parent.width
            visible: !page.available
            wrapMode: Text.WordWrap
            text: page.reason
            color: Config.color("muted", "#8b918f")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        visible: !page.available
        text: "to enable interception: sudo usermod -aG input $USER  ·  udev rule: KERNEL==\"uinput\", TAG+=\"uaccess\"  ·  then log out and back in"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
      }

      Item {
        width: parent.width
        height: 30

        Text {
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          text: "Scroll Speed"
          color: Config.color("foreground", "#e6dfd1")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
          font.bold: true
        }

        Row {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          spacing: 6

          HubButton {
            label: "-"
            onClicked: page.changeScrollSpeed(-0.25)
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignHCenter
            text: page.scrollSpeed.toFixed(2) + "×"
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          HubButton {
            label: "+"
            onClicked: page.changeScrollSpeed(0.25)
          }
        }
      }

      Row {
        spacing: 5

        HubButton {
          implicitHeight: 22
          label: "super key: " + page.superKey.toLowerCase()
          onClicked: page.setConfig("superKey",
            page.cycleValue(["CAPSLOCK", "LEFTCTRL", "LEFTALT", "LEFTMETA"], page.superKey))
        }

        HubButton {
          implicitHeight: 22
          label: "key debounce " + page.keyDebounce + "ms"
          onClicked: page.setConfig("keyboardDebounceMs",
            page.cycleValue([5, 10, 20, 30, 50], page.keyDebounce))
        }

        HubButton {
          implicitHeight: 22
          label: "click debounce " + page.clickDebounce + "ms"
          onClicked: page.setConfig("mouseClickDebounceMs",
            page.cycleValue([10, 20, 45, 80], page.clickDebounce))
        }
      }

      Row {
        spacing: 6

        Rectangle {
          width: parent.width - saveExcluded.width - 6
          height: 26
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: excludedInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            verticalAlignment: TextInput.AlignVCenter
            text: page.excludedAppsText
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.excludedAppsText = excludedInput.text

            Text {
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              visible: excludedInput.text === ""
              text: "Excluded apps (comma separated)"
              color: Config.color("muted", "#8b918f")
              opacity: 0.7
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 9
            }
          }
        }

        HubButton {
          id: saveExcluded
          implicitHeight: 22
          label: "Save Apps"
          onClicked: page.setConfig("excludedApps", page.excludedAppsText)
        }
      }

      Text {
        text: "TEXT SNIPPETS · TRIGGER → REPLACEMENT"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
        font.bold: true
      }

      Repeater {
        model: page.snippets

        Rectangle {
          id: snippetRow
          required property var modelData
          width: cards.width
          height: 34
          radius: 9
          color: Config.color("islandSurface", "#12e6dfd1")
          border.width: 1
          border.color: Config.color("islandHairline", "#26f04a32")

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 80
            elide: Text.ElideRight
            text: snippetRow.modelData.trigger
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 10
            font.bold: true
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 100
            anchors.right: removeBtn.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: String(snippetRow.modelData.text).replace(/\n/g, " ↵ ")
            color: Config.color("foreground", "#e6dfd1")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }

          HubButton {
            id: removeBtn
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            label: "×"
            onClicked: page.removeSnippet(snippetRow.modelData.trigger)
          }
        }
      }

      Text {
        visible: page.snippets.length === 0
        width: parent.width
        elide: Text.ElideRight
        text: "No snippets yet — add one below"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Item {
        width: parent.width
        height: 56

        Rectangle {
          id: triggerBox
          x: 0
          width: 90
          height: 30
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: triggerInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            verticalAlignment: TextInput.AlignVCenter
            text: page.newTrigger
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.newTrigger = triggerInput.text
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: triggerInput.text === ""
            text: "Trigger"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        Rectangle {
          id: replacementBox
          anchors.left: triggerBox.right
          anchors.leftMargin: 6
          anchors.right: addBtn.left
          anchors.rightMargin: 6
          height: 56
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextEdit {
            id: replacementInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            text: page.newText
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            wrapMode: TextEdit.Wrap
            clip: true
            onTextChanged: if (replacementInput.text !== page.newText) page.newText = replacementInput.text
            Keys.onPressed: function(event) {
              if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                  && (event.modifiers & Qt.ControlModifier)) {
                page.addSnippet()
                event.accepted = true
              }
            }
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.top: parent.top
            anchors.topMargin: 6
            visible: replacementInput.text === ""
            text: "Replacement · Ctrl+Enter to Add"
            color: Config.color("muted", "#8b918f")
            opacity: 0.7
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }

        HubButton {
          id: addBtn
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          label: "Add"
          onClicked: page.addSnippet()
        }
      }

      Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "focus follows mouse, mouse acceleration, scroll speed and Super key apply through the compositor. Mouse buttons, debouncing and quit protection are configured in ~/.config/auspex/input.json."
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
      }

      Item {
        width: parent.width
        height: 28

        HubButton {
          anchors.left: parent.left
          label: "Re-check"
          onClicked: page.refresh()
        }
      }
    }
  }
}
