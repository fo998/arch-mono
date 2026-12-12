pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop + external monitor layout (extend / mirror / external / laptop).
// The choice is saved to ~/.local/state/arch-mono/display and hyprland.lua
// applies it when it reloads (see the MONITORS section there).
Singleton {
  id: root

  readonly property var modes: ["extend", "mirror", "external", "laptop"]
  property string mode: "extend"
  property var screens: []          // [{ name, model, laptop }]
  readonly property bool hasExternal: screens.length > 1

  function refresh() { reader.running = true }

  function choose(m) {
    if (modes.indexOf(m) < 0) return
    mode = m
    writer.command = ["sh", "-c",
      'd="${XDG_STATE_HOME:-$HOME/.local/state}/arch-mono"; mkdir -p "$d" && printf "%s\\n" "$1" > "$d/display" && hyprctl reload',
      "sh", m]
    writer.running = true
  }

  Process {
    id: reader
    command: ["sh", "-c",
      'cat "${XDG_STATE_HOME:-$HOME/.local/state}/arch-mono/display" 2>/dev/null; echo; echo ---; hyprctl monitors all -j']
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = text.split("\n---\n")
        var saved = parts[0].trim()
        root.mode = root.modes.indexOf(saved) >= 0 ? saved : "extend"
        var list = []
        try {
          var json = JSON.parse(parts[1] || "[]")
          for (var i = 0; i < json.length; i++)
            list.push({ name: json[i].name, model: json[i].model || "",
                        laptop: /^(eDP|LVDS|DSI)-/.test(json[i].name) })
        } catch (e) {}
        root.screens = list
      }
    }
  }

  Process {
    id: writer
    onExited: refreshLater.restart()
  }

  Timer { id: refreshLater; interval: 800; onTriggered: root.refresh() }
}
