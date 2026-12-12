import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// An app/tray icon drawn in grayscale so it fits the monochrome look.
Item {
  id: root
  property string source: ""
  property int size: 16
  implicitWidth: size
  implicitHeight: size

  IconImage {
    id: img
    anchors.fill: parent
    source: root.source
    implicitSize: root.size
    visible: false
  }
  MultiEffect {
    anchors.fill: parent
    source: img
    saturation: -1.0
  }
}
