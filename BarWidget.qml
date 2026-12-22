import QtQuick
import qs.Commons
import qs.Ui

// Bar icon: left click starts the screensaver, right click opens its settings.
BarWidget {
  id: root
  moduleName: "io.github.marian8090.apple2-clock"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "]["
    tooltipText: "Apple ][ Clock Screen Saver: click to start, right-click for settings"
    onPressed: function(mouseButton) {
      root.bar.run("omarchy-shell apple2clock " + (mouseButton === Qt.RightButton ? "settings" : "start"))
    }
  }
}
