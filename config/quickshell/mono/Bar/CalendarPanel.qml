import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Ui

BarPopup {
  id: root
  contentWidth: 300

  property int month: new Date().getMonth()
  property int year: new Date().getFullYear()
  readonly property date today: new Date()

  onOpenChanged: if (open) { var d = new Date(); month = d.getMonth(); year = d.getFullYear() }

  function step(delta) {
    var m = month + delta, y = year
    if (m < 0) { m = 11; y-- }
    if (m > 11) { m = 0; y++ }
    month = m
    year = y
  }

  Item {
    width: parent.width
    height: 24

    Glyph {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: Icons.chevronPrev
      MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.step(-1) }
    }
    Label {
      anchors.centerIn: parent
      text: new Date(root.year, root.month, 1).toLocaleString(Qt.locale(), "MMMM yyyy")
      font.pixelSize: Theme.title
      font.bold: true
    }
    Glyph {
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: Icons.chevronNext
      MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.step(1) }
    }
  }

  Column {
    width: parent.width
    spacing: 4

    DayOfWeekRow {
      width: parent.width
      locale: Qt.locale()
      delegate: Label {
        required property string shortName
        text: shortName.toUpperCase()
        horizontalAlignment: Text.AlignHCenter
        font.pixelSize: Theme.caption
        font.bold: true
        color: Theme.dim
      }
    }

    MonthGrid {
      id: grid
      width: parent.width
      month: root.month
      year: root.year
      locale: Qt.locale()
      delegate: Item {
        required property var model
        implicitWidth: Math.round(36 * Theme.textScale)
        implicitHeight: Math.round(28 * Theme.textScale)

        Rectangle {
          anchors.centerIn: parent
          width: Math.round(28 * Theme.textScale)
          height: Math.round(24 * Theme.textScale)
          color: Theme.fg
          visible: model.today
        }
        Label {
          anchors.centerIn: parent
          text: model.day
          color: model.today ? Theme.bg : Theme.fg
          font.bold: model.today
          opacity: model.month === grid.month ? 1 : 0.3
        }
      }
    }
  }
}
