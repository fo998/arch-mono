pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Network state from NetworkManager, read through nmcli so it works with any
// Quickshell version. `nmcli monitor` tells us when something changes.
Singleton {
  id: root

  // ---- state
  property bool wifiEnabled: true
  property string wifiIface: ""
  property string wiredIface: ""
  property bool wifiConnected: false
  property bool wiredConnected: false
  property string wifiConnection: ""
  property string wiredConnection: ""
  property var networks: []        // [{ ssid, signal, secured, active, known }]
  property var knownNames: []
  property int linkSpeed: 0         // Mb/s of the wired link
  property string ip: ""
  property string gateway: ""

  readonly property string kind: wiredConnected ? "ethernet" : (wifiConnected ? "wifi" : "none")
  readonly property string iface: kind === "ethernet" ? wiredIface : (kind === "wifi" ? wifiIface : "")
  readonly property var activeNetwork: {
    for (var i = 0; i < networks.length; i++) if (networks[i].active) return networks[i]
    return null
  }
  readonly property int signal: activeNetwork ? activeNetwork.signal : 0
  readonly property string ssid: activeNetwork ? activeNetwork.ssid : wifiConnection

  // ---- live stats, sampled only while the network popup is open
  property bool sampling: false
  property real rxRate: 0
  property real txRate: 0
  property real rxTotal: 0
  property real txTotal: 0
  property real pingMs: -1
  property var pingHistory: []
  readonly property real loss: {
    if (pingHistory.length === 0) return 0
    var lost = 0
    for (var i = 0; i < pingHistory.length; i++) if (pingHistory[i] < 0) lost++
    return lost / pingHistory.length
  }

  // ---- per-network action feedback
  property string busySsid: ""
  property string errorSsid: ""
  property string errorText: ""
  property bool scanning: false

  // ---------------------------------------------------------------- helpers
  // nmcli -t escapes ':' and '\' with a backslash.
  function splitTerse(line) {
    var out = [], cur = "", esc = false
    for (var i = 0; i < line.length; i++) {
      var ch = line[i]
      if (esc) { cur += ch; esc = false }
      else if (ch === "\\") esc = true
      else if (ch === ":") { out.push(cur); cur = "" }
      else cur += ch
    }
    out.push(cur)
    return out
  }

  function lines(text) {
    return String(text || "").split("\n").filter(function(l) { return l.length > 0 })
  }

  function isKnown(ssid) { return knownNames.indexOf(ssid) >= 0 }

  function refresh() { refreshTimer.restart() }

  function run(proc) {
    if (proc.running) proc.again = true
    else proc.running = true
  }

  // ---------------------------------------------------------------- actions
  function setWifi(on) {
    wifiEnabled = on
    actionProc.exec(["nmcli", "radio", "wifi", on ? "on" : "off"])
  }

  function rescan() {
    scanning = true
    scanProc.exec(["nmcli", "device", "wifi", "rescan"])
  }

  function connect(ssid, password) {
    errorSsid = ""
    errorText = ""
    busySsid = ssid
    var cmd
    if (isKnown(ssid) && !password) cmd = ["nmcli", "--wait", "20", "connection", "up", "id", ssid]
    else {
      cmd = ["nmcli", "--wait", "20", "device", "wifi", "connect", ssid]
      if (password) cmd.push("password", password)
      if (wifiIface) cmd.push("ifname", wifiIface)
    }
    connectProc.target = ssid
    connectProc.exec(cmd)
  }

  function disconnect(ssid) {
    busySsid = ssid
    actionProc.exec(["nmcli", "connection", "down", "id", ssid])
  }

  function forget(ssid) {
    actionProc.exec(["nmcli", "connection", "delete", "id", ssid])
  }

  // ---------------------------------------------------------------- watchers
  Component.onCompleted: refresh()

  Process {
    id: monitor
    running: true
    command: ["nmcli", "monitor"]
    stdout: SplitParser { onRead: root.refresh() }
    onExited: restartMonitor.start()
  }
  Timer { id: restartMonitor; interval: 3000; onTriggered: monitor.running = true }

  Timer {
    id: refreshTimer
    interval: 250
    onTriggered: {
      root.run(devProc)
      root.run(radioProc)
      root.run(knownProc)
      root.run(listProc)
    }
  }

  // Keep the Wi-Fi list fresh while the popup is open.
  Timer {
    interval: 10000
    repeat: true
    running: root.sampling && root.wifiEnabled
    onTriggered: root.run(listProc)
  }

  Process {
    id: devProc
    property bool again: false
    command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        var wifi = "", wired = "", wifiOn = false, wiredOn = false, wifiConn = "", wiredConn = ""
        var ls = root.lines(text)
        for (var i = 0; i < ls.length; i++) {
          var f = root.splitTerse(ls[i])
          var dev = f[0], type = f[1], state = f[2] || "", conn = f[3] || ""
          var up = state === "connected"
          if (type === "wifi" && (!wifi || up)) { wifi = dev; wifiOn = up; wifiConn = up ? conn : "" }
          if (type === "ethernet" && (!wired || up)) { wired = dev; wiredOn = up; wiredConn = up ? conn : "" }
        }
        root.wifiIface = wifi
        root.wiredIface = wired
        root.wifiConnected = wifiOn
        root.wiredConnected = wiredOn
        root.wifiConnection = wifiConn
        root.wiredConnection = wiredConn
        root.run(addrProc)
        root.run(speedProc)
      }
    }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: radioProc
    property bool again: false
    command: ["nmcli", "-t", "radio", "wifi"]
    stdout: StdioCollector { onStreamFinished: root.wifiEnabled = text.trim() === "enabled" }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: knownProc
    property bool again: false
    command: ["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"]
    stdout: StdioCollector {
      onStreamFinished: {
        var names = []
        var ls = root.lines(text)
        for (var i = 0; i < ls.length; i++) {
          var f = root.splitTerse(ls[i])
          if (f[1] === "802-11-wireless") names.push(f[0])
        }
        root.knownNames = names
        root.networks = root.networks.map(function(n) {
          return { ssid: n.ssid, signal: n.signal, secured: n.secured, active: n.active, known: names.indexOf(n.ssid) >= 0 }
        })
      }
    }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: listProc
    property bool again: false
    command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "device", "wifi", "list"]
    stdout: StdioCollector {
      onStreamFinished: {
        var bySsid = {}
        var ls = root.lines(text)
        for (var i = 0; i < ls.length; i++) {
          var f = root.splitTerse(ls[i])
          var ssid = f[1] || ""
          if (ssid === "") continue
          var net = {
            ssid: ssid,
            signal: parseInt(f[2], 10) || 0,
            secured: (f[3] || "") !== "" && f[3] !== "--",
            active: f[0] === "*",
            known: root.isKnown(ssid)
          }
          var prev = bySsid[ssid]
          if (!prev || net.active || (!prev.active && net.signal > prev.signal)) bySsid[ssid] = net
        }
        var list = Object.keys(bySsid).map(function(k) { return bySsid[k] })
        list.sort(function(a, b) {
          if (a.active !== b.active) return a.active ? -1 : 1
          return b.signal - a.signal
        })
        root.networks = list
      }
    }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: scanProc
    onExited: { root.scanning = false; root.run(listProc) }
  }

  Process {
    id: addrProc
    property bool again: false
    command: ["sh", "-c", "[ -n \"$1\" ] || exit 0; ip -j -4 addr show dev \"$1\"; echo; ip -j route show default dev \"$1\"", "sh", root.iface]
    stdout: StdioCollector {
      onStreamFinished: {
        var ip = "", gw = ""
        var parts = root.lines(text)
        try {
          var a = JSON.parse(parts[0] || "[]")
          if (a.length && a[0].addr_info && a[0].addr_info.length) ip = a[0].addr_info[0].local || ""
        } catch (e) {}
        try {
          var r = JSON.parse(parts[1] || "[]")
          if (r.length) gw = r[0].gateway || ""
        } catch (e) {}
        root.ip = ip
        root.gateway = gw
      }
    }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: speedProc
    property bool again: false
    command: ["sh", "-c", "[ -n \"$1\" ] && cat /sys/class/net/\"$1\"/speed 2>/dev/null || echo 0", "sh", root.wiredIface]
    stdout: StdioCollector { onStreamFinished: root.linkSpeed = Math.max(0, parseInt(text, 10) || 0) }
    onExited: if (again) { again = false; running = true }
  }

  Process {
    id: connectProc
    property string target: ""
    stderr: StdioCollector { id: connectErr }
    stdout: StdioCollector { id: connectOut }
    onExited: function(code) {
      if (code !== 0) {
        var msg = (connectErr.text + " " + connectOut.text).toLowerCase()
        root.errorSsid = target
        if (msg.indexOf("secrets were required") >= 0 || msg.indexOf("password") >= 0 || msg.indexOf("802-1x") >= 0)
          root.errorText = "Wrong password"
        else if (msg.indexOf("no network with ssid") >= 0)
          root.errorText = "Network not found"
        else
          root.errorText = "Failed to connect"
      }
      root.busySsid = ""
      root.refresh()
    }
  }

  Process {
    id: actionProc
    onExited: { root.busySsid = ""; root.refresh() }
  }

  // ---------------------------------------------------------------- stats
  property real lastRx: -1
  property real lastTx: -1
  property real lastSample: 0

  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.sampling && root.iface !== ""
    onRunningChanged: if (!running) { root.lastRx = -1; root.rxRate = 0; root.txRate = 0 }
    onTriggered: root.run(statProc)
  }

  Process {
    id: statProc
    property bool again: false
    command: ["sh", "-c", "cat /sys/class/net/\"$1\"/statistics/rx_bytes /sys/class/net/\"$1\"/statistics/tx_bytes", "sh", root.iface]
    stdout: StdioCollector {
      onStreamFinished: {
        var v = root.lines(text).map(function(s) { return parseFloat(s) || 0 })
        if (v.length < 2) return
        var now = Date.now()
        if (root.lastRx >= 0) {
          var dt = Math.max(0.2, (now - root.lastSample) / 1000)
          root.rxRate = Math.max(0, (v[0] - root.lastRx) / dt)
          root.txRate = Math.max(0, (v[1] - root.lastTx) / dt)
        }
        root.lastRx = v[0]
        root.lastTx = v[1]
        root.lastSample = now
        root.rxTotal = v[0]
        root.txTotal = v[1]
      }
    }
    onExited: if (again) { again = false; running = true }
  }

  Timer {
    interval: 2000
    repeat: true
    triggeredOnStart: true
    running: root.sampling && root.kind !== "none"
    onRunningChanged: if (running) root.pingHistory = []
    onTriggered: root.run(pingProc)
  }

  Process {
    id: pingProc
    property bool again: false
    command: ["ping", "-n", "-c", "1", "-W", "1", "1.1.1.1"]
    stdout: StdioCollector {
      onStreamFinished: {
        var m = text.match(/time[=<]([\d.]+)/)
        var ms = m ? parseFloat(m[1]) : -1
        root.pingMs = ms
        var h = root.pingHistory.slice(-19)
        h.push(ms)
        root.pingHistory = h
      }
    }
    onExited: if (again) { again = false; running = true }
  }
}
