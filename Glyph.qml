import QtQuick
import "Font5x7.js" as Font

// One character of the 5x7 font: each run of lit dots in a row is one bar. k = dot size in physical pixels.
Item {
  id: glyph

  property int code: 32
  property int k: 1
  property real dpr: 1
  property int style: 1          // 0 square, 1 square with scanlines, 2 round CRT dots
  property color ink: "#33FF33"

  readonly property int gap: style === 1 && k >= 2 ? Math.floor((k * 2 + 1) / 5) : 0
  readonly property bool round: style === 2 && k >= 4
  readonly property int barHeight: round ? Math.max(2, Math.floor((k * 2 + 1) / 3)) : k - gap

  width: 7 * k / dpr
  height: 8 * k / dpr

  readonly property var runs: {
    var out = [], c = code === 0xB0 ? 248 : code & 255
    for (var row = 0; row < 8; row++) {
      var i = 0
      while (i < 5) {
        if (!(Font.data[c * 5 + i] & (1 << row))) { i++; continue }
        var first = i
        while (i < 5 && (Font.data[c * 5 + i] & (1 << row))) i++
        out.push({ x: first, y: row, n: i - first })
      }
    }
    return out
  }

  Repeater {
    model: glyph.runs

    Rectangle {
      required property var modelData
      x: modelData.x * glyph.k / glyph.dpr
      y: (modelData.y * glyph.k + (glyph.round ? Math.floor((glyph.k - glyph.barHeight) / 2) : 0)) / glyph.dpr
      width: modelData.n * glyph.k / glyph.dpr
      height: glyph.barHeight / glyph.dpr
      radius: glyph.round ? height / 2 : 0
      antialiasing: glyph.round
      color: glyph.ink
    }
  }
  Repeater {   // the dimmed scanline under each dot row
    model: glyph.gap > 0 ? glyph.runs : []

    Rectangle {
      required property var modelData
      x: modelData.x * glyph.k / glyph.dpr
      y: (modelData.y * glyph.k + glyph.barHeight) / glyph.dpr
      width: modelData.n * glyph.k / glyph.dpr
      height: glyph.gap / glyph.dpr
      antialiasing: false
      color: Qt.rgba(glyph.ink.r / 4, glyph.ink.g / 4, glyph.ink.b / 4, 1)
    }
  }
}
