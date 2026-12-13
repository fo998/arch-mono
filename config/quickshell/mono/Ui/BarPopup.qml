import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons

// The black, gray-framed card that drops below a bar button. It opens when
// UiState.popup equals `key`, and closes on Escape or a click anywhere else.
PopupWindow {
  id: root
  required property Item anchorItem
  required property string key
  property int contentWidth: 380
  default property alias content: body.data
  // Keys other than Escape, for popups with their own shortcuts.
  signal keyPressed(var event)

  readonly property bool open: UiState.popup === key
  property bool shown: false

  visible: shown
  color: "transparent"
  implicitWidth: frame.width
  implicitHeight: frame.height

  anchor.item: anchorItem
  anchor.rect.x: 0
  anchor.rect.y: 0
  anchor.rect.width: anchorItem ? anchorItem.width : 1
  anchor.rect.height: (anchorItem ? anchorItem.height : 1) + Theme.gap
  anchor.edges: Edges.Bottom
  anchor.gravity: Edges.Bottom
  anchor.adjustment: PopupAdjustment.Slide

  onOpenChanged: {
    if (open) {
      fadeOut.stop()
      shown = true
      fadeIn.restart()
      frame.forceActiveFocus()
    } else if (shown) {
      fadeIn.stop()
      fadeOut.restart()
    }
  }

  NumberAnimation { id: fadeIn; target: frame; property: "opacity"; from: 0; to: 1; duration: Theme.anim; easing.type: Easing.OutCubic }
  NumberAnimation {
    id: fadeOut; target: frame; property: "opacity"; to: 0; duration: Theme.anim
    onFinished: root.shown = false
  }

  HyprlandFocusGrab {
    active: root.shown && root.open
    windows: [root, root.anchorItem ? root.anchorItem.QsWindow.window : null].filter(w => w)
    onCleared: if (UiState.popup === root.key) UiState.popup = ""
  }

  Rectangle {
    id: frame
    width: Math.round(root.contentWidth * Theme.textScale)
    height: body.implicitHeight + Theme.padding * 2
    color: Theme.bg
    border.width: Theme.border
    border.color: Theme.muted
    opacity: 0
    focus: true
    Keys.onEscapePressed: UiState.popup = ""
    Keys.onPressed: function(event) { root.keyPressed(event) }

    Column {
      id: body
      x: Theme.padding
      y: Theme.padding
      width: parent.width - Theme.padding * 2
      spacing: Theme.sectionGap
    }
  }
}
