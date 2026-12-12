import QtQuick
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Ui

// Left click: audio popup. Right click: mute. Scroll: volume.
BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "audio@" + bar.screenName
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var audio: sink ? sink.audio : null

  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  text: Icons.volume(audio ? audio.volume : 0, audio ? audio.muted : false)
  active: UiState.popup === popupKey
  onClicked: function(button) {
    if (button === Qt.RightButton) { if (audio) audio.muted = !audio.muted }
    else UiState.toggle(popupKey)
  }
  onScrolled: function(delta) {
    if (!audio) return
    audio.muted = false
    audio.volume = Math.max(0, Math.min(1, audio.volume + (delta > 0 ? 0.05 : -0.05)))
  }

  AudioPanel { anchorItem: root; key: root.popupKey }
}
