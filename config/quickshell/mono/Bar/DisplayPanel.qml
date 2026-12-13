import QtQuick
import Quickshell
import qs.Commons
import qs.Services
import qs.Ui
import "DisplayModel.js" as Model

// Display panel, after Omarchy's: the screen's brightness, text size, scale,
// resolution and refresh rate, and with a second screen, mirror / extend and a
// map to arrange them (drag, ctrl + arrows, r or right click to rotate).
//
// Choices are saved per monitor in ~/.local/state/arch-mono/monitors and
// hyprland.lua applies them (Services/Displays.qml writes the file).
BarPopup {
  id: root
  required property string screenName     // the bar this opened from
  contentWidth: 400

  property string selected: ""

  readonly property var current: {
    var list = Displays.screens
    var want = selected || screenName
    for (var i = 0; i < list.length; i++) if (list[i].name === want) return list[i]
    return list.length ? list[0] : null
  }

  onOpenChanged: {
    if (!open) return
    selected = ""
    pendingRects = null
    Displays.refresh()
    if (current) Displays.readBrightness(current.name)
  }
  onCurrentChanged: if (open && current && Displays.brightness[current.name] === undefined) Displays.readBrightness(current.name)

  // ---- layout map data: the screens that are on and not mirroring another.
  readonly property var layoutRects: {
    var list = Displays.screens, rects = []
    for (var i = 0; i < list.length; i++) {
      var s = list[i]
      if (s.mirrorOf && s.mirrorOf !== "none") continue
      rects.push(Model.logicalRect(s))
    }
    return rects
  }
  readonly property var mirroredBy: {
    var map = {}, list = Displays.screens
    for (var i = 0; i < list.length; i++) {
      var s = list[i]
      if (!s.mirrorOf || s.mirrorOf === "none") continue
      if (!map[s.mirrorOf]) map[s.mirrorOf] = []
      map[s.mirrorOf].push(s.name)
    }
    return map
  }
  // A moved screen stays where it was put until Hyprland reports it there.
  property var pendingRects: null
  readonly property var shownRects: pendingRects || layoutRects
  readonly property bool movable: layoutRects.length > 1

  Connections {
    target: Displays
    function onAllChanged() { root.pendingRects = null }
  }

  // ---- applying

  // Positions for every screen in `rects`, merged into `changes`.
  function withPositions(changes, rects) {
    for (var i = 0; rects && i < rects.length; i++) {
      var n = rects[i].name
      if (!changes[n]) changes[n] = {}
      changes[n].position = rects[i].x + "x" + rects[i].y
    }
    return changes
  }

  // Resolution, scale or rotation of one screen: its size in the layout
  // changes, so it's put back against the others, around the same center.
  function applySize(name, change, override) {
    var changes = {}
    changes[name] = change
    var old = null
    for (var i = 0; i < layoutRects.length; i++) if (layoutRects[i].name === name) old = layoutRects[i]
    var screen = null
    for (var j = 0; j < Displays.screens.length; j++) if (Displays.screens[j].name === name) screen = Displays.screens[j]
    if (movable && old && screen) {
      var resized = Model.logicalRect(screen, override)
      resized.x = Math.round(old.x + (old.w - resized.w) / 2)
      resized.y = Math.round(old.y + (old.h - resized.h) / 2)
      var rects = Model.copyRects(layoutRects).map(function(r) { return r.name === name ? resized : r })
      var placed = Model.drop(rects, name, resized.x, resized.y, 48)
      if (placed) { withPositions(changes, placed); pendingRects = placed }
    }
    Displays.save(changes)
  }

  function setScale(value) {
    if (!current) return
    applySize(current.name, { scale: value }, { scale: value })
  }

  function setResolution(resolution) {
    if (!current) return
    var mode = Model.modeFor(current.availableModes, resolution, current.refreshRate)
    if (!mode) return
    var m = /^(\d+)x(\d+)@/.exec(mode)
    var w = Number(m[1]), h = Number(m[2])
    // Keep the scale valid for the new size.
    var scale = Number(Model.cleanScale(current.scale, w, h)) || 1
    applySize(current.name, { mode: mode, scale: scale }, { width: w, height: h, scale: scale })
  }

  function setRefresh(rate) {
    if (!current) return
    var c = {}
    c[current.name] = { mode: current.width + "x" + current.height + "@" + rate }
    Displays.save(c)
  }

  function rotate(name) {
    var screen = null
    for (var i = 0; i < Displays.screens.length; i++) if (Displays.screens[i].name === name) screen = Displays.screens[i]
    if (!screen) return
    var t = ((Number(screen.transform) || 0) % 4 + 1) % 4
    applySize(name, { transform: t }, { transform: t })
  }

  function arrange(rects) {
    if (!rects || Model.sameLayout(rects, Model.normalize(Model.copyRects(layoutRects)))) return
    pendingRects = rects
    Displays.save(withPositions({}, rects))
  }

  // ---- keys: ctrl + arrows place the shown screen, r rotates it.
  onKeyPressed: function(event) {
    if (!current) return
    if (event.key === Qt.Key_R && !(event.modifiers & Qt.ControlModifier)) {
      rotate(current.name)
      event.accepted = true
      return
    }
    if (!(event.modifiers & Qt.ControlModifier) || !movable) return
    var side = event.key === Qt.Key_Left ? "left" : event.key === Qt.Key_Right ? "right"
      : event.key === Qt.Key_Up ? "above" : event.key === Qt.Key_Down ? "below" : ""
    if (side === "") return
    arrange(Model.place(layoutRects, current.name, side))
    event.accepted = true
  }

  // ---- text size, applied a moment after the slider stops
  property int pendingText: 0
  readonly property int textShown: pendingText || Theme.textSize
  Timer {
    id: textTimer
    interval: 350
    onTriggered: {
      Quickshell.execDetached([Quickshell.shellPath("scripts/textsize"), String(root.pendingText)])
      textReset.restart()
    }
  }
  Timer { id: textReset; interval: 1500; onTriggered: root.pendingText = 0 }

  // ---- header: the screen, and a switch per screen when there are more
  Hero {
    icon: root.current && root.current.laptop ? Icons.laptop : Icons.monitor
    title: Model.title(root.current)
    meta: Model.specs(root.current)

    Repeater {
      model: Displays.screens.length > 1 ? Displays.screens : []
      Rectangle {
        id: switchButton
        required property var modelData
        readonly property bool isCurrent: root.current !== null && root.current.name === modelData.name
        width: Math.round(30 * Theme.textScale)
        height: width
        color: isCurrent ? Theme.selected : (switchHover.hovered ? Theme.hover : "transparent")
        border.width: 1
        border.color: isCurrent ? Theme.muted : "transparent"
        Glyph {
          anchors.centerIn: parent
          text: switchButton.modelData.laptop ? Icons.laptop : Icons.monitor
          color: switchButton.isCurrent ? Theme.fg : Theme.faint
        }
        HoverHandler { id: switchHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.selected = switchButton.modelData.name }
      }
    }
  }

  // ---- brightness (hidden when the screen can't be dimmed from here)
  Column {
    id: brightnessRow
    width: parent.width
    spacing: 8
    readonly property var level: root.current ? Displays.brightness[root.current.name] : undefined
    visible: level !== undefined && level >= 0
    SectionHeader { text: "Brightness"; trailing: (brightnessRow.level || 0) + "%" }
    Slider {
      value: (brightnessRow.level || 0) / 100
      onMoved: function(v) { if (root.current) Displays.setBrightness(root.current.name, Math.max(1, v * 100)) }
    }
  }

  // ---- text size: the shell, GTK apps and the terminals, together
  Column {
    width: parent.width
    spacing: 8
    SectionHeader { text: "Text size"; trailing: root.textShown + "px" }
    Slider {
      value: (root.textShown - 10) / 6
      step: 1 / 6
      onMoved: function(v) {
        var px = Math.round(10 + v * 6)
        if (px === root.textShown) return
        root.pendingText = px
        textReset.stop()
        textTimer.restart()
      }
    }
  }

  // ---- scale
  Column {
    id: scaleRow
    width: parent.width
    spacing: 8
    readonly property var options: root.current ? Model.availableScales(["1", "1.25", "1.6", "2", "3", "4"], root.current.width, root.current.height) : []
    readonly property int chosen: Model.scaleIndex(options, root.current ? root.current.scale : 1)
    visible: options.length > 1
    SectionHeader { text: "Scale" }
    Flow {
      width: parent.width
      spacing: 6
      Repeater {
        model: scaleRow.options
        PillButton {
          required property var modelData
          required property int index
          text: modelData.label
          selected: index === scaleRow.chosen
          onClicked: root.setScale(modelData.value)
        }
      }
    }
  }

  // ---- resolution
  Column {
    id: resolutionRow
    width: parent.width
    spacing: 8
    readonly property var options: root.current ? Model.resolutionOptions(root.current.availableModes, root.current.width, root.current.height) : []
    readonly property string now: root.current ? root.current.width + "x" + root.current.height : ""
    visible: options.length > 1
    SectionHeader { text: "Resolution" }
    Flow {
      width: parent.width
      spacing: 6
      Repeater {
        model: resolutionRow.options
        PillButton {
          required property var modelData
          text: Model.resolutionLabel(modelData)
          selected: modelData === resolutionRow.now
          onClicked: root.setResolution(modelData)
        }
      }
    }
  }

  // ---- refresh rate
  Column {
    id: refreshRow
    width: parent.width
    spacing: 8
    readonly property var options: root.current ? Model.refreshOptions(root.current.availableModes, root.current.width, root.current.height) : []
    readonly property int now: root.current ? Math.round(root.current.refreshRate) : 0
    visible: options.length > 0
    SectionHeader { text: "Refresh rate" }
    Flow {
      width: parent.width
      spacing: 6
      Repeater {
        model: refreshRow.options
        PillButton {
          required property var modelData
          text: modelData.label
          selected: Number(modelData.label) === refreshRow.now
          onClicked: root.setRefresh(modelData.rate)
        }
      }
    }
  }

  // ---- layout: mirror / extend and the map
  Column {
    width: parent.width
    spacing: 8
    visible: Displays.hasExternal || root.current !== null

    SectionHeader {
      text: "Layout"
      trailing: root.current ? ["", "90°", "180°", "270°"][(Number(root.current.transform) || 0) % 4] : ""
    }

    Flow {
      width: parent.width
      spacing: 6
      visible: Displays.hasExternal
      PillButton {
        text: "Mirror"
        icon: Icons.mirror
        selected: Displays.mode === "mirror"
        onClicked: Displays.choose("mirror")
      }
      PillButton {
        text: "Extend"
        icon: Icons.monitors
        selected: Displays.mode === "extend"
        onClicked: Displays.choose("extend")
      }
      PillButton {
        text: "Rotate"
        icon: Icons.rotate
        onClicked: if (root.current) root.rotate(root.current.name)
      }
    }

    PillButton {
      visible: !Displays.hasExternal
      text: "Rotate"
      icon: Icons.rotate
      onClicked: if (root.current) root.rotate(root.current.name)
    }

    Rectangle {
      width: parent.width
      height: map.implicitHeight + 20
      visible: root.movable || Object.keys(root.mirroredBy).length > 0
      color: "transparent"
      border.width: 1
      border.color: Theme.line

      LayoutMap {
        id: map
        x: 10
        y: 10
        width: parent.width - 20
      }
    }

    Label {
      width: parent.width
      visible: root.movable
      text: "drag or ctrl + arrows to arrange · r to rotate"
      font.pixelSize: Theme.caption
      color: Theme.dim
      horizontalAlignment: Text.AlignHCenter
    }
  }

  component LayoutMap: Item {
    id: mapItem

    readonly property var box: Model.bounds(root.shownRects)
    readonly property real ratio: Math.min(width * 0.62 / Math.max(1, box.w), Math.round(110 * Theme.textScale) / Math.max(1, box.h))
    readonly property real stackStep: 5
    readonly property int stackDepth: {
      var depth = 0
      for (var k in root.mirroredBy) depth = Math.max(depth, root.mirroredBy[k].length)
      return depth
    }
    implicitHeight: box.h * ratio + stackDepth * stackStep
    readonly property real offsetX: (width - box.w * ratio - stackDepth * stackStep) / 2
    readonly property real offsetY: (height - box.h * ratio + stackDepth * stackStep) / 2

    Repeater {
      model: root.shownRects

      Rectangle {
        id: screenBox
        required property var modelData
        readonly property bool isCurrent: root.current !== null && root.current.name === modelData.name
        property real dragX: 0
        property real dragY: 0
        property real pressX: 0
        property real pressY: 0
        readonly property bool dragging: dragX !== 0 || dragY !== 0

        x: mapItem.offsetX + (modelData.x - mapItem.box.x) * mapItem.ratio + dragX
        y: mapItem.offsetY + (modelData.y - mapItem.box.y) * mapItem.ratio + dragY
        width: Math.max(4, modelData.w * mapItem.ratio - 2)
        height: Math.max(4, modelData.h * mapItem.ratio - 2)
        z: dragging ? 1 : 0
        color: isCurrent ? Theme.selected : Theme.hover
        border.width: isCurrent ? 2 : 1
        border.color: isCurrent ? Theme.fg : Theme.faint

        // Screens showing the same picture, stacked behind.
        Repeater {
          model: root.mirroredBy[screenBox.modelData.name] || []
          Rectangle {
            required property int index
            x: (index + 1) * mapItem.stackStep
            y: -(index + 1) * mapItem.stackStep
            z: -1 - index
            width: screenBox.width
            height: screenBox.height
            color: Theme.bg
            border.width: 1
            border.color: Theme.faint
          }
        }

        Label {
          anchors.centerIn: parent
          width: parent.width - 8
          horizontalAlignment: Text.AlignHCenter
          text: [screenBox.modelData.name].concat(root.mirroredBy[screenBox.modelData.name] || []).join(" + ")
          font.pixelSize: Theme.caption
          font.bold: screenBox.isCurrent
          color: screenBox.isCurrent ? Theme.fg : Theme.dim
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          preventStealing: true
          cursorShape: !root.movable ? Qt.ArrowCursor : (pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor)
          onPressed: function(mouse) {
            if (mouse.button === Qt.RightButton) { root.rotate(screenBox.modelData.name); return }
            var p = mapToItem(mapItem, mouse.x, mouse.y)
            screenBox.pressX = p.x
            screenBox.pressY = p.y
          }
          onPositionChanged: function(mouse) {
            if (!root.movable || !(pressedButtons & Qt.LeftButton)) return
            var p = mapToItem(mapItem, mouse.x, mouse.y)
            screenBox.dragX = p.x - screenBox.pressX
            screenBox.dragY = p.y - screenBox.pressY
          }
          onReleased: function(mouse) {
            if (mouse.button === Qt.RightButton) return
            var name = screenBox.modelData.name
            var moved = Math.abs(screenBox.dragX) + Math.abs(screenBox.dragY) > 3
            // Back to layout pixels; snap within about 8 map pixels.
            var x = mapItem.box.x + (screenBox.x - mapItem.offsetX) / mapItem.ratio
            var y = mapItem.box.y + (screenBox.y - mapItem.offsetY) / mapItem.ratio
            screenBox.dragX = 0
            screenBox.dragY = 0
            if (moved) root.arrange(Model.drop(root.layoutRects, name, x, y, 8 / mapItem.ratio))
            else root.selected = name
          }
          onCanceled: { screenBox.dragX = 0; screenBox.dragY = 0 }
        }
      }
    }
  }
}
