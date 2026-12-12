import QtQuick
import qs.Commons
import qs.Ui
import qs.Services

BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "network@" + bar.screenName

  text: Net.kind === "ethernet" ? Icons.ethernet
      : Net.kind === "wifi" ? Icons.wifi(Net.signal)
      : (Net.wifiEnabled ? Icons.wifiNone : Icons.wifiOff)
  textOpacity: Net.kind === "none" ? 0.5 : 1
  active: UiState.popup === popupKey
  onClicked: UiState.toggle(popupKey)

  NetworkPanel { anchorItem: root; key: root.popupKey }
}
