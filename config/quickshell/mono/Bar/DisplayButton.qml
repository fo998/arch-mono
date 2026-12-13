import QtQuick
import qs.Commons
import qs.Services
import qs.Ui

// Left click: display panel (brightness, text size, scale, resolution,
// refresh rate and layout). Right click: the quick layout menu (Super + P).
// Scroll: brightness of this bar's screen.
BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "display@" + bar.screenName

  text: Icons.monitor
  active: UiState.popup === popupKey
  onClicked: function(button) {
    if (button === Qt.RightButton) {
      UiState.popup = ""
      UiState.displays = !UiState.displays
    } else UiState.toggle(popupKey)
  }
  onScrolled: function(delta) {
    var name = bar.screenName
    var now = Displays.brightness[name]
    if (now === undefined) { Displays.readBrightness(name); return }
    if (now < 0) return
    Displays.setBrightness(name, Math.max(1, Math.min(100, now + (delta > 0 ? 5 : -5))))
  }

  DisplayPanel { anchorItem: root; key: root.popupKey; screenName: root.bar.screenName }
}
