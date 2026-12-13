import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Services
import qs.Ui

// The Arch menu (click the logo, or Super + Escape): apps, terminal, update,
// screenshot and the power actions. Arrows + Enter, or click.
PanelWindow {
  id: root
  visible: false
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: "#99000000"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "mono-menu"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  property int current: 0
  property string hostname: ""

  Process {
    running: true
    command: ["cat", "/etc/hostname"]
    stdout: StdioCollector { onStreamFinished: root.hostname = text.trim() }
  }

  readonly property string exitCommand: Hyprland.usingLua ? "hyprctl dispatch 'hl.dsp.exit()'" : "hyprctl dispatch exit"

  readonly property var items: [
    { icon: Icons.apps, label: "Apps", hint: "Super Space", run: function() { UiState.launcher = true } },
    { icon: Icons.terminal, label: "Terminal", hint: "Super Enter", run: function() { Quickshell.execDetached([Theme.terminal]) } },
    { icon: Icons.monitors, label: "Displays", hint: "Super P", run: function() { UiState.displays = true } },
    { icon: Icons.update, label: "Update system", hint: "", run: function() {
        // yay also updates the AUR apps (Warp, Zen, Claude...).
        Quickshell.execDetached([Theme.terminalRun, "-T", "Update", "-e", "sh", "-c",
          "if command -v yay >/dev/null; then yay -Syu; else sudo pacman -Syu; fi; " +
          "echo; read -r -p 'Done. Press Enter to close.' _"]) } },
    { icon: Icons.screenshot, label: "Screenshot", hint: "Print", run: function() {
        Quickshell.execDetached(["sh", "-c", "sleep 0.3; " + Quickshell.shellPath("scripts/screenshot") + " region"]) } },
    { icon: Icons.video, label: Recorder.active ? "Stop recording" : "Record screen", hint: "Alt Print", run: function() {
        Quickshell.execDetached(["sh", "-c", "sleep 0.3; " + Quickshell.shellPath("scripts/screenrecord") + " region"]) } },
    { icon: Icons.lock, label: "Lock", hint: "Super L", run: function() {
        Quickshell.execDetached(["sh", "-c", "sleep 0.2; pidof hyprlock || hyprlock"]) } },
    { icon: Icons.sleep, label: "Suspend", hint: "", run: function() { Quickshell.execDetached(["systemctl", "suspend"]) } },
    { icon: Icons.logout, label: "Log out", hint: "", run: function() { Quickshell.execDetached(["sh", "-c", root.exitCommand]) } },
    { icon: Icons.restart, label: "Restart", hint: "", run: function() { Quickshell.execDetached(["systemctl", "reboot"]) } },
    { icon: Icons.power, label: "Shut down", hint: "", run: function() { Quickshell.execDetached(["systemctl", "poweroff"]) } }
  ]

  function focusedScreen() {
    var m = Hyprland.focusedMonitor
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) if (m && screens[i].name === m.name) return screens[i]
    return screens.length ? screens[0] : null
  }

  function choose(i) {
    var item = items[i]
    UiState.menu = false
    if (item) item.run()
  }

  Connections {
    target: UiState
    function onMenuChanged() {
      if (UiState.menu) {
        UiState.popup = ""
        UiState.launcher = false
        UiState.displays = false
        root.current = 0
        root.screen = root.focusedScreen()
        root.visible = true
        keys.forceActiveFocus()
      } else {
        root.visible = false
      }
    }
  }

  MouseArea { anchors.fill: parent; onClicked: UiState.menu = false }

  Rectangle {
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height * 0.22)
    width: Math.round(360 * Theme.textScale)
    height: content.implicitHeight + Theme.padding * 2
    color: Theme.bg
    border.width: Theme.border
    border.color: Theme.muted

    MouseArea { anchors.fill: parent }

    Item {
      id: keys
      focus: true
      Keys.onEscapePressed: UiState.menu = false
      Keys.onDownPressed: root.current = (root.current + 1) % root.items.length
      Keys.onUpPressed: root.current = (root.current - 1 + root.items.length) % root.items.length
      Keys.onReturnPressed: root.choose(root.current)
      Keys.onEnterPressed: root.choose(root.current)
    }

    Column {
      id: content
      x: Theme.padding
      y: Theme.padding
      width: parent.width - Theme.padding * 2
      spacing: Theme.sectionGap

      Hero {
        icon: Icons.arch
        title: "Arch Linux"
        meta: Quickshell.env("USER") + (root.hostname ? " @ " + root.hostname : "")
      }

      Separator {}

      Column {
        width: parent.width
        spacing: 2

        Repeater {
          model: root.items
          delegate: ListRow {
            required property var modelData
            required property int index
            icon: modelData.icon
            title: modelData.label
            selected: index === root.current
            onClicked: root.choose(index)

            Label {
              text: modelData.hint
              visible: text !== ""
              font.pixelSize: Theme.caption
              color: Theme.dim
            }
          }
        }
      }
    }
  }
}
