import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Services
import qs.Ui

// Displays (Super + P, or "Displays" in the Arch menu): how the laptop screen
// and an external monitor work together. Arrows + Enter, or click.
PanelWindow {
  id: root
  visible: false
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: "#99000000"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "mono-displays"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  property int current: 0

  readonly property var items: [
    { mode: "extend", icon: Icons.monitors, label: "Extend", detail: "Monitor above the laptop" },
    { mode: "mirror", icon: Icons.mirror, label: "Mirror", detail: "Same picture on both" },
    { mode: "external", icon: Icons.monitor, label: "External only", detail: "Laptop screen off" },
    { mode: "laptop", icon: Icons.laptop, label: "Laptop only", detail: "External monitor off" }
  ]

  readonly property string connected: {
    var s = Displays.all
    if (s.length <= 1) return "Only one screen connected"
    var names = []
    for (var i = 0; i < s.length; i++) names.push(s[i].laptop ? "Laptop" : (s[i].model || s[i].name))
    return names.join(" + ")
  }

  function focusedScreen() {
    var m = Hyprland.focusedMonitor
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) if (m && screens[i].name === m.name) return screens[i]
    return screens.length ? screens[0] : null
  }

  function choose(i) {
    var item = items[i]
    if (!item) return
    // With one screen there is nothing to arrange; only "Extend" applies.
    if (!Displays.hasExternal && item.mode !== "extend") return
    UiState.displays = false
    Displays.choose(item.mode)
  }

  Connections {
    target: UiState
    function onDisplaysChanged() {
      if (UiState.displays) {
        UiState.popup = ""
        UiState.launcher = false
        UiState.menu = false
        Displays.refresh()
        root.current = Math.max(0, root.items.findIndex(function(it) { return it.mode === Displays.mode }))
        root.screen = root.focusedScreen()
        root.visible = true
        keys.forceActiveFocus()
      } else {
        root.visible = false
      }
    }
  }

  // The saved choice arrives a moment after opening; start the cursor on it.
  Connections {
    target: Displays
    function onModeChanged() {
      if (root.visible) root.current = Math.max(0, root.items.findIndex(function(it) { return it.mode === Displays.mode }))
    }
  }

  MouseArea { anchors.fill: parent; onClicked: UiState.displays = false }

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
      Keys.onEscapePressed: UiState.displays = false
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
        icon: Icons.monitors
        title: "Displays"
        meta: root.connected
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
            subtitle: modelData.detail
            selected: index === root.current
            dimmed: !Displays.hasExternal && modelData.mode !== "extend"
            onClicked: root.choose(index)

            Glyph {
              text: Icons.check
              visible: Displays.mode === modelData.mode
              color: Theme.fg
            }
          }
        }
      }
    }
  }
}
