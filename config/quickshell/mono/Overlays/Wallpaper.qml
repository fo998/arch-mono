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

  Rectangle {
    id: canvas
    anchors.fill: parent
    color: Theme.bg

    DotHands {
      id: hands
      anchors.fill: parent
      art: artFile.text()
      gap: Theme.wallpaperGap
      loop: Theme.wallpaperLoop
      color: Theme.fg
    }
  }

  function begin() {
    if (Intro.decided) hands.start(Theme.wallpaperIntro && Intro.play)
  }

  // Once the hands rest, the first screen saves them for the lock screen
  // (hyprlock.conf reads ~/.local/state/arch-mono/lock.png).
  readonly property string lockImage: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/arch-mono/lock.png"
  readonly property bool savesLockImage: Quickshell.screens.length > 0 && Quickshell.screens[0] === modelData

  Connections {
    target: hands
    function onSettledChanged() { if (hands.settled && root.savesLockImage) snapshot.restart() }
  }

  Timer {
    id: snapshot
    interval: 400
    onTriggered: canvas.grabToImage(function(result) { result.saveToFile(root.lockImage) })
  }

  Connections {
    target: Intro
    function onDecidedChanged() { root.begin() }
  }

  Component.onCompleted: {
    if (savesLockImage) Quickshell.execDetached(["mkdir", "-p", lockImage.replace(/\/[^\/]*$/, "")])
    begin()
  }
}
