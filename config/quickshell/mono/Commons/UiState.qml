pragma Singleton
import QtQuick

// Which overlay or bar popup is open. Only one bar popup is open at a time:
// its key is "<name>@<screen>".
QtObject {
  property string popup: ""
  property bool launcher: false
  property bool menu: false
  property bool displays: false

  function toggle(key) { popup = popup === key ? "" : key }
  function closeAll() { popup = ""; launcher = false; menu = false; displays = false }
}
