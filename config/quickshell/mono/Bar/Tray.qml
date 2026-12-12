import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.Commons
import qs.Ui

// System tray hidden behind a chevron, revealed on hover (like Omarchy).
// Left click activates, right click opens the app's menu, middle click is the
// secondary action.
Row {
  id: root
  required property var bar
  property bool expanded: false
  spacing: 0
  visible: SystemTray.items.values.length > 0

  HoverHandler {
    onHoveredChanged: {
      if (hovered) { collapse.stop(); root.expanded = true }
      else collapse.restart()
    }
  }
  Timer { id: collapse; interval: 900; onTriggered: root.expanded = false }

  Repeater {
    model: SystemTray.items

    delegate: Item {
      id: slot
      required property var modelData
      visible: root.expanded
      implicitWidth: 24
      implicitHeight: Theme.barHeight

      MonoIcon {
        anchors.centerIn: parent
        source: slot.modelData.icon
        size: 15
      }

      QsMenuAnchor {
        id: menu
        menu: slot.modelData.menu
        anchor.item: slot
        anchor.rect.y: slot.height + Theme.gap
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: function(mouse) {
          var item = slot.modelData
          if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
          else if (mouse.button === Qt.LeftButton && !item.onlyMenu) item.activate()
          else if (item.hasMenu) menu.open()
        }
        onWheel: function(wheel) { slot.modelData.scroll(wheel.angleDelta.y / 120, false) }
      }
    }
  }

  BarButton {
    text: Icons.chevronLeft
    textOpacity: root.expanded ? 1 : 0.7
    padding: 7
    onClicked: root.expanded = !root.expanded
  }
}
