# caffeinate-system

<img src="web/site/icon.png" alt="" width="128">

A small app that keeps your Mac awake from the menu bar with `caffeinate -dis`

Site: [caffeinate.ampersanda.dev](https://caffeinate.ampersanda.dev)

## Install

[Download caffeinate-system.dmg](https://github.com/ampersanda/caffeinate-system/releases/latest/download/caffeinate-system.dmg),
open the disk image and double-click the icon. The app copies itself to
Applications and opens. Or download the installer,
[caffeinate-system.pkg](https://github.com/ampersanda/caffeinate-system/releases/latest/download/caffeinate-system.pkg). Notarized by Apple, for
Apple silicon and Intel Macs on macOS 14 or newer. Look for the cup in the menu bar.

## Use

The icon is a moon when off and a cup when on. Its menu has:

- **Caffeinate**: on or off, and on when the app opens. While on, the line
  below shows for how long.
- **Start at Login**: on until you turn it off
- **Check for Updates…**: asks GitHub for the latest release, then downloads
  and installs the update if you choose Update. The app goes online for
  nothing else.
- **Leave a Tip**: opens the tip section of the site
- **Report a Bug…**: opens an email with your app version, macOS version and Mac
  model filled in
- **About**
- **Quit**: also turns the switch off.

`-d` keeps the display on, `-i` stops idle sleep and `-s` stops system sleep
while on AC power. Closing the lid of a laptop on battery still puts the Mac to sleep.

## Tip

The app is free. You can leave a tip of any amount [by card](https://buy.polar.sh/polar_cl_iwd22mjmB2Djo0KqF0dE02xATlZthsiaFfyL14bTBbC)
or [with GitHub Sponsors](https://github.com/sponsors/ampersanda?frequency=one-time).

## Build

Needs Xcode 27. No Apple developer account needed.

```bash
scripts/build.sh local      # build/local/caffeinate-system.app
xcodegen generate           # after editing project.yml
python3 tools/icon.py       # after changing the icon (needs librsvg)
```

[MIT](LICENSE)
