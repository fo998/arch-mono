import QtQuick
import qs.Commons

Rectangle {
  id: root
  property string text: ""
  property string icon: ""
  property bool selected: false
  signal clicked()

  implicitWidth: content.implicitWidth + 24
  implicitHeight: 32
  color: selected ? Theme.selected : (hover.hovered ? Theme.hover : "transparent")
  border.width: 1
  border.color: selected ? Theme.muted : Theme.faint

  Row {
    id: content
    anchors.centerIn: parent
    spacing: 7
    Glyph { visible: root.icon !== ""; text: root.icon; size: Theme.body; anchors.verticalCenter: parent.verticalCenter }
    Label { text: root.text; anchors.verticalCenter: parent.verticalCenter }
  }

  HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: root.clicked() }
}
