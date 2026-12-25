import QtQuick
import QtQuick.Effects
import "Config.js" as Config

// The clock on one screen: up to three centred lines, placed according to the anti burn-in setting.
Item {
  id: face

  property var cfg
  property var weather
  property date now: new Date()
  property real dpr: 1
  property bool paused: false

  readonly property int screenW: Math.round(width * dpr)
  readonly property int screenH: Math.round(height * dpr)
  readonly property var text: Config.lines(cfg, now, weather)
  readonly property var box: Config.layout(cfg, text, screenW, screenH, dpr)
  readonly property color ink: Config.COLOURS[cfg.colour]

  property real startedAt: Date.now()
  property real jumpX: 0.5
  property real jumpY: 0.5
  property point spot: Qt.point(0, 0)

  function place() {
    var dx = screenW - box.width, dy = screenH - box.height, margin = Math.floor(screenH / 40), ox = 0, oy = 0
    if (dx > 2 * margin) { dx -= 2 * margin; ox = margin }
    if (dy > 2 * margin) { dy -= 2 * margin; oy = margin }
    var x = ox + Math.floor(dx / 2), y = oy + Math.floor(dy / 2)
    if (cfg.burn === 1) {
      var t = (Date.now() - startedAt) / 1000
      x = ox + Config.bounce(dx / 2 + cfg.speed * 0.765 * t, dx)
      y = oy + Config.bounce(dy / 2 + cfg.speed * 0.644 * t, dy)
    } else if (cfg.burn === 2) {
      x = ox + (dx > 0 ? Math.floor(jumpX * dx) : Math.floor(dx / 2))
      y = oy + (dy > 0 ? Math.floor(jumpY * dy) : Math.floor(dy / 2))
    }
    spot = Qt.point(x / dpr, y / dpr)
  }

  onBoxChanged: place()
  Component.onCompleted: place()

  Timer {
    interval: Math.max(40, Math.round(1000 / (0.765 * face.cfg.speed)))   // about one pixel per step
    repeat: true
    running: face.cfg.burn === 1 && !face.paused
    onTriggered: face.place()
  }
  Timer {
    interval: face.cfg.jump * 1000
    repeat: true
    running: face.cfg.burn === 2 && !face.paused
    onTriggered: {
      for (var i = 0; i < 8; i++) {   // somewhere noticeably different from the last spot
        var a = Math.random(), b = Math.random()
        if (Math.hypot(a - face.jumpX, b - face.jumpY) >= 0.25 || i === 7) { face.jumpX = a; face.jumpY = b; break }
      }
      face.place()
    }
  }

  Item {
    id: block
    x: face.spot.x
    y: face.spot.y
    width: face.box.width / face.dpr
    height: face.box.height / face.dpr

    layer.enabled: face.cfg.glow === 1 && face.box.k >= 3
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: face.ink
      shadowHorizontalOffset: 0
      shadowVerticalOffset: 0
      shadowBlur: 1.0
      blurMax: Math.max(8, Math.round(face.box.k * 2 / face.dpr))
    }

    Repeater {
      model: face.text.length

      Item {
        id: line
        required property int index
        readonly property string chars: face.text[index] || ""
        // whole dots, so that scanlines line up across lines
        x: Math.floor((face.box.width - chars.length * 7 * face.box.k) / 2 / face.box.k) * face.box.k / face.dpr
        y: index * face.box.pitch / face.dpr

        Repeater {
          model: line.chars.length

          Glyph {
            required property int index
            x: index * 7 * face.box.k / face.dpr
            code: line.chars.charCodeAt(index)
            k: face.box.k
            dpr: face.dpr
            style: face.cfg.dots
            ink: face.ink
          }
        }
      }
    }
  }
}
