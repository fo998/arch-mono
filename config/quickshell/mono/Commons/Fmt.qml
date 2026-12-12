pragma Singleton
import QtQuick

QtObject {
  function bytes(n) {
    n = Number(n) || 0
    var units = ["B", "KB", "MB", "GB", "TB"]
    var i = 0
    while (n >= 1000 && i < units.length - 1) { n /= 1000; i++ }
    return (i === 0 ? Math.round(n) : n.toFixed(n < 10 ? 2 : 1)) + " " + units[i]
  }
  function rate(n) { return bytes(n) + "/s" }
  function percent(v) { return Math.round(Math.max(0, v) * 100) + "%" }
  function duration(seconds) {
    seconds = Math.round(Number(seconds) || 0)
    if (seconds <= 0) return "-"
    var h = Math.floor(seconds / 3600), m = Math.floor((seconds % 3600) / 60)
    return h > 0 ? h + "h " + m + "m" : m + "m"
  }
  function clock(seconds) {         // 75 -> "1:15", 3725 -> "1:02:05"
    seconds = Math.max(0, Math.floor(Number(seconds) || 0))
    var h = Math.floor(seconds / 3600), m = Math.floor((seconds % 3600) / 60), s = seconds % 60
    var ss = (s < 10 ? "0" : "") + s
    return h > 0 ? h + ":" + (m < 10 ? "0" : "") + m + ":" + ss : m + ":" + ss
  }
  function linkSpeed(mbit) {
    mbit = Number(mbit) || 0
    if (mbit <= 0) return ""
    if (mbit >= 1000) return (mbit / 1000).toString().replace(/\.0$/, "") + "gbit"
    return mbit + "mbit"
  }
}
