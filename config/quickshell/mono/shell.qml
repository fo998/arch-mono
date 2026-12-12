//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Bar
import qs.Overlays

// arch-mono: a small monochrome desktop shell for Hyprland, modelled on
// Omarchy's bar. Start with `qs -c mono`.
ShellRoot {
  Variants {
    model: Quickshell.screens
    delegate: Component {
      Scope {
        id: perScreen
        required property var modelData
        Wallpaper { modelData: perScreen.modelData }
        Bar { modelData: perScreen.modelData }
      }
    }
  }

  Launcher {}
  SystemMenu {}
  DisplayMenu {}
  Notifications {}
  Osd {}

  IpcHandler {
    target: "launcher"
    function toggle(): void { UiState.launcher = !UiState.launcher }
    function open(): void { UiState.launcher = true }
    function close(): void { UiState.launcher = false }
  }

  IpcHandler {
    target: "menu"
    function toggle(): void { UiState.menu = !UiState.menu }
  }

  IpcHandler {
    target: "displays"
    function toggle(): void { UiState.displays = !UiState.displays }
  }
}
