import QtQuick
import Quickshell.Bluetooth
import qs.Commons
import qs.Ui

// Left click: Bluetooth popup. Right click: radio on/off.
BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "bluetooth@" + bar.screenName
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool on: adapter !== null && adapter.enabled
  readonly property bool anyConnected: {
    var list = Bluetooth.devices.values
    for (var i = 0; i < list.length; i++) if (list[i].connected) return true
    return false
  }

  visible: adapter !== null
  text: !on ? Icons.bluetoothOff : (anyConnected ? Icons.bluetoothConnected : Icons.bluetooth)
  textOpacity: on ? 1 : 0.5
  active: UiState.popup === popupKey
  onClicked: function(button) {
    if (button === Qt.RightButton) { if (adapter) adapter.enabled = !adapter.enabled }
    else UiState.toggle(popupKey)
  }

  BluetoothPanel { anchorItem: root; key: root.popupKey }
}
