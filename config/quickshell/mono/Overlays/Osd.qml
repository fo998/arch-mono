import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Ui

// Volume / microphone / brightness indicator near the bottom of the screen.
// Volume and mic react to any change; brightness is triggered by
// `qs -c mono ipc call osd brightness` (the brightness keys do this).
Scope {
  id: root

  property string icon: ""
  property string label: ""
  property real value: 0
  property bool muted: false
  property bool ready: false

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource

  PwObjectTracker { objects: [root.sink, root.source].filter(function(n) { return n }) }

  // Ignore the burst of changes while PipeWire first reports its state.
  Timer { running: true; interval: 1500; onTriggered: root.ready = true }

  function show(icon, label, value, muted) {
    if (!ready) return
    root.icon = icon
    root.label = label
    root.value = value
    root.muted = muted
    window.visible = true
    hide.restart()
  }

  Connections {
    target: root.sink ? root.sink.audio : null
    function onVolumesChanged() { root.showVolume() }
    function onMutedChanged() { root.showVolume() }
  }
  Connections {
    target: root.source ? root.source.audio : null
    function onMutedChanged() {
      var a = root.source.audio
      root.show(a.muted ? Icons.micOff : Icons.mic, a.muted ? "Microphone off" : "Microphone on", a.volume, a.muted)
    }
  }

  function showVolume() {
    var a = sink ? sink.audio : null
    if (!a) return
    show(Icons.volume(a.volume, a.muted), "", a.volume, a.muted)
  }

  IpcHandler {
    target: "osd"
    function brightness(): void { brightnessProc.running = true }
  }

  Process {
    id: brightnessProc
    command: ["brightnessctl", "-m"]
    stdout: StdioCollector {
      onStreamFinished: {
        var f = text.trim().split(",")
        var pct = parseInt(String(f[3] || "0").replace("%", ""), 10) || 0
        root.show(Icons.brightness, "", pct / 100, false)
      }
    }
  }

  Timer { id: hide; interval: 1400; onTriggered: window.visible = false }

  PanelWindow {
    id: window
    visible: false
    anchors.bottom: true
    margins.bottom: 70
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: Math.round(300 * Theme.textScale)
    implicitHeight: Math.round(52 * Theme.textScale)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mono-osd"
    mask: Region {}

    Rectangle {
      anchors.fill: parent
      color: Theme.bg
      border.width: Theme.border
      border.color: Theme.muted

      Glyph {
        id: osdIcon
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        text: root.icon
        size: Theme.iconLarge
      }

      Item {
        anchors.left: osdIcon.right
        anchors.leftMargin: 14
        anchors.right: osdValue.left
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        height: 6

        Label {
          anchors.centerIn: parent
          visible: root.label !== ""
          text: root.label
          font.bold: true
        }
        Rectangle {
          visible: root.label === ""
          anchors.fill: parent
          radius: 3
          color: Theme.track
          Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: 3
            color: root.muted ? Theme.faint : Theme.fg
          }
        }
      }

      Label {
        id: osdValue
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        visible: root.label === ""
        text: root.muted ? "Off" : Math.round(root.value * 100) + "%"
        font.bold: true
      }
    }
  }
}
