import QtQuick
import qs.Commons

// A Nerd Font icon.
Text {
  property real size: Theme.icon
  font.family: Theme.font
  font.pixelSize: size
  color: Theme.fg
  textFormat: Text.PlainText
  horizontalAlignment: Text.AlignHCenter
  verticalAlignment: Text.AlignVCenter
}
