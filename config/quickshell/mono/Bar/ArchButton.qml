import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Left click: system menu. Right click: terminal.
BarButton {
  required property var bar
  text: Icons.arch
  size: Theme.icon + 1
  padding: 6
  active: UiState.menu
  onClicked: function(button) {
    if (button === Qt.RightButton) Quickshell.execDetached([Theme.terminal])
    else UiState.menu = !UiState.menu
  }
}
