import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.Commons
import qs.Ui

// Notification daemon + popups in the top-right corner, under the bar.
// Click a card to run its default action, × to dismiss. Hovering pauses the
// timeout; critical notifications stay until dismissed.
Scope {
  id: root

  NotificationServer {
    id: server
    keepOnReload: false
    actionsSupported: true
    bodyMarkupSupported: true
    bodyHyperlinksSupported: true
    imageSupported: true
    persistenceSupported: true
    onNotification: function(n) { n.tracked = true }
  }

  PanelWindow {
    id: window
    visible: server.trackedNotifications.values.length > 0
    anchors { top: true; right: true }
    margins { top: Theme.gap; right: Theme.gap }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: Math.round(380 * Theme.textScale)
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "mono-notifications"
    mask: Region { item: stack }

    Column {
      id: stack
      width: parent.width
      spacing: Theme.gap

      Repeater {
        model: server.trackedNotifications

        delegate: Rectangle {
          id: card
          required property var modelData
          readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
          readonly property string iconSource: modelData.image !== "" ? modelData.image
            : (modelData.appIcon !== "" ? Quickshell.iconPath(modelData.appIcon, true) : "")

          width: stack.width
          implicitHeight: body.implicitHeight + 28
          color: Theme.bg
          border.width: Theme.border
          border.color: critical ? Theme.fg : Theme.muted

          HoverHandler { id: hover }

          Timer {
            running: !card.critical && !hover.hovered
            interval: card.modelData.expireTimeout > 0 ? Math.min(card.modelData.expireTimeout * 1000, 15000) : 5000
            onTriggered: card.modelData.expire()
          }

          TapHandler {
            onTapped: {
              var actions = card.modelData.actions
              for (var i = 0; i < actions.length; i++) {
                if (actions[i].identifier === "default") { actions[i].invoke(); return }
              }
              card.modelData.dismiss()
            }
          }

          MonoIcon {
            id: notifIcon
            x: 14
            y: 14
            visible: card.iconSource !== ""
            source: card.iconSource
            size: 36
          }

          Column {
            id: body
            x: notifIcon.visible ? notifIcon.x + notifIcon.width + 12 : 14
            y: 14
            width: card.width - x - 40
            spacing: 4

            Label {
              width: parent.width
              text: card.modelData.appName.toUpperCase()
              visible: text !== ""
              font.pixelSize: Theme.caption
              font.bold: true
              font.letterSpacing: 1.2
              color: Theme.dim
            }
            Label {
              width: parent.width
              text: card.modelData.summary
              font.pixelSize: Theme.subtitle
              font.bold: true
              wrapMode: Text.Wrap
              maximumLineCount: 2
            }
            Text {
              width: parent.width
              visible: text !== ""
              text: card.modelData.body
              textFormat: Text.StyledText
              wrapMode: Text.Wrap
              maximumLineCount: 5
              elide: Text.ElideRight
              color: Theme.dim
              linkColor: Theme.fg
              font.family: Theme.font
              font.pixelSize: Theme.body
              onLinkActivated: function(link) { Qt.openUrlExternally(link) }
            }
            Flow {
              width: parent.width
              spacing: 6
              topPadding: 4
              visible: actionRepeater.count > 0

              Repeater {
                id: actionRepeater
                model: card.modelData.actions.filter(function(a) { return a.identifier !== "default" })
                delegate: PillButton {
                  required property var modelData
                  text: modelData.text
                  onClicked: modelData.invoke()
                }
              }
            }
          }

          Glyph {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            text: Icons.close
            size: Theme.body
            color: Theme.dim
            MouseArea {
              anchors.fill: parent
              anchors.margins: -6
              cursorShape: Qt.PointingHandCursor
              onClicked: card.modelData.dismiss()
            }
          }
        }
      }
    }
  }
}
