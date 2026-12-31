import QtQuick
import QtQuick.Layouts
import ".."
import "agents.js" as Agents

// One live agent session card. In the list it summarizes the session; in the
// detail view (expanded) it shows the work, recent activity, colour, quick
// replies, Stop and a reply composer.
Rectangle {
  id: card

  property var agent: ({})
  property double nowMs: Date.now()
  property bool expanded: false
  property bool compact: false
  property int collapsedHeight: 78
  property string tintHex: ""
  property bool tintAuto: true
  property string detailTab: "work"
  property bool hovered: mouse.containsMouse
  signal activated()
  signal replyRequested(string text)
  signal interruptRequested()
  signal colorPicked(string color)
  signal pinRequested()
  signal toggled()

  readonly property var provider: Agents.info(agent.id, agent.name)
  readonly property color tint: card.tintHex !== "" ? card.tintHex : card.provider.tint
  readonly property bool attention: agent.status === "attention"
  readonly property bool working: agent.status === "working" || agent.status === "running"
  readonly property bool hasWindow: Number(agent.windowPid || 0) > 0
  readonly property bool canReply: {
    var rev = AgentSources.itemRevision
    return card.hasWindow || (!!(card.agent && card.agent.extension) && AgentSources.canReply(card.agent))
  }
  readonly property bool canInterrupt: {
    var rev = AgentSources.itemRevision
    return card.hasWindow || (!!(card.agent && card.agent.extension) && AgentSources.canInterrupt(card.agent))
  }
  readonly property var activity: card.agent && card.agent.activity ? card.agent.activity : []
  readonly property var files: card.agent && card.agent.files ? card.agent.files : []
  readonly property string summary: card.agent && card.agent.summary ? String(card.agent.summary) : ""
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
    || (card.attention ? "Waiting for you"
      : (card.agent.status === "working" ? "Thinking…"
        : (card.agent.status === "running" ? "No session details" : "No recent activity")))

  radius: 16
  color: card.hovered || card.expanded
    ? Config.color("islandSurfaceHover", "#1affffff")
    : Config.color("islandSurface", "#12ffffff")
  border.width: 1
  border.color: card.edgeColor
  implicitHeight: card.expanded ? cardLayout.implicitHeight + 24 : card.collapsedHeight

  Behavior on color { ColorAnimation { duration: 120 } }
  Behavior on border.color { ColorAnimation { duration: 120 } }

  function startedMs() {
    return card.agent.started ? card.agent.started * 1000
      : (card.nowMs - (card.agent.elapsed || 0) * 1000)
  }

  function sendReply() {
    var body = String(replyInput.text || "").trim()
    if (body === "" || !card.canReply) return
    card.replyRequested(body)
    replyInput.text = ""
  }

  function sendQuick(text) {
    if (!card.canReply) return
    card.replyRequested(String(text))
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: card.expanded ? Qt.ArrowCursor : Qt.PointingHandCursor
    onClicked: if (!card.expanded) card.toggled()
  }

  ColumnLayout {
    id: cardLayout
    x: 14
    y: 12
    width: parent.width - 28
    spacing: 5

    // Header: provider badge, project, provider name and elapsed time.
    RowLayout {
      Layout.fillWidth: true
      spacing: 8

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
        font.pixelSize: 13
        font.bold: true
      }

      Text {
        text: card.provider.name
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }

      Text {
        text: Agents.formatClock((card.nowMs - card.startedMs()) / 1000)
        color: card.working ? card.tint : Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }

      Glyph {
        visible: !card.expanded
        Layout.preferredWidth: 9
        Layout.preferredHeight: 9
        text: "›"
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 11
      }
    }

    // Status pill, sandbox and the current action.
    RowLayout {
      Layout.fillWidth: true
      spacing: 8

      Rectangle {
        Layout.preferredHeight: 18
        Layout.preferredWidth: chip.implicitWidth + 12
        radius: 6
        color: Qt.rgba(card.statusColor.r, card.statusColor.g, card.statusColor.b, 0.16)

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
        Layout.preferredHeight: 18
        Layout.preferredWidth: sandboxChip.implicitWidth + 12
        radius: 6
        visible: String(card.agent.sandbox || "") !== ""
        color: Qt.rgba(Config.color("accent", "#f04a32").r, Config.color("accent", "#f04a32").g, Config.color("accent", "#f04a32").b, 0.14)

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

    // List-mode summary line. Hidden in the detail view, which shows the full prompt.
    RowLayout {
      Layout.fillWidth: true
      spacing: 8
      visible: !card.expanded && !card.compact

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
      spacing: 8

      // Colour picker row: label, palette swatches and Auto on one line.
      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Text {
          Layout.alignment: Qt.AlignVCenter
          text: "COLOR"
          color: Config.color("muted", "#9A9A9A")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 8
          font.bold: true
        }

        Row {
          Layout.alignment: Qt.AlignVCenter
          spacing: 6

          Repeater {
            model: Agents.palette

            Rectangle {
              id: swatch
              required property var modelData
              readonly property bool picked: !card.tintAuto
                && String(card.tintHex).toLowerCase() === String(swatch.modelData).toLowerCase()
              width: 18
              height: 18
              radius: 9
              color: swatch.modelData
              border.width: 2
              border.color: swatch.picked ? Config.color("foreground", "#FFFFFF") : "transparent"
              scale: swatchMouse.containsMouse ? 1.12 : 1.0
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

        Item { Layout.fillWidth: true }

        HubButton {
          Layout.alignment: Qt.AlignVCenter
          implicitHeight: 26
          label: "Auto"
          selected: card.tintAuto
          onClicked: card.colorPicked("")
        }
      }

      IslandSegmented {
        Layout.preferredWidth: 220
        Layout.preferredHeight: 30
        options: [
          { id: "work", label: "Work" },
          { id: "activity", label: "Activity" }
        ]
        current: card.detailTab
        onPicked: function(id) { card.detailTab = id }
      }

      // ----- Work tab -----
      ColumnLayout {
        visible: card.detailTab === "work"
        Layout.fillWidth: true
        spacing: 8

        ColumnLayout {
          Layout.fillWidth: true
          spacing: 3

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
            font.pixelSize: 11
          }
        }

        ColumnLayout {
          visible: String(card.agent.prompt || card.agent.title || "") !== ""
          Layout.fillWidth: true
          spacing: 3

          Text {
            text: "PROMPT"
            color: Config.color("muted", "#9A9A9A")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: 8
            font.bold: true
          }

          Text {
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
        }

        Rectangle {
          visible: card.summary !== ""
          Layout.fillWidth: true
          radius: 10
          color: Config.color("islandTile", "#0dffffff")
          border.width: 1
          border.color: Config.color("islandHairline", "#14ffffff")
          implicitHeight: latestCol.implicitHeight + 20

          ColumnLayout {
            id: latestCol
            x: 10
            y: 9
            width: parent.width - 20
            spacing: 4

            Text {
              text: "LATEST OUTPUT"
              color: Config.color("muted", "#9A9A9A")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            Text {
              Layout.fillWidth: true
              Layout.minimumWidth: 0
              text: card.summary
              color: Config.color("foreground", "#e6dfd1")
              wrapMode: Text.Wrap
              maximumLineCount: 4
              elide: Text.ElideRight
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 10
            }
          }
        }

        Rectangle {
          visible: card.files.length > 0
          Layout.fillWidth: true
          radius: 10
          color: Config.color("islandTile", "#0dffffff")
          border.width: 1
          border.color: Config.color("islandHairline", "#14ffffff")
          implicitHeight: filesCol.implicitHeight + 20

          ColumnLayout {
            id: filesCol
            x: 10
            y: 9
            width: parent.width - 20
            spacing: 3

            Text {
              text: "FILES"
              color: Config.color("muted", "#9A9A9A")
              font.family: Config.value(Config.font, "family", "monospace")
              font.pixelSize: 8
              font.bold: true
            }

            Repeater {
              model: card.files

              Text {
                required property var modelData
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideMiddle
                text: String(modelData)
                color: Config.color("foreground", "#e6dfd1")
                font.family: Config.value(Config.font, "family", "monospace")
                font.pixelSize: 9
              }
            }
          }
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
      }

      // ----- Activity tab -----
      ColumnLayout {
        visible: card.detailTab === "activity"
        Layout.fillWidth: true
        spacing: 8

        Text {
          visible: card.activity.length === 0
          Layout.fillWidth: true
          text: "No recent activity"
          color: Config.color("muted", "#9A9A9A")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 10
        }

        Rectangle {
          visible: card.activity.length > 0
          Layout.fillWidth: true
          radius: 10
          color: Config.color("islandTile", "#0dffffff")
          border.width: 1
          border.color: Config.color("islandHairline", "#14ffffff")
          implicitHeight: activityCol.implicitHeight + 20

          ColumnLayout {
            id: activityCol
            x: 10
            y: 9
            width: parent.width - 20
            spacing: 4

            Repeater {
              model: card.activity

              RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                  Layout.alignment: Qt.AlignTop
                  Layout.topMargin: 4
                  width: 4
                  height: 4
                  radius: 2
                  color: card.tint
                }

                Text {
                  Layout.fillWidth: true
                  Layout.minimumWidth: 0
                  elide: Text.ElideRight
                  text: String(modelData)
                  color: Config.color("muted", "#9A9A9A")
                  font.family: Config.value(Config.font, "family", "monospace")
                  font.pixelSize: 9
                }
              }
            }
          }
        }
      }

      // ----- Reply composer -----
      Text {
        text: "REPLY"
        color: Config.color("muted", "#9A9A9A")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 8
        font.bold: true
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 34
        radius: 10
        color: Config.color("islandTile", "#0dffffff")
        border.width: 1
        border.color: replyInput.activeFocus
          ? Config.color("accent", "#4c8dff")
          : Config.color("islandHairline", "#26f04a32")

        TextInput {
          id: replyInput
          anchors.fill: parent
          anchors.leftMargin: 12
          anchors.rightMargin: 12
          verticalAlignment: TextInput.AlignVCenter
          color: Config.color("foreground", "#e6dfd1")
          selectionColor: Config.color("accent", "#f04a32")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
          selectByMouse: true
          clip: true
          enabled: card.canReply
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
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          text: card.canReply ? "Reply to " + card.provider.name + "…" : "No reply channel for this session"
          color: Config.color("muted", "#8b918f")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: 11
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        HubButton {
          implicitHeight: 28
          label: "Yes"
          enabled: card.canReply
          onClicked: card.sendQuick("Yes")
        }

        HubButton {
          implicitHeight: 28
          label: "No"
          enabled: card.canReply
          onClicked: card.sendQuick("No")
        }

        HubButton {
          implicitHeight: 28
          label: "Continue"
          enabled: card.canReply
          onClicked: card.sendQuick("Continue")
        }

        Item { Layout.fillWidth: true }

        HubButton {
          implicitHeight: 28
          label: "Stop"
          enabled: card.canInterrupt
          onClicked: card.interruptRequested()
        }
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 6

        HubButton {
          implicitHeight: 30
          label: "Send"
          selected: String(replyInput.text || "").trim() !== ""
          enabled: card.canReply && String(replyInput.text || "").trim() !== ""
          onClicked: card.sendReply()
        }

        HubButton {
          implicitHeight: 30
          label: "Focus"
          enabled: card.hasWindow
          onClicked: card.activated()
        }

        Item { Layout.fillWidth: true }
      }
    }
  }
}
