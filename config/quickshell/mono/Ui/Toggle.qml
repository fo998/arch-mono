import QtQuick
import qs.Commons

Item {
  id: root
  property bool checked: false
  signal toggled(bool value)

  implicitWidth: 36
  implicitHeight: 20

  Rectangle {
    anchors.fill: parent
    color: root.checked ? Theme.selected : "transparent"
    border.width: 1
    border.color: root.checked ? Theme.muted : Theme.faint
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    Rectangle {
      width: 14
      height: 14
      y: 3
      x: root.checked ? parent.width - width - 3 : 3
      color: root.checked ? Theme.fg : Theme.knobOff
      Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
    }
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.toggled(!root.checked)
  }
}
