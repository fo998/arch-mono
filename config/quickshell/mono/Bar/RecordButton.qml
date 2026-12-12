import QtQuick
import qs.Commons
import qs.Services
import qs.Ui

// Shown only while the screen is being recorded: ● and the elapsed time.
// Click to stop.
BarButton {
  id: root
  required property var bar

  visible: Recorder.active
  text: Icons.record + " " + Fmt.clock(Recorder.seconds)
  size: Theme.body
  onClicked: Recorder.toggle()
}
