import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Ui

BarPopup {
  id: root
  contentWidth: 370

  readonly property var dev: UPower.displayDevice
  readonly property real level: !dev ? 0 : (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage)
  readonly property bool plugged: !UPower.onBattery
  readonly property bool full: dev !== null && (dev.state === UPowerDeviceState.FullyCharged || (plugged && level >= 0.99))
  property string cycles: "-"

  onOpenChanged: if (open) cycleProc.running = true

  Process {
    id: cycleProc
    command: ["sh", "-c", "for f in /sys/class/power_supply/BAT*/cycle_count; do [ -r \"$f\" ] && cat \"$f\" && exit; done; echo -"]
    stdout: StdioCollector { onStreamFinished: root.cycles = text.trim() || "-" }
  }

  Hero {
    icon: Icons.battery(root.level, root.plugged)
    title: "Battery"
    meta: root.full ? "Fully charged" : (root.plugged ? "Charging" : "On battery")

    Label {
      text: Math.round(root.level * 100) + "%"
      font.pixelSize: Theme.display
      font.bold: true
    }
  }

  Rectangle {
    width: parent.width
    height: 6
    radius: 3
    color: Theme.track
    Rectangle {
      width: parent.width * Math.max(0, Math.min(1, root.level))
      height: parent.height
      radius: 3
      color: Theme.fg
    }
  }

  StatGrid {
    rows: [
      ["Battery size", root.dev && root.dev.energyCapacity > 0 ? Math.round(root.dev.energyCapacity) + "Wh" : "-",
       root.plugged ? "Time to full" : "Time left",
       root.dev ? Fmt.duration(root.plugged ? root.dev.timeToFull : root.dev.timeToEmpty) : "-"],
      ["Charge cycles", root.cycles,
       root.plugged ? "Charging" : "Drawing",
       root.dev && Math.abs(root.dev.changeRate) > 0.05 ? Math.abs(root.dev.changeRate).toFixed(1) + " W" : "-"]
    ]
  }

  Separator {}

  SectionHeader { text: "Power profile" }

  Row {
    id: profiles
    width: parent.width
    spacing: 8
    readonly property var options: PowerProfiles.hasPerformanceProfile
      ? [[PowerProfile.PowerSaver, "Power-saver", Icons.powerSaver], [PowerProfile.Balanced, "Balanced", Icons.balanced], [PowerProfile.Performance, "Performance", Icons.performance]]
      : [[PowerProfile.PowerSaver, "Power-saver", Icons.powerSaver], [PowerProfile.Balanced, "Balanced", Icons.balanced]]

    Repeater {
      model: profiles.options
      delegate: PillButton {
        required property var modelData
        width: (profiles.width - profiles.spacing * (profiles.options.length - 1)) / profiles.options.length
        icon: modelData[2]
        text: modelData[1]
        selected: PowerProfiles.profile === modelData[0]
        onClicked: PowerProfiles.profile = modelData[0]
      }
    }
  }
}
