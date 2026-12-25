import QtQuick
import Quickshell
import Quickshell.Wayland

// The full-screen surfaces: the clock on one monitor, black on the others. Any input asks to be dismissed.
Item {
  id: saver

  property var cfg
  property var weather
  property bool paused: false          // the display is off: stop the clock and the movement
  property date now: new Date()
  signal dismissed(string reason)

  readonly property var mainScreen: {
    var list = Quickshell.screens
    for (var i = 0; i < list.length; i++) if (list[i].name === cfg.monitor) return list[i]
    return list.length ? list[0] : null
  }
  property real openedAt: Date.now()

  // Wakes when the next second (or minute, with seconds hidden) begins, and at least every 10 seconds,
  // so that a suspend or a changed system clock cannot leave the wrong time showing for long.
  readonly property int step: cfg.secs ? 1000 : 60000
  onPausedChanged: if (paused) tick.stop(); else tick.update()
  Timer {
    id: tick
    function update() {
      var t = new Date()
      if (Math.floor(t.getTime() / saver.step) !== Math.floor(saver.now.getTime() / saver.step)) saver.now = t
      interval = Math.min(10000, saver.step - t.getTime() % saver.step)
      restart()
    }
    onTriggered: update()
    Component.onCompleted: update()
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: window
      required property var modelData
      readonly property bool isMain: modelData === saver.mainScreen
      readonly property color ink: ["#33FF33", "#FFB000", "#33FFFF", "#FFFFFF"][saver.cfg.colour]
      readonly property real tint: isMain ? 0.086 * saver.cfg.tint * 0.25 : 0

      screen: modelData
      visible: isMain || saver.cfg.blank === 1
      color: Qt.rgba(ink.r * tint, ink.g * tint, ink.b * tint, 1)
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "org.omarchy.screensaver"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: isMain ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

      Loader {
        anchors.fill: parent
        active: window.isMain
        sourceComponent: ClockFace {
          cfg: saver.cfg
          weather: saver.weather
          now: saver.now
          paused: saver.paused
          dpr: window.devicePixelRatio
        }
      }

      Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => { event.accepted = true; saver.dismissed("key") }

        MouseArea {
          property point origin: Qt.point(-1, -1)
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.AllButtons
          cursorShape: Qt.BlankCursor
          onPressed: saver.dismissed("click")
          onWheel: saver.dismissed("scroll")
          onPositionChanged: mouse => {
            // the position reported as the surface appears is where the pointer already was
            if (origin.x < 0 || Date.now() - saver.openedAt < 500) origin = Qt.point(mouse.x, mouse.y)
            else if (Math.abs(mouse.x - origin.x) > 6 || Math.abs(mouse.y - origin.y) > 6) saver.dismissed("pointer moved")
          }
        }
      }
    }
  }
}
