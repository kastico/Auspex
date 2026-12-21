import QtQuick
import QtQuick.Layouts
import "."

PopupCard {
  id: root

  readonly property var providers: Services.aiProviders

  width: 320
  height: layout.implicitHeight + root.contentPadding * 2

  ColumnLayout {
    id: layout
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.topMargin: root.contentPadding
    anchors.leftMargin: root.contentPadding
    anchors.rightMargin: root.contentPadding
    spacing: 10

    Text {
      text: "AI usage"
      color: Config.color("foreground", "#e6dfd1")
      font.family: Config.value(Config.font, "display", "DejaVu Serif")
      font.pixelSize: Config.value(Config.font, "titleSize", 16)
    }

    Text {
      visible: root.providers.length === 0
      Layout.fillWidth: true
      wrapMode: Text.WordWrap
      text: "No usage source configured.\nWrite providers to ~/.local/state/auspex/ai-usage.json"
      color: Config.color("muted", "#9a9a9a")
      font.family: Config.value(Config.font, "family", "monospace")
      font.pixelSize: Config.value(Config.font, "size", 11)
    }

    Repeater {
      model: root.providers

      ColumnLayout {
        id: providerRow
        required property var modelData
        readonly property bool hasPercent: providerRow.modelData && providerRow.modelData.percent !== null && providerRow.modelData.percent !== undefined

        Layout.fillWidth: true
        spacing: 4

        RowLayout {
          Layout.fillWidth: true
          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: providerRow.modelData ? (providerRow.modelData.name || "Provider") : ""
            color: Config.color("foreground", "#ffffff")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 12)
          }
          Text {
            visible: providerRow.hasPercent
            text: providerRow.hasPercent ? Math.round(providerRow.modelData.percent) + "%" : ""
            color: Config.color("accent", "#f04a32")
            font.family: Config.value(Config.font, "family", "monospace")
            font.pixelSize: Config.value(Config.font, "size", 12)
          }
        }

        Meter {
          Layout.fillWidth: true
          visible: providerRow.hasPercent
          value: providerRow.hasPercent ? providerRow.modelData.percent / 100 : 0
        }

        Text {
          Layout.fillWidth: true
          visible: text !== ""
          elide: Text.ElideRight
          text: providerRow.modelData && providerRow.modelData.detail ? String(providerRow.modelData.detail) : ""
          color: Config.color("muted", "#9a9a9a")
          font.family: Config.value(Config.font, "family", "monospace")
          font.pixelSize: Config.value(Config.font, "size", 10)
        }
      }
    }
  }
}
