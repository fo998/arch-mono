import QtQuick
import qs.Commons
import qs.Ui
import qs.Services

BarPopup {
  id: root
  contentWidth: 400

  property string passwordFor: ""

  onOpenChanged: {
    Net.sampling = open
    if (open) {
      Net.refresh()
      if (Net.wifiEnabled) Net.rescan()
    } else {
      passwordFor = ""
    }
  }

  function signalWords(s) {
    if (s >= 75) return "Full bars"
    if (s >= 50) return "Good signal"
    if (s >= 25) return "Fair signal"
    return "Weak signal"
  }

  function activate(net) {
    if (net.active) Net.disconnect(net.ssid)
    else if (net.secured && !net.known) {
      passwordFor = passwordFor === net.ssid ? "" : net.ssid
      if (passwordFor !== "") Qt.callLater(passwordField.focusInput)
    }
    else Net.connect(net.ssid, "")
  }

  function submitPassword() {
    if (passwordField.text.length === 0) return
    Net.connect(passwordFor, passwordField.text)
    passwordField.text = ""
    passwordFor = ""
  }

  Hero {
    icon: Net.kind === "ethernet" ? Icons.ethernet
        : Net.kind === "wifi" ? Icons.wifi(Net.signal)
        : (Net.wifiEnabled ? Icons.wifiNone : Icons.wifiOff)
    iconOpacity: Net.kind === "none" ? 0.5 : 1
    title: Net.kind === "ethernet" ? "Ethernet" + (Net.linkSpeed > 0 ? " (" + Fmt.linkSpeed(Net.linkSpeed) + ")" : "")
         : Net.kind === "wifi" ? (Net.ssid || "Wi-Fi")
         : (Net.wifiEnabled ? "Not connected" : "Wi-Fi off")
    meta: Net.kind === "ethernet" ? "Wiring bits"
        : Net.kind === "wifi" ? root.signalWords(Net.signal)
        : (Net.wifiEnabled ? "Offline" : "Radio silence")

    Toggle {
      visible: Net.wifiIface !== ""
      checked: Net.wifiEnabled
      onToggled: function(value) { Net.setWifi(value) }
    }
  }

  StatGrid {
    visible: Net.kind !== "none"
    rows: [
      ["Ping", Net.pingMs < 0 ? "-" : Math.round(Net.pingMs) + " ms", "Packet Loss", Math.round(Net.loss * 100) + "%"],
      ["Receiving", Fmt.rate(Net.rxRate), "Sending", Fmt.rate(Net.txRate)],
      ["Downloaded", Fmt.bytes(Net.rxTotal), "Uploaded", Fmt.bytes(Net.txTotal)],
      ["IP Address", Net.ip || "-", "Gateway", Net.gateway || "--"]
    ]
  }

  Separator { visible: Net.wifiIface !== "" && Net.wifiEnabled }

  // Password prompt for a new secured network. It lives outside the lists so
  // a list refresh never wipes what you are typing.
  Column {
    visible: root.passwordFor !== ""
    width: parent.width
    spacing: 8

    SectionHeader { text: "Password for " + root.passwordFor }
    Row {
      width: parent.width
      spacing: 8
      TextField {
        id: passwordField
        width: parent.width - connectButton.width - 8
        password: true
        placeholder: "Wi-Fi password"
        onAccepted: root.submitPassword()
        onEscaped: root.passwordFor = ""
      }
      PillButton { id: connectButton; text: "Connect"; onClicked: root.submitPassword() }
    }
  }

  Flickable {
    visible: Net.wifiIface !== "" && Net.wifiEnabled
    width: parent.width
    height: Math.min(lists.implicitHeight, 330)
    contentHeight: lists.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: lists
      width: parent.width
      spacing: 4

      readonly property var known: Net.networks.filter(function(n) { return n.known })
      readonly property var other: Net.networks.filter(function(n) { return !n.known })

      SectionHeader { text: "Known networks"; visible: lists.known.length > 0 }
      Repeater { model: lists.known; delegate: networkRow }

      Item { width: 1; height: 8; visible: lists.known.length > 0 && lists.other.length > 0 }

      SectionHeader { text: Net.scanning ? "Other networks  ·  scanning" : "Other networks"; visible: lists.other.length > 0 }
      Repeater { model: lists.other; delegate: networkRow }

      Label {
        visible: Net.networks.length === 0
        text: Net.scanning ? "Scanning…" : "No networks found"
        color: Theme.dim
      }
    }
  }

  Component {
    id: networkRow

    ListRow {
      required property var modelData
      readonly property bool busy: Net.busySsid === modelData.ssid
      readonly property bool failed: Net.errorSsid === modelData.ssid && Net.errorText !== ""

      icon: Icons.wifi(modelData.signal)
      title: modelData.ssid
      subtitle: busy ? (modelData.active ? "Disconnecting…" : "Connecting…")
              : failed ? Net.errorText
              : (modelData.active ? "Connected" : "")
      selected: modelData.active
      onClicked: root.activate(modelData)
      onRightClicked: if (modelData.known) Net.forget(modelData.ssid)

      Glyph {
        visible: modelData.known && !modelData.active
        text: Icons.forget
        size: Theme.small
        color: Theme.dim
        MouseArea {
          anchors.fill: parent
          anchors.margins: -4
          cursorShape: Qt.PointingHandCursor
          onClicked: Net.forget(modelData.ssid)
        }
      }
      Glyph {
        visible: modelData.secured
        text: Icons.lock
        size: Theme.small
        color: Theme.dim
      }
    }
  }
}
