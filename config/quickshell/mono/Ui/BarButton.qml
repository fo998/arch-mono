import QtQuick
import qs.Commons

// An icon (or short text) in the bar. Shows a short underline while its
// popup is open, like Omarchy's bar.
Item {
  id: root
  property string text: ""
  property real size: Theme.icon
  property bool active: false
  property real textOpacity: 1
  property int padding: 8
  signal clicked(int button)
  signal scrolled(int delta)

  implicitWidth: Math.max(label.implicitWidth + padding * 2, Theme.barHeight - 4)
  implicitHeight: Theme.barHeight

  Glyph {
    id: label
    anchors.centerIn: parent
    text: root.text
    size: root.size
    opacity: root.textOpacity
  }

  Rectangle {
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 2
    width: Math.max(8, label.implicitWidth)
    height: 1
    color: Theme.fg
    visible: root.active
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    cursorShape: Qt.PointingHandCursor
    onClicked: function(mouse) { root.clicked(mouse.button) }
    onWheel: function(wheel) { root.scrolled(wheel.angleDelta.y) }
  }
}
