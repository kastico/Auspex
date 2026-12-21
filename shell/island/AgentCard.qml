import QtQuick
import QtQuick.Layouts
import ".."
import "agents.js" as Agents

// One live agent session in the expanded island.
Rectangle {
  id: card

  property var agent: ({})
  property double nowMs: Date.now()
  property bool hovered: mouse.containsMouse
  signal activated()

  readonly property var provider: Agents.info(agent.id, agent.name)
  readonly property color tint: card.provider.tint
  readonly property bool attention: agent.status === "attention"
  readonly property bool working: agent.status === "working" || agent.status === "running"
  readonly property color statusColor: card.attention
    ? Config.color("warning", "#E6A23C")
    : (agent.status === "done" ? Config.color("success", "#67B26F")
      : (card.working ? card.tint : Config.color("muted", "#9A9A9A")))
  readonly property color edgeColor: card.attention
    ? Config.color("warning", "#E6A23C")
    : (card.hovered ? Config.color("islandHairlineStrong", "#33ffffff") : Config.color("islandHairline", "#14ffffff"))
  readonly property string actionText: card.agent.action
    || (card.attention ? "waiting for you"
      : (card.agent.status === "working" ? "thinking…"
        : (card.agent.status === "running" ? "no session details" : "no recent activity")))

  radius: 16
  color: card.hovered
    ? Config.color("islandSurfaceHover", "#1affffff")
    : Config.color("islandSurface", "#12ffffff")
  border.width: 1
  border.color: card.edgeColor

  Behavior on color { ColorAnimation { duration: 120 } }
  Behavior on border.color { ColorAnimation { duration: 120 } }

  function startedMs() {
    return card.agent.started ? card.agent.started * 1000
      : (card.nowMs - (card.agent.elapsed || 0) * 1000)
  }

  ColumnLayout {
    anchors.fill: parent
    anchors.leftMargin: 12
    anchors.rightMargin: 12
    anchors.topMargin: 10
    anchors.bottomMargin: 10
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      spacing: 7

      AgentBadge {
        Layout.preferredWidth: 18
        Layout.preferredHeight: 18
        agentId: card.agent.id || ""
        agentName: card.agent.name || ""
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
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: card.agent.windowPid ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: card.activated()
  }
}
