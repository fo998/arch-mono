.pragma library

// Display panel logic: which scales, resolutions and refresh rates to offer,
// and how screens snap together when one is dragged in the layout map.
//
// Adapted from Omarchy's shell/plugins/panels/monitor/Model.js
// Copyright (c) David Heinemeier Hansson, MIT License (see THIRD-PARTY.md).

function gcd(a, b) {
  while (b) { var r = a % b; a = b; b = r }
  return a
}

function normalizeScale(scale) {
  var n = parseFloat(String(scale || ""))
  if (!isFinite(n)) return ""
  return String(Math.round(n * 100) / 100)
}

// Hyprland only takes a scale that divides the mode into whole logical pixels:
// the nearest one at or above the request, in 1/120 steps.
function cleanScale(scale, width, height) {
  var s = Number(scale), w = Number(width), h = Number(height)
  if (!(s > 0 && w > 0 && h > 0)) return ""
  var divisor = gcd(Math.round(w * 120), Math.round(h * 120))
  var units = Math.round(s * 120)
  if (units > divisor) units = divisor
  while (divisor % units !== 0) units++
  return normalizeScale(units / 120)
}

// The presets that give distinct real scales for this mode, in preset order.
function availableScales(presets, width, height) {
  var seen = {}, list = []
  for (var i = 0; i < presets.length; i++) {
    var real = cleanScale(presets[i], width, height)
    if (real === "" || seen[real] !== undefined) continue
    seen[real] = list.length
    list.push({ label: real + "x", value: Number(real) })
  }
  return list
}

function scaleIndex(options, scale) {
  var best = -1, distance = 0.02
  for (var i = 0; i < options.length; i++) {
    var d = Math.abs(options[i].value - Number(scale))
    if (d < distance) { best = i; distance = d }
  }
  return best
}

// Native resolution and the smaller ones with the same shape, down to 1080p,
// smallest first; the current one always shows.
function resolutionOptions(modes, width, height) {
  var sizes = {}
  for (var i = 0; modes && i < modes.length; i++) {
    var m = /^(\d+)x(\d+)@/.exec(String(modes[i]))
    if (m) sizes[m[1] + "x" + m[2]] = { w: Number(m[1]), h: Number(m[2]) }
  }
  var all = Object.keys(sizes).map(function(k) { return sizes[k] })
  if (!all.length) return []
  all.sort(function(a, b) { return b.w * b.h - a.w * a.h || b.w - a.w })
  var aspect = all[0].w / all[0].h
  var options = all.filter(function(s) {
    return s.h >= 1080 && Math.abs(s.w / s.h - aspect) < 0.01
  }).slice(0, 5).map(function(s) { return s.w + "x" + s.h })
  var current = Number(width) + "x" + Number(height)
  if (sizes[current] && options.indexOf(current) < 0) {
    options.push(current)
    options.sort(function(a, b) { return sizes[b].w * sizes[b].h - sizes[a].w * sizes[a].h })
  }
  return options.reverse()
}

function resolutionLabel(resolution) {
  var m = /^(\d+)x(\d+)$/.exec(String(resolution))
  if (!m) return String(resolution)
  var w = Number(m[1]), h = Number(m[2])
  if (h >= 4320) return "8K"
  if (w >= 5120 && h >= 2880) return "5K"
  if (w >= 3840 && h >= 2160) return "4K"
  return h + "p"
}

// Whole refresh rates from 60 Hz up at this resolution, keeping the exact rate
// the mode advertises; only offered when one of them is above 60.
function refreshOptions(modes, width, height) {
  var prefix = Number(width) + "x" + Number(height) + "@"
  var rates = {}
  for (var i = 0; modes && i < modes.length; i++) {
    var mode = String(modes[i])
    if (mode.indexOf(prefix) !== 0) continue
    var rate = parseFloat(mode.slice(prefix.length))
    if (!(rate >= 59.5)) continue
    var whole = Math.round(rate)
    if (!rates[whole] || rate > rates[whole]) rates[whole] = rate
  }
  var wholes = Object.keys(rates).map(Number).sort(function(a, b) { return a - b })
  if (wholes.length < 2 || wholes[wholes.length - 1] <= 60) return []
  return wholes.map(function(w) { return { label: String(w), rate: Number(rates[w].toFixed(2)) } })
}

// The mode string for a resolution: keep the current refresh rate when the new
// size has it, else the fastest one it offers.
function modeFor(modes, resolution, currentRate) {
  var best = null, bestRate = -1
  for (var i = 0; modes && i < modes.length; i++) {
    var m = /^(\d+x\d+)@([\d.]+)/.exec(String(modes[i]))
    if (!m || m[1] !== resolution) continue
    var rate = parseFloat(m[2])
    if (Math.round(rate) === Math.round(Number(currentRate))) return m[1] + "@" + Number(rate.toFixed(2))
    if (rate > bestRate) { best = m[1] + "@" + Number(rate.toFixed(2)); bestRate = rate }
  }
  return best
}

// ---- Layout. Rects are { name, x, y, w, h } in logical pixels.

function logicalRect(screen, override) {
  var o = override || {}
  var scale = Number(o.scale !== undefined ? o.scale : screen.scale) || 1
  var w = o.width !== undefined ? o.width : Number(screen.width)
  var h = o.height !== undefined ? o.height : Number(screen.height)
  var transform = o.transform !== undefined ? o.transform : Number(screen.transform)
  w = Math.round(w / scale)
  h = Math.round(h / scale)
  if (transform % 2 === 1) { var t = w; w = h; h = t }
  return { name: String(screen.name), x: Number(screen.x) || 0, y: Number(screen.y) || 0, w: w, h: h }
}

