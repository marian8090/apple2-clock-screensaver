import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Config.js" as Config

// Apple ][ Clock Screen Saver: idle detection, start/stop, screen-off timer, settings and IPC.
//   omarchy-shell apple2clock start | stop | settings | status
Item {
  id: root

  readonly property string home: Quickshell.env("HOME")
  property var cfg: Config.parse("")
  property var activeCfg: cfg          // what the running screensaver uses (the settings window's Test differs)
  property bool active: false
  property bool screenOff: false
  property bool startedByIdle: false

  function start(testCfg, byIdle) {
    if (active) return
    activeCfg = testCfg || cfg
    startedByIdle = !!byIdle
    active = true
  }

  function stop(reason) {
    if (!active) return
    console.log("apple2clock stop: " + reason)
    active = false
    if (screenOff) Quickshell.execDetached(["omarchy-system-wake"])
    screenOff = false
  }

  function save(next) {
    cfg = next
    configFile.setText(Config.serialize(next))
  }

  FileView {
    id: configFile
    path: root.home + "/.config/apple2-clock/config"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.cfg = Config.parse(text())
  }
  Process {   // so that the first save has a directory to write to
    command: ["mkdir", "-p", root.home + "/.config/apple2-clock"]
    running: true
  }

  Weather {
    id: forecast
    cfg: root.activeCfg
    active: root.active && !root.screenOff
  }

  // ----- idle: start unless "stay awake", an app inhibitor, the screensaver toggle or the lock screen says no
  // A monitor only picks up a new timeout when it is re-created, so switch it off briefly when the setting changes.
  readonly property int startMinutes: cfg.start
  onStartMinutesChanged: rearm.restart()
  Timer { id: rearm; interval: 150 }

  IdleMonitor {
    id: idle
    enabled: root.startMinutes > 0 && !rearm.running
    timeout: Math.max(1, root.startMinutes) * 60
    respectInhibitors: true
    onIsIdleChanged: {
      if (isIdle) root.tryStart()
      else if (root.active && root.startedByIdle && !grace.running) root.stop("activity")   // input the surfaces never saw
    }
  }
  function tryStart() {
    if (!active && !gate.running) gate.running = true
  }
  Process {
    id: gate
    command: ["bash", "-c", "omarchy-toggle-enabled screensaver-off && exit 1; "
      + "[[ $(omarchy-shell lock isLocked 2>/dev/null) == true ]] && exit 1; "
      + "omarchy-shell idle status 2>/dev/null | jq -e '.stayAwake or (.appInhibitors | length > 0)' >/dev/null && exit 1; exit 0"]
    onExited: code => {
      if (code !== 0 || !idle.isIdle) return
      grace.restart()
      root.start(null, true)
    }
  }
  Timer { id: grace; interval: 3000 }
  Timer {   // still idle but refused (e.g. a video was playing): ask again later
    interval: 60000
    repeat: true
    running: idle.isIdle && !root.active
    onTriggered: root.tryStart()
  }

  // ----- while running
  Loader {
    active: root.active
    sourceComponent: Saver {
      cfg: root.activeCfg
      weather: forecast.reading
      paused: root.screenOff
      onDismissed: reason => root.stop(reason)
    }
  }
  Timer {
    interval: Math.max(1, root.activeCfg.off) * 60000
    running: root.active && root.activeCfg.off > 0
    onTriggered: {
      root.screenOff = true
      Quickshell.execDetached(["bash", "-c", "omarchy-brightness-keyboard off; omarchy-brightness-display off"])
    }
  }
  Process {   // never stay behind the lock screen
    id: lockProbe
    command: ["omarchy-shell", "lock", "isLocked"]
    stdout: StdioCollector { onStreamFinished: if (text.trim() === "true") root.stop("locked") }
  }
  Timer {   // each check starts several processes, so not too often
    interval: 10000
    repeat: true
    running: root.active
    onTriggered: lockProbe.running = true
  }

  LazyLoader {
    id: settings
    Settings {
      service: root
      onDone: settings.active = false
    }
  }

  IpcHandler {
    target: "apple2clock"
    function start(): string { root.start(null, false); return "ok" }
    function stop(): string { root.stop("command"); return "ok" }
    function settings(): string { settings.active = true; return "ok" }
    function status(): string {
      return JSON.stringify({ active: root.active, screenOff: root.screenOff, idle: idle.isIdle, config: root.cfg, weather: forecast.reading })
    }
  }
}
