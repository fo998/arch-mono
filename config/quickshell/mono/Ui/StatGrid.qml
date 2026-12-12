import QtQuick
import qs.Commons

// Two-column "label  value | label  value" grid (network and battery stats).
// rows: [[label, value, label, value], ...]. The row count is the model, so
// rows update in place instead of being rebuilt every second.
Column {
  id: root
  property var rows: []
  width: parent ? parent.width : 300
  spacing: 6

  Repeater {
    model: root.rows.length
    delegate: Item {
      id: rowItem
      required property int index
      readonly property var row: root.rows[index] || []
      width: root.width
      height: Theme.body + 6

      Item {
        width: root.width / 2 - 12
        height: parent.height
        Label { anchors.left: parent.left; text: rowItem.row[0] || ""; color: Theme.dim }
        Label { anchors.right: parent.right; text: rowItem.row[1] === undefined ? "" : String(rowItem.row[1]) }
      }
      Item {
        x: root.width / 2 + 12
        width: root.width / 2 - 12
        height: parent.height
        Label { anchors.left: parent.left; text: rowItem.row[2] || ""; color: Theme.dim }
        Label { anchors.right: parent.right; text: rowItem.row[3] === undefined ? "" : String(rowItem.row[3]) }
      }
    }
  }
}
