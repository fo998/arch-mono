pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monochrome palette (same values as Omarchy's "vantablack" theme) and the
// shared sizes every widget uses. Change a value here and the whole shell follows.
Singleton {
  // ---- text size: the display panel's TEXT SIZE slider writes it (scripts/textsize)
  // to ~/.local/state/arch-mono/text-size; every size below follows it live.
  property int textSize: 12
  readonly property real textScale: textSize / 12

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/arch-mono/text-size"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      var n = parseInt(text())
      if (n >= 10 && n <= 16) textSize = n
    }
  }

  // ---- colors
  readonly property color bg: "#000000"
  readonly property color fg: "#ffffff"
  readonly property color dim: "#b6b6b6"        // secondary text
  readonly property color muted: "#8d8d8d"      // accent / popup border
  readonly property color faint: "#666666"      // control outlines
  readonly property color line: "#262626"       // separators
  readonly property color selected: "#2e2e2e"   // chosen row / button
  readonly property color hover: "#141414"
  readonly property color track: "#3a3a3a"      // slider remainder
  readonly property color knobOff: "#cccccc"

  // ---- type
  readonly property string font: "JetBrainsMono Nerd Font"
  readonly property int caption: textSize - 2
  readonly property int small: textSize - 1
  readonly property int body: textSize
  readonly property int subtitle: textSize + 1
  readonly property int title: textSize + 2
  readonly property int icon: textSize + 2
  readonly property int iconLarge: textSize + 6
  readonly property int display: textSize * 2

  // ---- layout
  readonly property int barHeight: Math.round(26 * textScale)
  readonly property int gap: 5               // popup distance from the bar / screen edge
  readonly property int border: 2            // popup and overlay frame
  readonly property int padding: 18          // inside a popup
  readonly property int sectionGap: 14
  readonly property int rowHeight: Math.round(34 * textScale)
  readonly property int controlHeight: Math.round(28 * textScale)
  readonly property int anim: 120

  // ---- programs
  readonly property string terminal: "warp-terminal"   // Super + Enter, the Arch menu
  readonly property string terminalRun: "foot"         // runs commands (Warp can't be given one)

  // ---- wallpaper
  readonly property int wallpaperGap: 3          // empty columns between the fingertips
  readonly property bool wallpaperIntro: true    // hands fly in at login
  readonly property bool wallpaperLoop: true     // swell running through the hands
}
