import QtQuick
import QtQuick.Layouts
import ".."

// AI agent sessions as cards: project, action, model, status and elapsed time.
Item {
  id: page

  property var agents: []
  property double nowMs: 0
  property int cardHeight: 78
  property int cardGap: 8
  property int emptyHeight: 108
  signal activated(var agent)

  implicitHeight: page.agents.length === 0
    ? page.emptyHeight
    : page.agents.length * page.cardHeight + (page.agents.length - 1) * page.cardGap

  RowLayout {
    visible: page.agents.length === 0
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: Math.min(page.emptyHeight, parent.height)
    spacing: 14

    Rectangle {
      Layout.preferredWidth: 44
      Layout.preferredHeight: 44
      radius: 14
      color: Config.color("islandTile", "#0dffffff")

      Glyph {
        anchors.centerIn: parent
        text: "✧"
        color: Config.color("accent", "#f04a32")
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 18
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 4

      Text {
        Layout.fillWidth: true
        text: "no agents working"
        color: Config.color("foreground", "#ffffff")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 12
      }

      Text {
        Layout.fillWidth: true
        text: "running pi, opencode, claude and codex sessions show up here"
        color: Config.color("muted", "#9a9a9a")
        elide: Text.ElideRight
        font.family: Config.value(Config.font, "family", "monospace")
        font.pixelSize: 10
      }
    }
  }

  Flickable {
    id: agentFlick
    visible: page.agents.length > 0
    anchors.fill: parent
    clip: true
    contentWidth: width
    contentHeight: agentColumn.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height

    Column {
      id: agentColumn
      width: agentFlick.width - 8
      spacing: page.cardGap

      Repeater {
        model: page.agents

        AgentCard {
          id: cardItem
          required property var modelData
          width: agentColumn.width
          height: page.cardHeight
          agent: cardItem.modelData
          nowMs: page.nowMs
          onActivated: page.activated(cardItem.agent)
        }
      }
    }

    Rectangle {
      visible: agentFlick.contentHeight > agentFlick.height
      width: 3
      height: Math.max(18, agentFlick.height * agentFlick.height / agentFlick.contentHeight)
      radius: 1.5
      color: Config.color("islandScroll", "#33ffffff")
      x: agentFlick.width - 3
      y: agentFlick.contentHeight > agentFlick.height
        ? agentFlick.contentY / (agentFlick.contentHeight - agentFlick.height) * (agentFlick.height - height)
        : 0
    }
  }
}
