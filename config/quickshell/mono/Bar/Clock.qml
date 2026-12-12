import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// "Thursday 15:29". Click for a month calendar.
BarButton {
  id: root
  required property var bar
  readonly property string popupKey: "clock@" + bar.screenName

  SystemClock { id: clock; precision: SystemClock.Minutes }

  text: clock.date.toLocaleString(Qt.locale(), "dddd HH:mm")
  size: Theme.body
  padding: 10
  active: UiState.popup === popupKey
  onClicked: UiState.toggle(popupKey)

  CalendarPanel { anchorItem: root; key: root.popupKey }
}