function copyRects(rects) {
  var list = []
  for (var i = 0; rects && i < rects.length; i++)
    list.push({ name: rects[i].name, x: rects[i].x, y: rects[i].y, w: rects[i].w, h: rects[i].h })
  return list
}

function overlaps(a, b) {
  return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h
}

function bounds(rects) {
  var b = { x: Infinity, y: Infinity, right: -Infinity, bottom: -Infinity }
  for (var i = 0; i < rects.length; i++) {
    b.x = Math.min(b.x, rects[i].x)
    b.y = Math.min(b.y, rects[i].y)
    b.right = Math.max(b.right, rects[i].x + rects[i].w)
    b.bottom = Math.max(b.bottom, rects[i].y + rects[i].h)
  }
  if (!rects.length) return { x: 0, y: 0, right: 1, bottom: 1, w: 1, h: 1 }
  b.w = b.right - b.x
  b.h = b.bottom - b.y
  return b
}

// Shift everything so the layout starts at 0x0.
function normalize(rects) {
  var b = bounds(rects)
  return rects.map(function(r) { return { name: r.name, x: r.x - b.x, y: r.y - b.y, w: r.w, h: r.h } })
}

// Along an edge shared with another screen: keep at least a pixel of it
// shared, and take the other's start, center or end when within `snap`.
function alignAlong(pos, size, start, length, snap) {
  var aligned = Math.round(Math.max(start - size + 1, Math.min(start + length - 1, pos)))
  var targets = [start, start + (length - size) / 2, start + length - size]
  var best = aligned, bestDistance = snap
  for (var i = 0; i < targets.length; i++) {
    var d = Math.abs(aligned - targets[i])
    if (d <= bestDistance) { best = Math.round(targets[i]); bestDistance = d }
  }
  return best
}

// Where a screen dropped with its corner at (x, y) lands: against a side of
// another one, at the free spot nearest the drop. The whole layout, normalized,
// or null when nothing fits.
function drop(rects, name, x, y, snap) {
  var all = copyRects(rects), moving = null, others = []
  for (var i = 0; i < all.length; i++) {
    if (all[i].name === name) moving = all[i]
    else others.push(all[i])
  }
  if (!moving || !others.length) return null

  var best = null, bestDistance = Infinity
  for (var j = 0; j < others.length; j++) {
    var o = others[j]
    var alongY = alignAlong(y, moving.h, o.y, o.h, snap)
    var alongX = alignAlong(x, moving.w, o.x, o.w, snap)
    var spots = [
      { x: o.x - moving.w, y: alongY }, { x: o.x + o.w, y: alongY },
      { x: alongX, y: o.y - moving.h }, { x: alongX, y: o.y + o.h }
    ]
    for (var c = 0; c < spots.length; c++) {
      var placed = { name: name, x: spots[c].x, y: spots[c].y, w: moving.w, h: moving.h }
      if (others.some(function(r) { return overlaps(placed, r) })) continue
      var d = Math.hypot(placed.x - x, placed.y - y)
      if (d < bestDistance) { best = placed; bestDistance = d }
    }
  }
  if (!best) return null
  return normalize(all.map(function(r) { return r.name === name ? best : r }))
}

// A screen to one side of all the others, centered along it (ctrl + arrows).
function place(rects, name, side) {
  var all = copyRects(rects), moving = null
  for (var i = 0; i < all.length; i++) if (all[i].name === name) moving = all[i]
  var others = all.filter(function(r) { return r.name !== name })
  if (!moving || !others.length) return null
  var b = bounds(others)
  var cx = Math.round(b.x + (b.w - moving.w) / 2)
  var cy = Math.round(b.y + (b.h - moving.h) / 2)
  var p = side === "left" ? { x: b.x - moving.w, y: cy }
    : side === "right" ? { x: b.right, y: cy }
    : side === "above" ? { x: cx, y: b.y - moving.h }
    : { x: cx, y: b.bottom }
  return drop(all, name, p.x, p.y, Infinity)
}

function sameLayout(a, b) {
  if (!a || !b || a.length !== b.length) return false
  for (var i = 0; i < a.length; i++) {
    var match = null
    for (var j = 0; j < b.length; j++) if (b[j].name === a[i].name) match = b[j]
    if (!match || match.x !== a[i].x || match.y !== a[i].y || match.w !== a[i].w || match.h !== a[i].h) return false
  }
  return true
}

// ---- Labels

function laptopName(name) { return /^(eDP|LVDS|DSI)-/.test(String(name || "")) }

function title(screen) {
  if (!screen) return "Display"
  if (laptopName(screen.name)) return "Laptop screen"
  var model = String(screen.model || "").trim()
  if (model && !/^(0x)?[0-9a-f]+$/i.test(model)) return model
  return String(screen.make || "").trim() || String(screen.name)
}

// "2560×1440 · 144 Hz · 108 ppi"; the density only when the EDID's size is believable.
function specs(screen) {
  if (!screen) return ""
  var parts = []
  var w = Number(screen.width), h = Number(screen.height)
  if (w > 0 && h > 0) parts.push(w + "×" + h)
  var hz = Math.round(Number(screen.refreshRate))
  if (hz > 0) parts.push(hz + " Hz")
  var pw = Number(screen.physicalWidth), ph = Number(screen.physicalHeight)
  if (w > 0 && h > 0 && pw > 0 && ph > 0) {
    var across = w / (pw / 25.4), down = h / (ph / 25.4)
    var ppi = Math.round((across + down) / 2)
    if (Math.abs(across - down) / Math.max(across, down) <= 0.1 && ppi >= 50 && ppi <= 600) parts.push(ppi + " ppi")
  }
  return parts.join(" · ")
}
