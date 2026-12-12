pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state for the bar. scripts/screenrecord reports when it
// starts and stops (qs -c mono ipc call recorder started|stopped).
Singleton {
  id: root

  property bool active: false
  property real startedAt: 0
  property int seconds: 0

  function toggle() {
    Quickshell.execDetached([Quickshell.shellPath("scripts/screenrecord"), "region"])
  }

  function setActive(on) {
    if (on && !active) { startedAt = Date.now(); seconds = 0 }
    active = on
  }

  IpcHandler {
    target: "recorder"
    function started(): void { root.setActive(true) }
    function stopped(): void { root.setActive(false) }
  }

  // A recording may already be running when the shell (re)starts.
  Process {
    running: true
    command: ["pgrep", "-x", "wf-recorder"]
    onExited: function(code) { if (code === 0) root.setActive(true) }
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.active
    onTriggered: root.seconds = Math.floor((Date.now() - root.startedAt) / 1000)
  }
}
