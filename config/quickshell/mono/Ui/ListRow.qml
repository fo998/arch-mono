import QtQuick
import qs.Commons

// A clickable row: icon, bold title, optional subtitle, extra controls on the
// right (children go there).
Rectangle {
  id: root
  property string icon: ""
  property string title: ""
  property string subtitle: ""
  property bool selected: false
  property bool dimmed: false
  signal clicked()
  signal rightClicked()
  default property alias extra: extraRow.data

  width: parent ? parent.width : 300
  implicitHeight: subtitle !== "" ? 42 : 34
  color: selected ? Theme.selected : (hover.hovered ? Theme.hover : "transparent")

  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(mouse) {
      if (mouse.button === Qt.RightButton) root.rightClicked()
      else root.clicked()
    }
  }

  Glyph {
    id: ic
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    width: 18
    text: root.icon
    opacity: root.dimmed ? 0.55 : 1
  }

  Column {
    anchors.left: ic.right
    anchors.leftMargin: 12
    anchors.right: extraRow.left
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1

    Label {
      width: parent.width
      text: root.title
      font.bold: true
      color: root.dimmed ? Theme.dim : Theme.fg
    }
    Label {
      width: parent.width
      visible: text !== ""
      text: root.subtitle
      font.pixelSize: Theme.small
      color: Theme.dim
    }
  }

  Row {
    id: extraRow
    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 10
  }
}
