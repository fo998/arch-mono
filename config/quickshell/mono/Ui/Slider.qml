import QtQuick
import qs.Commons

// Thin white slider with a round knob. value is 0..1; drag, click or scroll.
Item {
  id: root
  property real value: 0
  property real step: 0.05
  property color trackColor: Theme.track
  signal moved(real value)

  width: parent ? parent.width : 200
  implicitHeight: 18

  readonly property real clamped: Math.max(0, Math.min(1, value))

  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width
    height: 3
    color: root.trackColor
  }
  Rectangle {
    anchors.verticalCenter: parent.verticalCenter
    width: knob.x + knob.width / 2
    height: 3
    color: Theme.fg
  }
  Rectangle {
    id: knob
    anchors.verticalCenter: parent.verticalCenter
    width: 12
    height: 12
    radius: 6
    color: Theme.fg
    x: root.clamped * (root.width - width)
  }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    preventStealing: true
    function emitAt(mx) {
      var v = (mx - knob.width / 2) / Math.max(1, root.width - knob.width)
      root.moved(Math.max(0, Math.min(1, v)))
    }
    onPressed: function(mouse) { emitAt(mouse.x) }
    onPositionChanged: function(mouse) { if (pressed) emitAt(mouse.x) }
    onWheel: function(wheel) {
      var dir = wheel.angleDelta.y > 0 ? 1 : (wheel.angleDelta.y < 0 ? -1 : 0)
      if (dir !== 0) root.moved(Math.max(0, Math.min(1, root.value + dir * root.step)))
    }
  }
}
