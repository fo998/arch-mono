pragma Singleton
import QtQuick

// Nerd Font glyphs (JetBrainsMono Nerd Font), by code point so the source
// stays readable in any editor.
QtObject {
  function g(cp) { return String.fromCodePoint(cp) }

  readonly property string arch: g(0xF303)
  readonly property string chevronLeft: g(0xF104)
  readonly property string workspaceActive: g(0xF14FB)

  readonly property string ethernet: g(0xF0200)
  readonly property string wifiOff: g(0xF05AA)
  readonly property string wifiNone: g(0xF092E)
  readonly property string lock: g(0xF033E)
  readonly property string forget: g(0xF01B4)
  function wifi(signal) {          // signal: 0..100
    if (signal >= 75) return g(0xF0928)
    if (signal >= 50) return g(0xF0925)
    if (signal >= 25) return g(0xF0922)
    return g(0xF091F)
  }

  readonly property string bluetooth: g(0xF00AF)
  readonly property string bluetoothOff: g(0xF00B2)
  readonly property string bluetoothConnected: g(0xF00B1)
  function btDevice(icon) {
    var s = String(icon || "")
    if (s.indexOf("audio") >= 0 || s.indexOf("headset") >= 0 || s.indexOf("headphone") >= 0) return g(0xF02CB)
    if (s.indexOf("keyboard") >= 0) return g(0xF030C)
    if (s.indexOf("mouse") >= 0) return g(0xF037D)
    if (s.indexOf("phone") >= 0) return g(0xF011C)
    if (s.indexOf("gaming") >= 0 || s.indexOf("joystick") >= 0) return g(0xF0297)
    return g(0xF00AF)
  }

  function volume(v, muted) {      // v: 0..1
    if (muted || v <= 0) return g(0xF075F)
    if (v >= 0.66) return g(0xF057E)
    if (v >= 0.33) return g(0xF0580)
    return g(0xF057F)
  }
  readonly property string mic: g(0xF036C)
  readonly property string micOff: g(0xF036D)
  readonly property string speaker: g(0xF04C3)
  readonly property string monitor: g(0xF0379)
  readonly property string monitors: g(0xF037A)
  readonly property string mirror: g(0xF1483)
  readonly property string laptop: g(0xF0322)
  readonly property string check: g(0xF012C)
  readonly property string headphones: g(0xF02CB)
  readonly property string brightness: g(0xF00E0)
  readonly property string rotate: g(0xF0467)

  function battery(p, charging) {  // p: 0..1
    var level = Math.max(0, Math.min(10, Math.round(p * 10)))
    if (charging) {
      var c = [0xF089C, 0xF089C, 0xF0086, 0xF0087, 0xF0088, 0xF089D, 0xF0089, 0xF089E, 0xF008A, 0xF008B, 0xF0085]
      return g(c[level])
    }
    if (level <= 0) return g(0xF008E)
    if (level >= 10) return g(0xF0079)
    return g(0xF007A + level - 1)
  }
  readonly property string plug: g(0xF06A5)
  readonly property string powerSaver: g(0xF032A)
  readonly property string balanced: g(0xF0F85)
  readonly property string performance: g(0xF04C5)

  readonly property string search: g(0xF0349)
  readonly property string apps: g(0xF003B)
  readonly property string terminal: g(0xF018D)
  readonly property string update: g(0xF01DA)
  readonly property string screenshot: g(0xF0100)
  readonly property string video: g(0xF0567)
  readonly property string record: g(0xF044A)
  readonly property string sleep: g(0xF04B2)
  readonly property string logout: g(0xF0343)
  readonly property string restart: g(0xF0709)
  readonly property string power: g(0xF0425)
  readonly property string bell: g(0xF009A)
  readonly property string close: g(0xF0156)
  readonly property string chevronPrev: g(0xF0141)
  readonly property string chevronNext: g(0xF0142)
}
