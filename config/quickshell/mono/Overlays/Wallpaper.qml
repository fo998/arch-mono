import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Services

// Draws the animated dot-hands wallpaper behind everything (see DotHands.qml).
// The picture comes from assets/creation-of-adam.txt; the intro plays once per
// login and the swell loops afterwards. Both can be turned off in Theme.qml.
PanelWindow {
  id: root
  required property var modelData
  screen: modelData
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: Theme.bg
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "mono-wallpaper"

  FileView {
    id: artFile
    path: Quickshell.shellPath("assets/creation-of-adam.txt")
    blockLoading: true
  }

  DotHands {
    id: hands
    anchors.fill: parent
    art: artFile.text()
    gap: Theme.wallpaperGap
    loop: Theme.wallpaperLoop
    color: Theme.fg
  }

  function begin() {
    if (Intro.decided) hands.start(Theme.wallpaperIntro && Intro.play)
  }

  Connections {
    target: Intro
    function onDecidedChanged() { root.begin() }
  }

  Component.onCompleted: begin()
}
