.pragma library
// The settings file (~/.config/apple2-clock/config, key=value) and the clock's text and layout rules.

var PITCH = [8, 9, 10, 11, 12, 14, 16, 20]   // dot rows per text line
var COLOURS = ["#33FF33", "#FFB000", "#33FFFF", "#FFFFFF"]
var DEFAULTS = { content: 3, size: 18, secs: 1, date: 1, units: 0, colour: 0, tint: 0, dots: 1, glow: 0, spacing: 2,
  burn: 0, speed: 20, jump: 60, off: 0, start: 10, blank: 1, monitor: "", place: "London", lat: 51.5074, lon: -0.1278, icao: "EGLL" }
var RANGE = { content: [0, 5], size: [0, 999], secs: [0, 1], date: [0, 5], units: [0, 1], colour: [0, 3], tint: [0, 6], dots: [0, 2],
  glow: [0, 1], spacing: [0, 7], burn: [0, 2], speed: [1, 500], jump: [1, 86400], off: [0, 1440], start: [0, 1440], blank: [0, 1],
  lat: [-90, 90], lon: [-180, 180] }

function set(cfg, key, value) {
  if (!DEFAULTS.hasOwnProperty(key)) return
  var r = RANGE[key]
  if (!r) { cfg[key] = String(value).slice(0, key === "icao" ? 7 : 63); return }
  var n = Number(value)
  if (String(value).trim() === "" || !isFinite(n)) return
  if (key !== "lat" && key !== "lon") n = Math.round(n)
  cfg[key] = Math.min(r[1], Math.max(r[0], n))
}

function parse(text) {
  var cfg = {}, k
  for (k in DEFAULTS) cfg[k] = DEFAULTS[k]
  String(text || "").split("\n").forEach(function(line) {
    line = line.split("#")[0]
    var i = line.indexOf("=")
    if (i > 0) set(cfg, line.slice(0, i).trim(), line.slice(i + 1).trim())
  })
  return cfg
}

function serialize(cfg) {
  var out = "# Apple ][ Clock Screen Saver. Written by the settings window.\n"
  for (var k in DEFAULTS) out += k + "=" + cfg[k] + "\n"
  return out
}

function pad(n) { return n < 10 ? "0" + n : String(n) }

function formatDate(cfg, d) {
  var dd = pad(d.getDate()), mm = pad(d.getMonth() + 1), y = d.getFullYear()
  var mon = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][d.getMonth()]
  return [dd + "/" + mm + "/" + y, dd + "." + mm + "." + y, dd + "-" + mm + "-" + y, dd + " " + mon + " " + y,
          mm + "/" + dd + "/" + y, y + "-" + mm + "-" + dd][cfg.date]
}

function formatTemp(cfg, celsius, fresh) {
  var unit = "\u00B0" + (cfg.units ? "F" : "C")
  if (!fresh || !isFinite(celsius)) return "--" + unit
  return Math.round(cfg.units ? celsius * 9 / 5 + 32 : celsius) + unit
}

// wx: { temp, tmax, tempAt, wind, windAt }, times in ms
function lines(cfg, d, wx) {
  var out = [pad(d.getHours()) + ":" + pad(d.getMinutes()) + (cfg.secs ? ":" + pad(d.getSeconds()) : "")]
  if (cfg.content >= 1) out.push(formatDate(cfg, d))
  if (cfg.content >= 2) {
    var stale = 90 * 60 * 1000, tfresh = wx.tempAt > 0 && d.getTime() - wx.tempAt < stale
    var a = formatTemp(cfg, wx.temp, tfresh), b = formatTemp(cfg, wx.tmax, tfresh)
    var wind = wx.windAt > 0 && d.getTime() - wx.windAt < stale ? wx.wind : "---/--KT"
    out.push(cfg.content === 2 ? a : cfg.content === 3 ? a + " MAX " + b : cfg.content === 4 ? a + "  " + wind : a + " MAX " + b + "  " + wind)
  }
  return out
}

// One dot size k (physical pixels) for the whole screen: the font size in points, shrunk until the text fits.
function layout(cfg, text, screenW, screenH, scale) {
  var len = 0
  text.forEach(function(l) { len = Math.max(len, l.length) })
  var pitch = PITCH[cfg.spacing]
  var k = cfg.size > 0 ? Math.max(1, Math.floor((Math.floor(cfg.size * 96 * scale / 72) + 4) / 8)) : 1000
  var uw = Math.floor(screenW * 92 / 100), uh = Math.floor(screenH * 90 / 100)
  while (k > 1 && !(len * 7 * k <= uw && ((text.length - 1) * pitch + 8) * k <= uh)) k--
  return { k: k, pitch: pitch * k, width: len * 7 * k, height: ((text.length - 1) * pitch + 8) * k }
}

function bounce(u, d) {
  if (d <= 0) return Math.floor(d / 2)
  var p = u % (2 * d)
  if (p < 0) p += 2 * d
  return Math.floor(p <= d ? p : 2 * d - p)
}
