# caffeinate-system

<img src="web/site/icon.png" alt="" width="128">

A menu bar switch for macOS that runs `caffeinate -dis` while it is on, so
your Mac stays awake. Free and open source.

Site: [caffeinate-system.ampersanda.dev](https://caffeinate-system.ampersanda.dev)

## Install

[Download caffeinate-system.dmg](https://github.com/ampersanda/caffeinate-system/releases/latest/download/caffeinate-system.dmg),
open it and drag the app to Applications. It is notarized by Apple and needs
macOS 14 or newer. Look for the moon in the menu bar.

## Use

The icon is a moon when off and a cup when on. Its menu has:

- **Caffeinate**: on or off.
- **Check for Updates…**: asks GitHub for the latest release. The app goes
  online for nothing else.
- **About**
- **Quit**: also turns it off.

`-d` keeps the display on, `-i` stops idle sleep and `-s` stops system sleep
while on AC power. Closing the lid of a laptop on battery still sleeps it.

## Build

Needs Xcode 27. No Apple developer account needed.

```bash
scripts/build.sh local      # build/local/caffeinate-system.app
xcodegen generate           # after editing project.yml
python3 tools/icon.py       # after changing the icon (needs librsvg)
```

[MIT](LICENSE)
