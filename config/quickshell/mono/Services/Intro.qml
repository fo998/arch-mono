pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Decides whether the wallpaper intro plays: once per Hyprland session, so
// restarting the bar (Super + Shift + B) doesn't replay it. When the computer
// starts on the lock screen, it waits for the unlock so the hands arrive in view.
Singleton {
  id: root

  property bool decided: false
  property bool play: false

  Process {
    running: true
    command: ["sh", "-c",
      'while pidof hyprlock >/dev/null 2>&1; do sleep 0.2; done; ' +
      'f="${XDG_RUNTIME_DIR:-/tmp}/arch-mono-intro"; id="${HYPRLAND_INSTANCE_SIGNATURE:-none}"; ' +
      'if [ "$(cat "$f" 2>/dev/null)" = "$id" ]; then echo seen; else echo "$id" > "$f"; echo play; fi']
    stdout: StdioCollector {
      onStreamFinished: {
        root.play = text.trim() === "play"
        root.decided = true
      }
    }
    // Never leave the wallpaper empty if the check can't run.
    onExited: if (!root.decided) root.decided = true
  }
}
