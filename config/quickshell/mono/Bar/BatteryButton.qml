import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.Commons
import qs.Ui

// Only shown on machines with a battery. Left click: battery popup.
// Right click: show/hide the percentage next to the icon.
BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "power@" + bar.screenName
  readonly property var dev: UPower.displayDevice
  readonly property real level: !dev ? 0 : (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage)
  readonly property bool plugged: !UPower.onBattery
  property bool showPercent: false

  visible: dev !== null && dev.isLaptopBattery
  text: Icons.battery(level, plugged) + (showPercent ? " " + Math.round(level * 100) + "%" : "")
  active: UiState.popup === popupKey
  onClicked: function(button) {
    if (button === Qt.RightButton) showPercent = !showPercent
    else UiState.toggle(popupKey)
  }

  // A single warning when the battery runs low.
  property bool warned: false
  onLevelChanged: {
    if (plugged || level > 0.15) { warned = false; return }
    if (!warned && level > 0 && level <= 0.10) {
      warned = true
      Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "Battery", "Battery low",
        Math.round(level * 100) + "% left. Plug in soon."])
    }
  }

  PowerPanel { anchorItem: root; key: root.popupKey }
}
