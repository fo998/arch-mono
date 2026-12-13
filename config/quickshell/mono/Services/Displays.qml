pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screens: what is connected (hyprctl monitors all -j), the laptop + monitor
// layout (extend / mirror / external / laptop) and each screen's own choices
// from the display panel (resolution, scale, position, rotation).
//
// Both are saved under ~/.local/state/arch-mono (display, monitors) and
// hyprland.lua applies them when it reloads (see the MONITORS section there).
Singleton {
  id: root

  readonly property var modes: ["extend", "mirror", "external", "laptop"]
  property string mode: "extend"
  property var all: []              // every connected screen, as hyprctl reports it (+ laptop)
  readonly property var screens: all.filter(function(s) { return !s.disabled })
  readonly property bool hasExternal: all.length > 1
  property var settings: ({})       // identity -> { mode, scale, position, transform }
  property var brightness: ({})     // screen name -> 0..100, or -1 when it can't be set

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/arch-mono"

  function refresh() { reader.running = true }

  function find(name) {
    for (var i = 0; i < all.length; i++) if (all[i].name === name) return all[i]
    return null
  }

  function identity(screen) {
    return String((screen && (screen.description || screen.name)) || "").replace(/[\t\n]/g, " ").trim()
  }

  // ---- layout: extend / mirror / external / laptop
  function choose(m) {
    if (modes.indexOf(m) < 0) return
    mode = m
    modeWriter.command = ["sh", "-c",
      'd="$1"; mkdir -p "$d" && printf "%s\\n" "$2" > "$d/display" && hyprctl reload',
      "sh", stateDir, m]
    modeWriter.running = true
  }

  // ---- per-screen choices. changes: { name: { mode, scale, transform, position } }
  function save(changes) {
    var next = {}
    for (var id in settings) next[id] = settings[id]
    for (var name in changes) {
      var screen = find(name)
      if (!screen) continue
      var key = identity(screen)
      var entry = {}
      var old = next[key] || {}
      for (var k in old) entry[k] = old[k]
      for (var c in changes[name]) entry[c] = changes[name][c]
      next[key] = entry
    }
    settings = next
    writeSettings()
  }

  function serialize() {
    var lines = []
    for (var id in settings) {
      var s = settings[id]
      lines.push([id,
        /^\d+x\d+@[\d.]+$/.test(s.mode || "") ? s.mode : "",
        s.scale !== undefined && isFinite(Number(s.scale)) ? String(Number(s.scale)) : "",
        /^-?\d+x-?\d+$/.test(s.position || "") ? s.position : "",
        s.transform !== undefined && [0, 1, 2, 3].indexOf(Number(s.transform)) >= 0 ? String(Number(s.transform)) : ""
      ].join("\t"))
    }
    return lines.join("\n") + (lines.length ? "\n" : "")
  }

  property bool writePending: false
  function writeSettings() {
    if (settingsWriter.running) { writePending = true; return }
    settingsWriter.command = ["sh", "-c",
      'd="$1"; mkdir -p "$d" && printf "%s" "$2" > "$d/monitors.tmp" && mv "$d/monitors.tmp" "$d/monitors" && hyprctl reload',
      "sh", stateDir, serialize()]
    settingsWriter.running = true
  }

  // ---- brightness: backlight for the laptop screen, DDC/CI for monitors
  function readBrightness(name) {
    if (!/^[A-Za-z0-9._-]+$/.test(name)) return
    var p = brightnessReader.createObject(root, { target: name })
    p.running = true
  }

  property var brightnessQueue: ({})
  function setBrightness(name, percent) {
    if (!/^[A-Za-z0-9._-]+$/.test(name)) return
    var b = {}
    for (var k in brightness) b[k] = brightness[k]
    b[name] = Math.round(percent)
    brightness = b
    var q = {}
    for (var j in brightnessQueue) q[j] = brightnessQueue[j]
    q[name] = Math.max(1, Math.round(percent))
    brightnessQueue = q
    brightnessTimer.restart()
  }

  Timer {
    id: brightnessTimer
    interval: 120
    onTriggered: {
      if (brightnessWriter.running) { restart(); return }
      for (var name in root.brightnessQueue) {
        var value = root.brightnessQueue[name]
        var q = {}
        for (var k in root.brightnessQueue) if (k !== name) q[k] = root.brightnessQueue[k]
        root.brightnessQueue = q
        brightnessWriter.command = [Quickshell.shellPath("scripts/brightness"), "set", name, String(value)]
        brightnessWriter.running = true
        if (Object.keys(q).length) restart()
        return
      }
    }
  }

  Process { id: brightnessWriter }

  Component {
    id: brightnessReader
    Process {
      id: proc
      property string target: ""
      command: [Quickshell.shellPath("scripts/brightness"), "get", target]
      stdout: StdioCollector {
        onStreamFinished: {
          var n = parseInt(text)
          var b = {}
          for (var k in root.brightness) b[k] = root.brightness[k]
          b[proc.target] = isFinite(n) ? n : -1
          root.brightness = b
          proc.destroy()
        }
      }
    }
  }

  // ---- reading
  Process {
    id: reader
    command: ["sh", "-c",
      'd="$1"; cat "$d/display" 2>/dev/null; echo; echo ---; cat "$d/monitors" 2>/dev/null; echo; echo ---; hyprctl monitors all -j',
      "sh", root.stateDir]
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = text.split("\n---\n")
        var saved = (parts[0] || "").trim()
        root.mode = root.modes.indexOf(saved) >= 0 ? saved : "extend"

        var map = {}
        var lines = (parts[1] || "").split("\n")
        for (var i = 0; i < lines.length; i++) {
          var f = lines[i].split("\t")
          if (f.length < 5 || !f[0]) continue
          var e = {}
          if (f[1]) e.mode = f[1]
          if (f[2]) e.scale = Number(f[2])
          if (f[3]) e.position = f[3]
          if (f[4]) e.transform = Number(f[4])
          map[f[0]] = e
        }
        root.settings = map

        var list = []
        try {
          var json = JSON.parse(parts[2] || "[]")
          for (var j = 0; j < json.length; j++) {
            json[j].laptop = /^(eDP|LVDS|DSI)-/.test(json[j].name)
            list.push(json[j])
          }
        } catch (err) {}
        root.all = list
      }
    }
  }

  Process {
    id: modeWriter
    onExited: refreshLater.restart()
  }

  Process {
    id: settingsWriter
    onExited: {
      if (root.writePending) { root.writePending = false; root.writeSettings() }
      else refreshLater.restart()
    }
  }

  Timer { id: refreshLater; interval: 800; onTriggered: root.refresh() }
}
