import QtQuick
import qs.Commons

// "KNOWN NETWORKS"-style caption, with optional text on the right ("75%").
Item {
  id: root
  property string text: ""
  property string trailing: ""
  width: parent ? parent.width : implicitWidth
  implicitWidth: leftText.implicitWidth + rightText.implicitWidth + 12
  implicitHeight: leftText.implicitHeight

  Label {
    id: leftText
    anchors.left: parent.left
    anchors.right: rightText.left
    anchors.rightMargin: 12
    text: root.text.toUpperCase()
    font.pixelSize: Theme.caption
    font.bold: true
    font.letterSpacing: 1.2
    color: Theme.dim
  }
  Label {
    id: rightText
    anchors.right: parent.right
    text: root.trailing
    font.pixelSize: Theme.caption
    font.bold: true
    font.letterSpacing: 1.2
    color: Theme.dim
  }
}
