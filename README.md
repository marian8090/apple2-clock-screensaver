# Apple ][ Clock Screen Saver

An Apple II style clock screensaver for the Omarchy shell, with date, temperature and wind.

![Apple ][ Clock Screen Saver](preview.png)

- Green, amber, cyan or white phosphor; square, scanline or round CRT dots; optional glow
- Its own idle timer, plus an optional timer that switches the screen off (without locking)
- Anti burn-in movement for OLED screens
- Bar icon (click to start, right-click for settings) and a settings window

## Install

    omarchy plugin add https://github.com/marian8090/apple2-clock-screensaver --enable
    omarchy-shell apple2clock settings

In the settings window, click **Turn it off** next to the notice about Omarchy's own screensaver, so that only one of them starts. That sets `idle.screensaver` to `0` in `~/.config/omarchy/shell.json`.

Optional app launcher entry:

    ~/.config/omarchy/plugins/io.github.marian8090.apple2-clock/install-launcher.sh

Optionally, make **System > Screensaver** show the clock by adding this to `~/.config/omarchy/extensions/omarchy-menu.jsonc`:

    "system.screensaver": {"icon":"󱄄","label":"Screensaver","action":"omarchy-shell apple2clock start"},

## Use

    omarchy-shell apple2clock start | stop | settings | status

It does not start while "stay awake" is on, while an app (such as a video player) is holding the screen on, while the screen is locked, or while the Omarchy screensaver toggle is off.

## Remove

    ~/.config/omarchy/plugins/io.github.marian8090.apple2-clock/install-launcher.sh --remove   # if you added the launcher entry
    omarchy plugin remove io.github.marian8090.apple2-clock

Then delete the menu line if you added it, and set `idle.screensaver` in `~/.config/omarchy/shell.json` back to a number of seconds (Omarchy's default is 150). Your settings stay in `~/.config/apple2-clock/`; delete that folder if you no longer want them.

## Dependencies, files and network

- Omarchy 4.6 or later (`omarchy-shell`), `bash` and `jq`; all are part of Omarchy.
- Writes `~/.config/apple2-clock/config` when you click **Save**. Changes `~/.config/omarchy/shell.json` only when you click **Turn it off**.
- While the screensaver runs, weather comes from [Open-Meteo](https://open-meteo.com) (your chosen coordinates) and [aviationweather.gov](https://aviationweather.gov) (your chosen station). **Find** sends the place name you type to Open-Meteo. The default place is London.

## Licence

MIT (see `LICENSE`). The font is BSD licensed (see `THIRD-PARTY-LICENSES`).

Not affiliated with or endorsed by Apple Inc.
