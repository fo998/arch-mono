pragma Singleton
import QtQuick

// Monochrome palette (same values as Omarchy's "vantablack" theme) and the
// shared sizes every widget uses. Change a value here and the whole shell follows.
QtObject {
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
  readonly property int caption: 10
  readonly property int small: 11
  readonly property int body: 12
  readonly property int subtitle: 13
  readonly property int title: 14
  readonly property int icon: 14
  readonly property int iconLarge: 18
  readonly property int display: 24

  // ---- layout
  readonly property int barHeight: 26
  readonly property int gap: 5               // popup distance from the bar / screen edge
  readonly property int border: 2            // popup and overlay frame
  readonly property int padding: 18          // inside a popup
  readonly property int sectionGap: 14
  readonly property int rowHeight: 34
  readonly property int controlHeight: 28
  readonly property int anim: 120

  // ---- programs
  readonly property string terminal: "warp-terminal"   // Super + Enter, the Arch menu
  readonly property string terminalRun: "foot"         // runs commands (Warp can't be given one)

  // ---- wallpaper
  readonly property int wallpaperGap: 3          // empty columns between the fingertips
  readonly property bool wallpaperIntro: true    // hands fly in at login
  readonly property bool wallpaperLoop: true     // swell running through the hands
}
