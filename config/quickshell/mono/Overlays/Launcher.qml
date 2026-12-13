import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.Commons
import qs.Ui

// App launcher (Super + Space). Type to filter, arrows to move, Enter to open,
// Esc or a click outside to close.
PanelWindow {
  id: root
  visible: false
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  color: "#99000000"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "mono-launcher"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  property string query: ""
  property int current: 0

  function focusedScreen() {
    var m = Hyprland.focusedMonitor
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) if (m && screens[i].name === m.name) return screens[i]
    return screens.length ? screens[0] : null
  }

  Connections {
    target: UiState
    function onLauncherChanged() {
      if (UiState.launcher) {
        UiState.popup = ""
        UiState.menu = false
        UiState.displays = false
        root.query = ""
        root.current = 0
        root.screen = root.focusedScreen()
        root.visible = true
        search.forceActiveFocus()
      } else {
        root.visible = false
      }
    }
  }

  function score(e, q) {
    var name = String(e.name || "").toLowerCase()
    if (q === "") return 1
    if (name === q) return 1000
    if (name.indexOf(q) === 0) return 900 - name.length
    var words = name.split(/[\s\-_.]+/)
    for (var i = 0; i < words.length; i++) if (words[i].indexOf(q) === 0) return 700 - name.length
    var at = name.indexOf(q)
    if (at >= 0) return 500 - at
    var extra = [e.genericName, e.comment, (e.keywords || []).join(" "), e.id].join(" ").toLowerCase()
    if (extra.indexOf(q) >= 0) return 300
    var j = 0
    for (var k = 0; k < name.length && j < q.length; k++) if (name[k] === q[j]) j++
    return j === q.length ? 100 - name.length : 0
  }

  readonly property var results: {
    var q = query.trim().toLowerCase()
    var all = DesktopEntries.applications.values
    var seen = {}
    var out = []
    for (var i = 0; i < all.length; i++) {
      var e = all[i]
      if (e.noDisplay || seen[e.name]) continue
      var s = score(e, q)
      if (s <= 0) continue
      seen[e.name] = true
      out.push({ entry: e, score: s })
    }
    out.sort(function(a, b) { return (b.score - a.score) || String(a.entry.name).toLowerCase().localeCompare(String(b.entry.name).toLowerCase()) })
    return out.slice(0, 60).map(function(r) { return r.entry })
  }

  onResultsChanged: current = 0

  function launch(e) {
    if (!e) return
    if (e.runInTerminal) Quickshell.execDetached([Theme.terminalRun, "-e"].concat(e.command))
    else e.execute()
    UiState.launcher = false
  }

  MouseArea { anchors.fill: parent; onClicked: UiState.launcher = false }

  Rectangle {
    id: box
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height * 0.18)
    width: Math.round(560 * Theme.textScale)
    height: Math.round(470 * Theme.textScale)
    color: Theme.bg
    border.width: Theme.border
    border.color: Theme.muted

    MouseArea { anchors.fill: parent }

    Item {
      id: searchRow
      x: Theme.padding
      y: Theme.padding
      width: parent.width - Theme.padding * 2
      height: Math.round(28 * Theme.textScale)

      Glyph {
        id: searchIcon
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: Icons.search
        size: Theme.iconLarge
        color: Theme.dim
      }
      TextInput {
        id: search
        anchors.left: searchIcon.right
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.fg
        font.family: Theme.font
        font.pixelSize: Theme.title + 2
        selectionColor: Theme.selected
        text: root.query
        onTextEdited: root.query = text
        clip: true

        Keys.onEscapePressed: UiState.launcher = false
        Keys.onDownPressed: root.current = Math.min(root.current + 1, root.results.length - 1)
        Keys.onUpPressed: root.current = Math.max(root.current - 1, 0)
        Keys.onTabPressed: root.current = (root.current + 1) % Math.max(1, root.results.length)
        Keys.onReturnPressed: root.launch(root.results[root.current])
        Keys.onEnterPressed: root.launch(root.results[root.current])

        Label {
          anchors.fill: parent
          visible: search.text === ""
          text: "Search apps"
          font.pixelSize: Theme.title + 2
          color: Theme.faint
        }
      }
    }

    Separator {
      id: rule
      x: Theme.padding
      y: searchRow.y + searchRow.height + 12
      width: parent.width - Theme.padding * 2
    }

    ListView {
      id: list
      x: Theme.padding
      y: rule.y + 12
      width: parent.width - Theme.padding * 2
      height: parent.height - y - Theme.padding
      clip: true
      model: root.results
      currentIndex: root.current
      boundsBehavior: Flickable.StopAtBounds
      highlightMoveDuration: 0
      onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

      delegate: Rectangle {
        id: row
        required property var modelData
        required property int index
        width: list.width
        height: Math.round(38 * Theme.textScale)
        color: index === root.current ? Theme.selected : (hover.hovered ? Theme.hover : "transparent")

        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.launch(row.modelData) }

        MonoIcon {
          id: appIcon
          anchors.left: parent.left
          anchors.leftMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          // Some apps point at an image file instead of a theme icon name.
          source: String(row.modelData.icon).startsWith("/") ? "file://" + row.modelData.icon
                : Quickshell.iconPath(row.modelData.icon, "application-x-executable")
          size: 22
        }
        Label {
          anchors.left: appIcon.right
          anchors.leftMargin: 12
          anchors.right: parent.right
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.name + (row.modelData.genericName && row.modelData.genericName !== row.modelData.name ? "   " : "")
          font.bold: true

          Label {
            anchors.left: parent.left
            anchors.leftMargin: parent.paintedWidth
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: row.modelData.genericName && row.modelData.genericName !== row.modelData.name ? row.modelData.genericName : ""
            color: Theme.dim
            font.pixelSize: Theme.small
          }
        }
      }
    }
  }
}
