import QtQuick
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// Workspaces 1-5 always, plus any other workspace in use on this screen.
// The active one shows a filled square; empty ones are dimmed.
Row {
  id: root
  required property var bar
  spacing: 0

  readonly property var monitor: bar.screen ? Hyprland.monitorFor(bar.screen) : Hyprland.focusedMonitor
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1

  readonly property var ids: {
    var list = [1, 2, 3, 4, 5]
    var all = Hyprland.workspaces.values
    for (var i = 0; i < all.length; i++) {
      var w = all[i]
      if (w.id <= 0 || list.indexOf(w.id) >= 0) continue
      if (w.monitor && root.monitor && w.monitor.name !== root.monitor.name) continue
      list.push(w.id)
    }
    if (activeId > 0 && list.indexOf(activeId) < 0) list.push(activeId)
    return list.sort(function(a, b) { return a - b })
  }

  function workspace(id) {
    var all = Hyprland.workspaces.values
    for (var i = 0; i < all.length; i++) if (all[i].id === id) return all[i]
    return null
  }

  function dispatchFocus(target) {
    Hyprland.dispatch(Hyprland.usingLua
      ? "hl.dsp.focus({ workspace = \"" + target + "\" })"
      : "workspace " + target)
  }

  function focusWorkspace(id) {
    var w = workspace(id)
    if (w) w.activate()
    else dispatchFocus(String(id))
  }

  Repeater {
    model: root.ids
    delegate: BarButton {
      required property int modelData
      readonly property var ws: root.workspace(modelData)
      readonly property bool occupied: ws !== null && ws.toplevels.values.length > 0
      readonly property bool current: modelData === root.activeId

      text: current ? Icons.workspaceActive : (modelData === 10 ? "0" : String(modelData))
      size: current ? Theme.body + 1 : Theme.body
      textOpacity: occupied || current ? 1 : 0.5
      padding: 4
      implicitWidth: 20
      onClicked: root.focusWorkspace(modelData)
      onScrolled: function(delta) { root.dispatchFocus(delta < 0 ? "e+1" : "e-1") }
    }
  }
}
