import QtQuick
import Quickshell.Services.Pipewire
import ".."

BarButton {
  id: root

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property bool muted: !root.sink || !root.sink.audio || root.sink.audio.muted

  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  glyph: root.muted ? "󰝟" : "󰕾"
  active: root.ui && root.ui.popup === "audio"
  textColor: root.muted ? Config.color("muted", "#9a9a9a") : Config.color("foreground", "#ffffff")
  onClicked: root.togglePopup("audio")
  onWheel: function(delta) {
    if (!root.sink || !root.sink.audio) return
    root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + delta * 0.05))
  }
}
