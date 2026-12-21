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
  property var snippets: []
  property string newTrigger: ""
  property string newText: ""

  readonly property int contentHeight: Math.min(342, Math.max(120, cards.implicitHeight))

  implicitHeight: page.contentHeight

  function refresh() {
    if (!statusProc.running) statusProc.running = true
    if (!configProc.running) configProc.running = true
  }

  function changeScrollSpeed(delta) {
    var next = Math.max(0.75, Math.min(2.0, Math.round((page.scrollSpeed + delta) * 20) / 20))
    page.scrollSpeed = next
    if (configSet.running) return
    configSet.command = [Config.platformDir + "/input", "config", "set", "scrollSpeed", String(next)]
    configSet.running = true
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
        try {
          var data = JSON.parse(text)
          page.scrollSpeed = Number(data.scrollSpeed) || 1.25
        } catch (e) {}
      }
    }
  }

  property Process configSet: Process {
    command: []
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var data = JSON.parse(text)
          page.scrollSpeed = Number(data.scrollSpeed) || page.scrollSpeed
        } catch (e) {}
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
            text: "input helper"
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
          text: "scroll speed"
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

      Text {
        text: "text snippets · trigger → replacement"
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
            text: String(snippetRow.modelData.text).replace(/\n/g, " ")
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
        text: "no snippets yet · add one below"
        color: Config.color("muted", "#8b918f")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Item {
        width: parent.width
        height: 28

        Rectangle {
          id: triggerBox
          x: 0
          width: 90
          height: parent.height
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
            text: "trigger"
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
          height: parent.height
          radius: 8
          color: Config.color("islandBackground", "#0b0f12")
          border.width: 1
          border.color: Config.color("border", "#2a3035")

          TextInput {
            id: replacementInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 6
            verticalAlignment: TextInput.AlignVCenter
            text: page.newText
            color: Config.color("foreground", "#e6dfd1")
            selectionColor: Config.color("accent", "#f04a32")
            selectedTextColor: Config.color("ink", "#0e1114")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
            clip: true
            onTextEdited: page.newText = replacementInput.text
            onAccepted: page.addSnippet()
          }

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: replacementInput.text === ""
            text: "replacement"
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
          label: "add"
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
          label: "re-check"
          onClicked: page.refresh()
        }
      }
    }
  }
}
