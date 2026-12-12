pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Decides whether the wallpaper intro plays: once per Hyprland session, so
// restarting the bar (Super + Shift + B) doesn't replay it.
Singleton {
  id: root

  property bool decided: false
  property bool play: false

  Process {
    running: true
    command: ["sh", "-c",
      'f="${XDG_RUNTIME_DIR:-/tmp}/arch-mono-intro"; id="${HYPRLAND_INSTANCE_SIGNATURE:-none}"; ' +
      'if [ "$(cat "$f" 2>/dev/null)" = "$id" ]; then echo seen; else echo "$id" > "$f"; echo play; fi']
    stdout: StdioCollector {
      onStreamFinished: {
        root.play = text.trim() === "play"
        root.decided = true
      }
    }
    onExited: if (!root.decided) root.decided = true
  }

  // Never leave the wallpaper empty if the check can't run.
  Timer {
    interval: 2000
    running: !root.decided
    onTriggered: root.decided = true
  }
}
