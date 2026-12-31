import QtQuick
import QtQuick.Layouts
import ".."
import "agents.js" as Agents

// One live agent session in the expanded island. Click for details: full
// work, recent activity, a per-instance colour and a reply field.
Rectangle {
  id: card

  property var agent: ({})
  property double nowMs: Date.now()
  property bool expanded: false
  property bool compact: false
  property int collapsedHeight: 78
  property string tintHex: ""
  property bool tintAuto: true
  property bool hovered: mouse.containsMouse
  signal activated()
  signal replyRequested(string text)
  signal colorPicked(string color)
  signal pinRequested()
  signal toggled()

  readonly property var provider: Agents.info(agent.id, agent.name)
  readonly property color tint: card.tintHex !== "" ? card.tintHex : card.provider.tint
  readonly property bool attention: agent.status === "attention"
  readonly property bool working: agent.status === "working" || agent.status === "running"
  readonly property bool hasWindow: Number(agent.windowPid || 0) > 0
  readonly property var activity: card.agent && card.agent.activity ? card.agent.activity : []
  readonly property color statusColor: card.attention
    ? Config.color("warning", "#E6A23C")
    : (agent.status === "done" ? Config.color("success", "#67B26F")
      : (card.working ? card.tint : Config.color("muted", "#9A9A9A")))
  readonly property color edgeColor: card.attention
    ? Config.color("warning", "#E6A23C")
    : (card.hovered || card.expanded
      ? Config.color("islandHairlineStrong", "#33ffffff")
      : Config.color("islandHairline", "#14ffffff"))
  readonly property string actionText: card.agent.action
    || (card.attention ? "waiting for you"
      : (card.agent.status === "working" ? "thinking…"
        : (card.agent.status === "running" ? "no session details" : "no recent activity")))

  radius: 16
  color: card.hovered || card.expanded
    ? Config.color("islandSurfaceHover", "#1affffff")
    : Config.color("islandSurface", "#12ffffff")
  border.width: 1
  border.color: card.edgeColor
  implicitHeight: card.expanded ? cardLayout.implicitHeight + 20 : card.collapsedHeight

  Behavior on color { ColorAnimation { duration: 120 } }
  Behavior on border.color { ColorAnimation { duration: 120 } }

  function startedMs() {
    return card.agent.started ? card.agent.started * 1000
      : (card.nowMs - (card.agent.elapsed || 0) * 1000)
  }

  function sendReply() {
    var body = String(replyInput.text || "").trim()
    if (body === "" || !card.hasWindow) return
    card.replyRequested(body)
    replyInput.text = ""
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: card.toggled()
  }

  ColumnLayout {
    id: cardLayout
    x: 12
    y: 10
    width: parent.width - 24
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      spacing: 7

      AgentBadge {
        Layout.preferredWidth: 18
        Layout.preferredHeight: 18
        agentId: card.agent.id || ""
        agentName: card.agent.name || ""
        colorHex: card.tintHex
        size: 18
        breathing: card.working
        attention: card.attention
      }

      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: card.agent.project || card.provider.name
        color: Config.color("foreground", "#FFFFFF")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
        font.bold: true
      }

      Text {
        text: card.provider.name
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Text {
        text: Agents.formatClock((card.nowMs - card.startedMs()) / 1000)
        color: card.working ? card.tint : Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      Glyph {
        Layout.preferredWidth: 9
        Layout.preferredHeight: 9
        text: card.expanded ? "⌄" : "›"
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 7

      Rectangle {
        Layout.preferredHeight: 16
        Layout.preferredWidth: chip.implicitWidth + 10
        radius: 4
        color: Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.14)

        Text {
          id: chip
          anchors.centerIn: parent
          text: Agents.statusLabel(card.agent.status)
          color: card.statusColor
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }
      }

      Rectangle {
        Layout.preferredHeight: 16
        Layout.preferredWidth: sandboxChip.implicitWidth + 10
        radius: 4
        visible: String(card.agent.sandbox || "") !== ""
        color: Qt.rgba(Config.color("accent", "#f04a32").r, Config.color("accent", "#f04a32").g, Config.color("accent", "#f04a32").b, 0.12)

        Text {
          id: sandboxChip
          anchors.centerIn: parent
          text: "󰒃 " + (card.agent.sandbox || "")
          color: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 9
          font.bold: true
        }
      }

      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: card.actionText
        color: Config.color("foreground", "#FFFFFF")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 8
      visible: !card.compact || card.expanded

      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: card.agent.prompt || card.agent.title || card.agent.cwd || ""
        color: Config.color("muted", "#9A9A9A")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Text {
        Layout.maximumWidth: 230
        text: Agents.formatDetail(card.agent)
        visible: text.length > 0
        color: Config.color("muted", "#9A9A9A")
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }
    }

    Rectangle {
      visible: card.expanded
      Layout.fillWidth: true
      Layout.preferredHeight: 1
      color: Config.color("islandHairline", "#14ffffff")
    }

    ColumnLayout {
      visible: card.expanded
      Layout.fillWidth: true
      spacing: 4

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Text {
          Layout.alignment: Qt.AlignVCenter
          text: "COLOR"
          color: Config.color("muted", "#9A9A9A")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Item { Layout.fillWidth: true }

        HubButton {
          Layout.alignment: Qt.AlignVCenter
          implicitHeight: 22
          label: "Auto"
          selected: card.tintAuto
          onClicked: card.colorPicked("")
        }
      }

      Flow {
        Layout.fillWidth: true
        spacing: 5

        Repeater {
          model: Agents.palette

          Rectangle {
            id: swatch
            required property var modelData
            readonly property bool picked: !card.tintAuto
              && String(card.tintHex).toLowerCase() === String(swatch.modelData).toLowerCase()
            width: 16
            height: 16
            radius: 8
            color: swatch.modelData
            border.width: 2
            border.color: swatch.picked ? Config.color("foreground", "#FFFFFF") : "transparent"
            scale: swatchMouse.containsMouse ? 1.18 : 1.0
            Behavior on scale { NumberAnimation { duration: 100 } }

            MouseArea {
              id: swatchMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: card.colorPicked(String(swatch.modelData))
            }
          }
        }
      }

      Text {
        text: "WORKING ON"
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
        font.bold: true
      }

      Text {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: card.actionText
        color: Config.color("foreground", "#FFFFFF")
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Text {
        visible: String(card.agent.prompt || card.agent.title || "") !== ""
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: String(card.agent.prompt || card.agent.title || "")
        color: Config.color("muted", "#9A9A9A")
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Text {
        visible: String(card.agent.cwd || "") !== ""
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        text: String(card.agent.cwd || "")
        color: Config.color("muted", "#8b918f")
        elide: Text.ElideMiddle
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 9
      }

      Column {
        visible: card.activity.length > 0
        Layout.fillWidth: true
        spacing: 2

        Text {
          width: parent.width
          text: "RECENT"
          color: Config.color("muted", "#9A9A9A")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Repeater {
          model: card.activity

          Text {
            required property var modelData
            width: parent.width
            elide: Text.ElideRight
            text: "› " + String(modelData)
            color: Config.color("muted", "#9A9A9A")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 9
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 32
        radius: 10
        color: Config.color("islandTile", "#0dffffff")
        border.width: 1
        border.color: replyInput.activeFocus
          ? Config.color("accent", "#4c8dff")
          : Config.color("islandHairline", "#26f04a32")

        TextInput {
          id: replyInput
          anchors.fill: parent
          anchors.leftMargin: 11
          anchors.rightMargin: 11
          verticalAlignment: TextInput.AlignVCenter
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
          selectByMouse: true
          clip: true
          enabled: card.hasWindow
          onAccepted: card.sendReply()
          onActiveFocusChanged: if (activeFocus) card.pinRequested()
          Keys.onEscapePressed: function(event) {
            replyInput.focus = false
            event.accepted = true
          }
        }

        Text {
          visible: replyInput.text === "" && !replyInput.activeFocus
          anchors.left: parent.left
          anchors.leftMargin: 11
          anchors.verticalCenter: parent.verticalCenter
          text: card.hasWindow ? "Reply to " + card.provider.name + "…" : "No terminal window for this session"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        HubButton {
          Layout.preferredHeight: 28
          label: "Send"
          enabled: card.hasWindow && String(replyInput.text || "").trim() !== ""
          onClicked: card.sendReply()
        }

        HubButton {
          Layout.preferredHeight: 28
          label: "Focus"
          enabled: card.hasWindow
          onClicked: card.activated()
        }

        Item { Layout.fillWidth: true }

        HubButton {
          Layout.preferredHeight: 28
          label: "Collapse"
          onClicked: card.toggled()
        }
      }
    }
  }
}
