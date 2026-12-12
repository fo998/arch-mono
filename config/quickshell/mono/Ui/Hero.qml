import QtQuick
import qs.Commons

// Popup header: big icon, bold title, spaced uppercase status line and an
// optional control on the right (children go there).
Item {
  id: root
  property string icon: ""
  property string title: ""
  property string meta: ""
  property real iconOpacity: 1
  default property alias trailing: trail.data

  width: parent ? parent.width : implicitWidth
  implicitHeight: Math.max(iconText.implicitHeight, labels.implicitHeight, trail.implicitHeight)

  Glyph {
    id: iconText
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: 28
    horizontalAlignment: Text.AlignLeft
    text: root.icon
    size: Theme.display
    opacity: root.iconOpacity
  }

  Column {
    id: labels
    anchors.left: iconText.right
    anchors.leftMargin: 14
    anchors.right: trail.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2

    Label {
      width: parent.width
      text: root.title
      font.pixelSize: Theme.title
      font.bold: true
    }
    Label {
      width: parent.width
      visible: text !== ""
      text: root.meta.toUpperCase()
      font.pixelSize: Theme.caption
      font.bold: true
      font.letterSpacing: 1.2
      color: Theme.dim
    }
  }

  Row {
    id: trail
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: 10
  }
}
