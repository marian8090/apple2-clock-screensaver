import QtQuick
import Quickshell
import Quickshell.Wayland

// The full-screen surfaces: the clock on one monitor, black on the others. Any input asks to be dismissed.
Item {
  id: saver

  property var cfg
  property var weather
  property date now: new Date()
  signal dismissed(string reason)

  readonly property var mainScreen: {
    var list = Quickshell.screens
    for (var i = 0; i < list.length; i++) if (list[i].name === cfg.monitor) return list[i]
    return list.length ? list[0] : null
  }
  property real openedAt: Date.now()

  Timer {
    interval: 100
    repeat: true
    running: true
    onTriggered: {
      var t = new Date()
      if (Math.floor(t.getTime() / 1000) !== Math.floor(saver.now.getTime() / 1000)) saver.now = t
    }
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
