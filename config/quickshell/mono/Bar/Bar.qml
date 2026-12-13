import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons

// The top bar, one per screen: Arch logo + workspaces | clock | tray + status.
PanelWindow {
  id: barWindow
  required property var modelData
  readonly property string screenName: modelData ? modelData.name : ""

  screen: modelData
  anchors { top: true; left: true; right: true }
  implicitHeight: Theme.barHeight
  color: Theme.bg
  WlrLayershell.namespace: "mono-bar"
  WlrLayershell.layer: WlrLayer.Top

  Row {
    anchors.left: parent.left
    anchors.leftMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6

    ArchButton { bar: barWindow }
    Workspaces { bar: barWindow }
  }

  Clock {
    anchors.centerIn: parent
    bar: barWindow
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: 8
    anchors.verticalCenter: parent.verticalCenter
    spacing: 0

    RecordButton { bar: barWindow }
    Tray { bar: barWindow }
    BluetoothButton { bar: barWindow }
    NetworkButton { bar: barWindow }
    AudioButton { bar: barWindow }
    DisplayButton { bar: barWindow }
    BatteryButton { bar: barWindow }
  }
}
