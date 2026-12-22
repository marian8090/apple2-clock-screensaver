import QtQuick
import QtQuick.Controls.Fusion
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import "Config.js" as Config

// The settings window. Changes are kept in "draft" until Save.
FloatingWindow {
  id: window

  property var service
  property var draft: copy(service.cfg)
  property int stockSeconds: 0      // Omarchy's own screensaver timeout, 0 = off
  signal done()

  title: "Apple ][ Clock Screen Saver"
  color: Color.popups.background
  implicitWidth: Math.max(540, form.implicitWidth + 24)
  implicitHeight: form.implicitHeight + 24
  minimumSize: Qt.size(implicitWidth, implicitHeight)
  maximumSize: Qt.size(implicitWidth, implicitHeight)
  onVisibleChanged: if (!visible) done()

  function copy(o) { var n = {}; for (var k in o) n[k] = o[k]; return n }
  function change(key, value) {
    var next = copy(draft)
    Config.set(next, key, value)
    draft = next
  }

  // Look up the typed place if it changed, then run `then`.
  function resolve(then) {
    var q = place.text.trim()
    if (!q) { note.text = "Type a town or city, or \"latitude, longitude\"."; return }
    if (q === draft.place) { then(); return }
    var m = q.match(/^(-?[\d.]+)\s*,\s*(-?[\d.]+)$/)
    if (m) { change("place", q); change("lat", m[1]); change("lon", m[2]); then(); return }
    note.text = "Looking up…"
    var xhr = new XMLHttpRequest()
    xhr.onreadystatechange = function() {
      if (xhr.readyState !== XMLHttpRequest.DONE) return
      var r
      try { if (xhr.responseText.length > 65536) throw 0; r = JSON.parse(xhr.responseText).results[0] } catch (e) { note.text = "Place not found (or no internet connection)."; return }
      change("place", r.name); change("lat", r.latitude); change("lon", r.longitude)
      place.text = draft.place
      note.text = ""
      then()
    }
    xhr.open("GET", "https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name=" + encodeURIComponent(q))
    xhr.send()
  }

  function read() {
    change("icao", icao.text.replace(/[^A-Za-z0-9]/g, "").toUpperCase())
    return draft
  }

  Process {
    id: stockProbe
    running: true
    command: ["jq", "-r", ".idle.screensaver // 150", window.service.home + "/.config/omarchy/shell.json"]
    stdout: StdioCollector { onStreamFinished: window.stockSeconds = Number(text) || 0 }
  }
  Process {
    id: stockOff
    command: ["bash", "-c", "f=\"$HOME/.config/omarchy/shell.json\"; t=$(jq '.idle.screensaver = 0' \"$f\") && printf '%s\\n' \"$t\" > \"$f.tmp\" && mv \"$f.tmp\" \"$f\""]
    onExited: stockProbe.running = true
  }

  component Name: Label { textFormat: Text.PlainText }
  component Choice: ComboBox {
    property string key
    Layout.fillWidth: true
    currentIndex: window.draft[key]
    onActivated: index => window.change(key, index)
  }
  component Spin: SpinBox {
    property string key
    Layout.fillWidth: true
    editable: true
    from: Config.RANGE[key][0]
    to: Config.RANGE[key][1]
    value: window.draft[key]
    onValueModified: window.change(key, value)
  }
  component Flag: CheckBox {
    property string key
    checked: window.draft[key] === 1
    onToggled: window.change(key, checked ? 1 : 0)
  }

  Pane {
    anchors.fill: parent
    padding: 0
    background: null
    palette.window: Color.popups.background
    palette.windowText: Color.popups.text
    palette.base: Color.popups.background
    palette.text: Color.popups.text
    palette.button: Color.popups.background
    palette.buttonText: Color.popups.text
    palette.highlight: Color.accent

    GridLayout {
      id: form
      anchors { fill: parent; margins: 12 }
      columns: 2
      columnSpacing: 14
      rowSpacing: 1

      Name {
        Layout.columnSpan: 2
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 8
        text: "Apple ][ Clock Screen Saver"
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      Name { text: "Weather place" }
      RowLayout {
        TextField { id: place; Layout.fillWidth: true; text: window.service.cfg.place; onAccepted: window.resolve(() => {}) }
        Button { text: "Find"; onClicked: window.resolve(() => {}) }
      }
      Item { implicitWidth: 1 }
      Name {
        id: note
        Layout.fillWidth: true
        elide: Text.ElideRight
        property string where: window.draft.place + "  (" + window.draft.lat.toFixed(4) + ", " + window.draft.lon.toFixed(4) + ")"
        Component.onCompleted: text = where
        onWhereChanged: text = where
      }
      Name { text: "Wind station (ICAO)" }
      TextField { id: icao; Layout.fillWidth: true; text: window.service.cfg.icao; placeholderText: "blank = model wind"; maximumLength: 7 }

      Name { text: "Content" }
      Choice { key: "content"; model: ["Time", "Time, date", "+ Temperature", "+ Temperature, day's max", "+ Temperature, wind", "+ Temperature, day's max, wind"] }
      Name { text: "Font size (pt, 0 = biggest)" }
      Spin { key: "size" }
      Name { text: "Line spacing" }
      Choice { key: "spacing"; model: ["Tight (100%)", "112%", "Normal (125%)", "137%", "150%", "175%", "200%", "250%"] }
      Name { text: "Date format" }
      Choice { key: "date"; model: ["DD/MM/YYYY", "DD.MM.YYYY", "DD-MM-YYYY", "DD MON YYYY", "MM/DD/YYYY", "YYYY-MM-DD"] }
      Name { text: "Temperature" }
      Choice { key: "units"; model: ["Celsius", "Fahrenheit"] }
      Name { text: "Phosphor colour" }
      Choice { key: "colour"; model: ["Green (P31)", "Amber (P3)", "Cyan", "White"] }
      Name { text: "Background tint" }
      Choice { key: "tint"; model: ["Off", "25%", "50%", "75%", "100%", "125%", "150%"] }
      Name { text: "Dots" }
      Choice { key: "dots"; model: ["Square", "Square with scanlines", "CRT (round Apple II dots)"] }
      Name { text: "Anti burn-in (OLED)" }
      Choice { key: "burn"; model: ["Off", "Move (drift slowly)", "Jump (to a random position)"] }
      Name { text: "Move (px/s), jump (s)" }
      RowLayout {
        Spin { key: "speed" }
        Spin { key: "jump" }
      }
      Name { text: "Screensaver after (min, 0 = never)" }
      Spin { key: "start" }
      Name { text: "Then screen off after (min, 0 = never)" }
      Spin { key: "off" }

      RowLayout {
        Layout.columnSpan: 2
        visible: window.stockSeconds > 0
        Name { Layout.fillWidth: true; text: "Omarchy's own screensaver is also on." }
        Button { text: "Turn it off"; onClicked: stockOff.running = true }
      }
      RowLayout {
        Layout.columnSpan: 2
        spacing: 14
        Flag { key: "secs"; text: "Show seconds" }
        Flag { key: "glow"; text: "Phosphor glow" }
        Flag { key: "blank"; text: "Black out other monitors" }
      }
      RowLayout {
        Layout.columnSpan: 2
        Layout.topMargin: 8
        Button { text: "Test"; onClicked: window.resolve(() => window.service.start(window.copy(window.read()), false)) }
        Item { Layout.fillWidth: true }
        Button { text: "Cancel"; onClicked: window.done() }
        Button { text: "Save"; highlighted: true; onClicked: window.resolve(() => { window.service.save(window.read()); window.done() }) }
      }
    }
  }
}
