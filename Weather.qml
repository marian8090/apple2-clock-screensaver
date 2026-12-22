import QtQuick

// Open-Meteo temperature (and model wind) plus, if a station is set, the METAR wind. Fetches only while active.
Item {
  id: root

  property var cfg
  property bool active: false
  property var reading: ({ temp: NaN, tmax: NaN, tempAt: 0, wind: "", windAt: 0 })
  property string source: ""      // the location the data belongs to
  property real nextForecast: 0
  property real nextMetar: 0

  function update(fields) {
    var next = {}
    for (var k in reading) next[k] = reading[k]
    for (var f in fields) next[f] = fields[f]
    reading = next
  }

  function get(url, done) {
    var xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE) return
      if (xhr.status === 200 && xhr.responseText.length < 65536) done(xhr.responseText)
    }
    xhr.open("GET", url)
    xhr.send()
  }

  function wind(dir, speed, gust) {
    if (speed <= 0 && gust <= 0) return "CALM"
    var pad = function(n, w) { return String(n).padStart(w, "0") }
    return pad(dir, 3) + "/" + pad(speed, 2) + (gust > 0 ? "G" + pad(gust, 2) : "") + "KT"
  }

  function forecast() {
    var wanted = source
    get("https://api.open-meteo.com/v1/forecast?latitude=" + cfg.lat.toFixed(4) + "&longitude=" + cfg.lon.toFixed(4)
        + "&current=temperature_2m,wind_speed_10m,wind_direction_10m,wind_gusts_10m&daily=temperature_2m_max"
        + "&wind_speed_unit=kn&timezone=auto&forecast_days=1", function(body) {
      var j, c
      try { j = JSON.parse(body); c = j.current } catch (e) { return }
      if (wanted !== root.source || !c || !isFinite(c.temperature_2m)) return
      var fields = { temp: Number(c.temperature_2m), tmax: Number(j.daily && j.daily.temperature_2m_max[0]), tempAt: Date.now() }
      if (!root.cfg.icao && isFinite(c.wind_speed_10m) && isFinite(c.wind_direction_10m)) {
        var s = Math.round(c.wind_speed_10m), g = Math.round(c.wind_gusts_10m || 0)
        var d = (Math.round(c.wind_direction_10m / 10) % 36) * 10
        fields.wind = root.wind(d || 360, s, g - s >= 10 ? g : 0)
        fields.windAt = fields.tempAt
      }
      root.update(fields)
      root.nextForecast = Date.now() + 600000
    })
  }

  function metar() {
    var wanted = source
    get("https://aviationweather.gov/api/data/metar?format=raw&ids=" + encodeURIComponent(cfg.icao), function(body) {
      var m = body.match(/\s(\d{3}|VRB)(\d{2,3})(G\d{2,3})?KT\s/)
      if (wanted !== root.source || !m) return
      var calm = Number(m[2]) === 0 && !m[3]
      root.update({ wind: calm ? "CALM" : m[1] + "/" + m[2] + (m[3] || "") + "KT", windAt: Date.now() })
      root.nextMetar = Date.now() + 300000
    })
  }

  function poll() {
    if (!active || !cfg) return
    var here = cfg.lat.toFixed(4) + "," + cfg.lon.toFixed(4) + "," + cfg.icao
    if (here !== source) {
      source = here
      reading = { temp: NaN, tmax: NaN, tempAt: 0, wind: "", windAt: 0 }
      nextForecast = nextMetar = 0
    }
    var now = Date.now()
    if (now >= nextForecast) { nextForecast = now + 60000; forecast() }
    if (cfg.icao && now >= nextMetar) { nextMetar = now + 60000; metar() }
  }

  onActiveChanged: poll()
  onCfgChanged: poll()

  Timer {
    interval: 5000
    repeat: true
    running: root.active
    onTriggered: root.poll()
  }
}
