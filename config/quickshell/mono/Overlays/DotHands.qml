import QtQuick

// The Creation of Adam in dots, drawn live so it can move.
//
// Intro: each hand comes in from its own side of the screen as a loose swarm of
// dots that settle into place, fingertips first and the arms last.
// Loop: a gentle swell runs from the left arm to the touching fingertips and on
// through the right arm, then rests and starts again.
//
// Only QtQuick is used here, so the same file can be previewed outside the shell.
Item {
  id: root

  property string art: ""        // dot-art text: "O" big dot, "." small dot
  property int gap: 3            // empty columns kept between the fingertips
  property bool loop: true       // run the swell once the hands have settled
  property bool autoplay: true   // drive t and band with the animations below
  property color color: "white"

  // Animation state. With autoplay off, set these by hand (previews, tests).
  property real t: 0             // seconds into the intro
  property real band: -1000      // column at the centre of the swell

  readonly property var layout: parse(art, gap)
  readonly property real cw: layout.cols > 0 ? width / layout.cols : 0   // column pitch
  readonly property real rh: cw * 26.986 / 14.345                        // row pitch
  readonly property real originY: height / 2 - (layout.rows - 1) * rh / 2
  readonly property real sigma: 4.5                                      // swell width, columns
  readonly property bool settled: t >= layout.introLength

  // Start the wallpaper: with the intro, or already settled.
  function start(withIntro) {
    introAnim.stop()
    if (withIntro && layout.introLength > 0) {
      t = 0
      if (autoplay) introAnim.start()
    } else {
      t = layout.introLength
    }
  }

  // Small seeded random generator, so every login looks the same.
  function rng(seed) {
    var s = seed >>> 0
    return function() {
      s = (Math.imul(s, 1664525) + 1013904223) >>> 0
      return s / 4294967296
    }
  }

  function parse(text, keepGap) {
    var lines = String(text || "").replace(/\r/g, "").split("\n")
    while (lines.length && lines[lines.length - 1].trim() === "") lines.pop()
    var rows = lines.length, w = 0, r, c, i
    for (r = 0; r < rows; r++) w = Math.max(w, lines[r].length)
    var empty = { cols: 0, rows: 0, columns: [], touch: 0, introLength: 0 }
    if (!rows || !w) return empty

    // The widest run of empty columns is the space between the hands.
    var best = -1, s = 0, e = -1, run = -1
    for (c = 0; c <= w; c++) {
      var isEmpty = c < w
      for (r = 0; r < rows && isEmpty; r++) if ((lines[r][c] || " ") !== " ") isEmpty = false
      if (isEmpty && run < 0) run = c
      if (!isEmpty && run >= 0) {
        if (c - run > best) { best = c - run; s = run; e = c - 1 }
        run = -1
      }
    }

    // Keep `keepGap` of those columns and drop the rest.
    var keep = []
    for (c = 0; c < w; c++) if (best < 0 || c < s + keepGap || c > e) keep.push(c)
    var cols = keep.length
    var leftCols = 0                       // columns 0 .. leftCols-1 are the left hand
    while (leftCols < cols && keep[leftCols] < s) leftCols++
    var rightStart = leftCols              // first column of the right hand
    while (rightStart < cols && keep[rightStart] <= e && keep[rightStart] >= s) rightStart++
    if (best < 0) { leftCols = Math.floor(cols / 2); rightStart = leftCols }

    var random = rng(1512)
    var columns = [], longest = 0
    for (i = 0; i < cols; i++) {
      var left = i < leftCols
      // 0 at the fingertip, 1 at the screen edge.
      var u = left ? (leftCols - 1 - i) / Math.max(1, leftCols - 1)
                   : (i - rightStart) / Math.max(1, cols - 1 - rightStart)
      var dots = []
      for (r = 0; r < rows; r++) {
        var ch = lines[r][keep[i]] || " "
        if (ch !== "O" && ch !== ".") continue
        var arrive = 1.0 + 1.5 * u + 0.15 * random()
        var begin = Math.max(0, arrive - (0.85 + 0.35 * random()))
        var from = 0.04 + 0.14 * random()                 // how far past the edge it starts
        var spread = (random() * 2 - 1) * (0.5 + 2.5 * random() * random())
        dots.push({
          r: r,
          big: ch === "O",
          begin: begin,
          dur: arrive - begin,
          sx: left ? -from : 1 + from,                       // start x, in screen widths
          jy: spread                                         // start offset, in rows
        })
        longest = Math.max(longest, arrive)
      }
      if (dots.length) columns.push({ i: i, dots: dots })
    }
    return {
      cols: cols,
      rows: rows,
      columns: columns,
      touch: (leftCols - 1 + rightStart) / 2,
      introLength: longest + 0.05
    }
  }

  Repeater {
    model: root.layout.columns

    delegate: Item {
      id: column
      required property var modelData
      readonly property real cx: (modelData.i + 0.5) * root.cw
      // How much this column is swelling right now (0 when the band is far).
      readonly property real swell: {
        var d = (modelData.i - root.band) / root.sigma
        var v = Math.exp(-0.5 * d * d)
        return v < 0.004 ? 0 : v
      }

      Repeater {
        model: column.modelData.dots

        delegate: Rectangle {
          id: dot
          required property var modelData
          readonly property bool big: modelData.big
          readonly property real size: (big ? 0.697 : 0.279) * root.cw
          // Small dots sit a little lower, like a period on a baseline.
          readonly property real cy: root.originY + modelData.r * root.rh + (big ? 0 : 0.3486 * root.cw)
          // Remaining distance of the flight: 1 at the start, 0 once settled, -1 before it starts.
          readonly property real k: {
            var p = (root.t - modelData.begin) / modelData.dur
            if (p <= 0) return -1
            if (p >= 1) return 0
            return Math.pow(1 - p, 3)
          }

          width: size
          height: size
          radius: size / 2
          color: root.color
          antialiasing: true
          x: column.cx - size / 2 + (k > 0 ? (modelData.sx * root.width - column.cx) * k : 0)
          y: cy - size / 2 + (k > 0 ? modelData.jy * root.rh * k : 0)
          opacity: k < 0 ? 0 : 0.35 + 0.65 * Math.pow(1 - k, 4)
          scale: 1 + column.swell * (big ? 0.24 : 0.85)
        }
      }
    }
  }

  NumberAnimation {
    id: introAnim
    target: root
    property: "t"
    from: 0
    to: root.layout.introLength
    duration: root.layout.introLength * 1000
  }

  // One pass takes about 8 seconds: left arm to the fingertips, a short pause
  // where they touch, on through the right arm, then a rest.
  SequentialAnimation {
    running: root.autoplay && root.loop && root.settled && root.layout.cols > 0
    loops: Animation.Infinite
    onRunningChanged: if (!running) root.band = -1000

    PauseAnimation { duration: 1200 }
    NumberAnimation {
      target: root; property: "band"
      from: -3.5 * root.sigma; to: root.layout.touch
      duration: 3200; easing.type: Easing.InOutSine
    }
    PauseAnimation { duration: 250 }
    NumberAnimation {
      target: root; property: "band"
      from: root.layout.touch; to: root.layout.cols - 1 + 3.5 * root.sigma
      duration: 3400; easing.type: Easing.InOutSine
    }
    PropertyAction { target: root; property: "band"; value: -1000 }
  }
}
