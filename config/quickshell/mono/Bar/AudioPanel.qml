import QtQuick
import Quickshell.Services.Pipewire
import qs.Commons
import qs.Ui

BarPopup {
  id: root
  contentWidth: 380

  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource

  // Rows are built from node ids and look their node up live, so a device or
  // app that disappears just drops out of the list.
  property var sinkIds: []
  property var sourceIds: []
  property var streamIds: []
  property var tracked: []

  function node(id) {
    var list = Pipewire.nodes.values
    for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]
    return null
  }

  function rebuild() {
    var sinks = [], sources = [], streams = [], objs = []
    var list = Pipewire.nodes.values
    for (var i = 0; i < list.length; i++) {
      var n = list[i]
      if (!n || !n.audio) continue
      if (n.isStream) {
        if (n.isSink) { streams.push(n.id); objs.push(n) }
      } else if (n.isSink) { sinks.push(n.id); objs.push(n) }
      else if ((n.name || "") !== "quickshell") { sources.push(n.id); objs.push(n) }
    }
    if (String(sinks) !== String(sinkIds)) sinkIds = sinks
    if (String(sources) !== String(sourceIds)) sourceIds = sources
    if (String(streams) !== String(streamIds)) streamIds = streams
    tracked = objs
  }

  Timer {
    interval: 500
    repeat: true
    triggeredOnStart: true
    running: root.open
    onTriggered: root.rebuild()
  }

  PwObjectTracker { objects: root.open ? root.tracked.concat([root.sink, root.source].filter(function(n) { return n })) : [] }

  function label(n) {
    if (!n) return "Unknown"
    return n.nickname || n.description || n.name || "Unknown"
  }

  function deviceIcon(n, input) {
    if (input) return Icons.mic
    var s = (String(n.name) + " " + String(n.description)).toLowerCase()
    if (s.indexOf("hdmi") >= 0 || s.indexOf("displayport") >= 0) return Icons.monitor
    if (s.indexOf("headphone") >= 0 || s.indexOf("headset") >= 0 || s.indexOf("bluez") >= 0) return Icons.headphones
    return Icons.speaker
  }

  function streamLabel(n) {
    if (!n) return "Stream"
    var p = n.ready ? n.properties : null
    return (p && p["application.name"]) || n.description || n.name || "Stream"
  }

  function mood(a) {
    if (!a) return ""
    var p = Math.round(a.volume * 100)
    if (a.muted) return "Muted"
    if (p === 0) return "Silenced"
    if (p >= 100) return "Concert hall"
    if (p >= 85) return "Party mode"
    if (p >= 70) return "Cranked up"
    if (p >= 50) return "Steady groove"
    if (p >= 30) return "Easy listening"
    if (p >= 15) return "Murmur"
    return "Whisper"
  }

  readonly property var sinkAudio: sink ? sink.audio : null
  readonly property var sourceAudio: source ? source.audio : null

  Hero {
    icon: Icons.volume(root.sinkAudio ? root.sinkAudio.volume : 0, root.sinkAudio ? root.sinkAudio.muted : true)
    title: "Audio"
    meta: root.mood(root.sinkAudio)

    Toggle {
      checked: root.sinkAudio !== null && !root.sinkAudio.muted
      onToggled: function(value) { if (root.sinkAudio) root.sinkAudio.muted = !value }
    }
  }

  Separator {}

  // ---- output
  Column {
    width: parent.width
    spacing: 10

    SectionHeader { text: "Output"; trailing: root.sinkAudio ? Fmt.percent(root.sinkAudio.volume) : "" }
    Slider {
      value: root.sinkAudio ? root.sinkAudio.volume : 0
      onMoved: function(v) { if (root.sinkAudio) { root.sinkAudio.muted = false; root.sinkAudio.volume = v } }
    }
    Column {
      width: parent.width
      spacing: 2
      Repeater {
        model: root.sinkIds
        delegate: ListRow {
          required property int modelData
          readonly property var n: root.node(modelData)
          visible: n !== null
          icon: root.deviceIcon(n, false)
          title: root.label(n)
          selected: root.sink !== null && n !== null && root.sink.id === n.id
          onClicked: if (n) Pipewire.preferredDefaultAudioSink = n
        }
      }
    }
  }

  Separator {}

  // ---- input
  Column {
    width: parent.width
    spacing: 10

    SectionHeader { text: "Input"; trailing: root.sourceAudio ? (root.sourceAudio.muted ? "Muted" : Fmt.percent(root.sourceAudio.volume)) : "" }
    Slider {
      value: root.sourceAudio ? root.sourceAudio.volume : 0
      onMoved: function(v) { if (root.sourceAudio) { root.sourceAudio.muted = false; root.sourceAudio.volume = v } }
    }
    Column {
      width: parent.width
      spacing: 2
      Repeater {
        model: root.sourceIds
        delegate: ListRow {
          required property int modelData
          readonly property var n: root.node(modelData)
          visible: n !== null
          icon: root.deviceIcon(n, true)
          title: root.label(n)
          selected: root.source !== null && n !== null && root.source.id === n.id
          onClicked: if (n) Pipewire.preferredDefaultAudioSource = n
        }
      }
    }
  }

  Separator { visible: root.streamIds.length > 0 }

  // ---- apps playing sound
  Column {
    visible: root.streamIds.length > 0
    width: parent.width
    spacing: 8

    SectionHeader { text: "Sources" }
    Repeater {
      model: root.streamIds
      delegate: Rectangle {
        required property int modelData
        readonly property var n: root.node(modelData)
        readonly property var a: n ? n.audio : null
        visible: n !== null
        width: parent.width
        height: streamColumn.implicitHeight + 20
        color: Theme.selected

        Column {
          id: streamColumn
          x: 12
          y: 10
          width: parent.width - 24
          spacing: 8

          Item {
            width: parent.width
            height: Theme.title
            Glyph {
              id: streamIcon
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              text: Icons.volume(a ? a.volume : 0, a ? a.muted : false)
              size: Theme.body
            }
            Label {
              anchors.left: streamIcon.right
              anchors.leftMargin: 10
              anchors.right: streamPercent.left
              anchors.verticalCenter: parent.verticalCenter
              text: root.streamLabel(n)
              font.bold: true
            }
            Label {
              id: streamPercent
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              text: a ? Fmt.percent(a.volume) : ""
              font.pixelSize: Theme.caption
              color: Theme.dim
            }
          }
          Slider {
            trackColor: "#5a5a5a"
            value: a ? a.volume : 0
            onMoved: function(v) { if (a) { a.muted = false; a.volume = v } }
          }
        }
      }
    }
  }
}
