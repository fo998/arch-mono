import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Wayland
import qs.Commons

// Draws the wallpaper behind everything. Black around the picture blends in,
// so it fits any screen shape. The picture is an SVG, drawn sharp at the
// screen's real resolution. Swap assets/wallpaper.svg (or a .png) to change it.
PanelWindow {
  required property var modelData
  screen: modelData
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: Theme.bg
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "mono-wallpaper"

  Image {
    anchors.fill: parent
    source: "file://" + Quickshell.shellPath("assets/wallpaper.svg")
    sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
    fillMode: Image.PreserveAspectFit
    smooth: true
    asynchronous: true
  }
}
