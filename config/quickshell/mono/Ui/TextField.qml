import QtQuick
import qs.Commons

Rectangle {
  id: root
  property alias text: input.text
  property string placeholder: ""
  property bool password: false
  signal accepted()
  signal escaped()

  function focusInput() { input.forceActiveFocus() }

  implicitHeight: 32
  width: parent ? parent.width : 200
  color: Theme.bg
  border.width: 1
  border.color: input.activeFocus ? Theme.muted : Theme.faint

  TextInput {
    id: input
    anchors.fill: parent
    anchors.leftMargin: 10
    anchors.rightMargin: 10
    verticalAlignment: TextInput.AlignVCenter
    color: Theme.fg
    selectionColor: Theme.selected
    selectedTextColor: Theme.fg
    font.family: Theme.font
    font.pixelSize: Theme.body
    echoMode: root.password ? TextInput.Password : TextInput.Normal
    clip: true
    onAccepted: root.accepted()
    Keys.onEscapePressed: root.escaped()
  }

  Label {
    anchors.fill: input
    visible: input.text === ""
    text: root.placeholder
    color: Theme.faint
  }
}
