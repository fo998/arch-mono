import QtQuick
import Quickshell.Bluetooth
import qs.Commons
import qs.Ui

BarPopup {
  id: root
  contentWidth: 360

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool on: adapter !== null && adapter.enabled

  // Plain snapshots of the devices. Rows never hold live device objects, so a
  // device vanishing mid-update can't take the shell down with it.
  property var paired: []
  property var found: []
  property var connectAfterPair: []

  function device(address) {
    var list = adapter ? adapter.devices.values : []
    for (var i = 0; i < list.length; i++) if (list[i].address === address) return list[i]
    return null
  }

  function rebuild() {
    var p = [], f = []
    var list = adapter ? adapter.devices.values : []
    for (var i = 0; i < list.length; i++) {
      var d = list[i]
      var name = d.name || d.deviceName || ""
      var isPaired = d.paired || d.bonded
      if (!isPaired && (name === "" || name.replace(/[-:]/g, "") === d.address.replace(/:/g, ""))) continue
      var entry = {
        address: d.address,
        name: name || d.address,
        icon: d.icon,
        connected: d.connected,
        busy: d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting,
        battery: d.batteryAvailable ? d.battery : -1
      }
      if (isPaired) {
        p.push(entry)
        var waiting = connectAfterPair.indexOf(d.address)
        if (waiting >= 0 && !d.connected) {
          connectAfterPair.splice(waiting, 1)
          d.trusted = true
          d.connect()
        }
      } else f.push(entry)
    }
    p.sort(function(a, b) { return (b.connected - a.connected) || a.name.localeCompare(b.name) })
    f.sort(function(a, b) { return a.name.localeCompare(b.name) })
    paired = p
    found = f
  }

  Timer {
    interval: 700
    repeat: true
    triggeredOnStart: true
    running: root.open
    onTriggered: root.rebuild()
  }

  onOpenChanged: if (!open && adapter && adapter.discovering) adapter.discovering = false

  readonly property var connectedDevice: {
    for (var i = 0; i < paired.length; i++) if (paired[i].connected) return paired[i]
    return null
  }

  Hero {
    icon: !root.on ? Icons.bluetoothOff : (root.connectedDevice ? Icons.bluetoothConnected : Icons.bluetooth)
    iconOpacity: root.on ? 1 : 0.5
    title: "Bluetooth"
    meta: !root.on ? "Turned off"
        : root.connectedDevice ? "Linked to " + root.connectedDevice.name
        : (root.adapter && root.adapter.discovering ? "Looking around" : "Ready to pair")

    Toggle {
      checked: root.on
      onToggled: function(value) { if (root.adapter) root.adapter.enabled = value }
    }
  }

  Separator { visible: root.paired.length > 0 || root.on }

  SectionHeader { text: "Paired"; visible: root.paired.length > 0 }

  Column {
    width: parent.width
    spacing: 4
    visible: root.paired.length > 0

    Repeater {
      model: root.paired
      delegate: ListRow {
        required property var modelData
        icon: Icons.btDevice(modelData.icon)
        title: modelData.name
        subtitle: modelData.busy ? "Working…"
                : modelData.connected ? "Connected" + (modelData.battery >= 0 ? "  ·  " + Math.round(modelData.battery * 100) + "%" : "")
                : ""
        selected: modelData.connected
        dimmed: !root.on
        onClicked: {
          var d = root.device(modelData.address)
          if (!d || !root.on) return
          if (d.connected) d.disconnect()
          else d.connect()
        }
        onRightClicked: {
          var d = root.device(modelData.address)
          if (d) d.forget()
        }
      }
    }
  }

  Item {
    visible: root.on
    width: parent.width
    height: scanButton.height

    SectionHeader {
      anchors.left: parent.left
      anchors.right: scanButton.left
      anchors.verticalCenter: parent.verticalCenter
      text: "Available"
    }
    PillButton {
      id: scanButton
      anchors.right: parent.right
      text: root.adapter && root.adapter.discovering ? "Stop" : "Scan"
      selected: root.adapter !== null && root.adapter.discovering
      onClicked: if (root.adapter) root.adapter.discovering = !root.adapter.discovering
    }
  }

  Column {
    width: parent.width
    spacing: 4
    visible: root.on

    Repeater {
      model: root.found
      delegate: ListRow {
        required property var modelData
        icon: Icons.btDevice(modelData.icon)
        title: modelData.name
        subtitle: modelData.busy ? "Pairing…" : ""
        onClicked: {
          var d = root.device(modelData.address)
          if (!d) return
          if (root.connectAfterPair.indexOf(modelData.address) < 0) root.connectAfterPair.push(modelData.address)
          d.pair()
        }
      }
    }

    Label {
      visible: root.found.length === 0
      text: root.adapter && root.adapter.discovering ? "Searching…" : "Press Scan to find devices"
      color: Theme.dim
    }
  }
}
