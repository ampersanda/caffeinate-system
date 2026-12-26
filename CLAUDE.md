# caffeinate-system

Menu bar app that toggles `caffeinate -dis`. UIKit (Mac Catalyst), no SwiftUI,
no Flutter. No em dashes in copy, comments, docs or commits. User-facing copy
says what the app does: no slogans, and never the word "it". Keep
descriptions to one short line, with no period where the line stands alone.

## How it fits together

- `App/`: the UIKit app. The About window, and loading the bundle below.
- `MenuBar/`: an AppKit bundle in the app's PlugIns. UIKit has no status item
  and Catalyst has no `Process`, so the menu, the `caffeinate` process and the
  update check live here.
- `Shared/MenuBarPlugin.swift`: the protocol between them, compiled into both.
- `project.yml` (XcodeGen) is the source of truth. `caffeinate-system.xcodeproj`
  is generated from it and committed.

## Gotchas

- `caffeinate` runs with `-w <our pid>`, so a crash or force quit never leaves
  the Mac awake.
- Catalyst always opens a window at launch, and
  `requestSceneSessionDestruction` on it does nothing. `closeLaunchWindow`
  hides it before it is drawn, then closes it.
- The hardened runtime's library validation refuses an ad hoc signed
  `MenuBar.bundle`, and the app then stops at launch. It is off in
  `project.yml` and on for `scripts/build.sh direct`.

- Opened from the disk image (any read-only volume), the app installs itself:
  `MenuBar/Installer.swift` copies the app to Applications over the old copy,
  opens that one and quits. The window's picture is drawn by
  `tools/dmg_background.swift`.

- `lastVersion` in the defaults marks the first launch, which turns on Start at
  Login, and a newer version than the last one shows the "updated" dialog.
- `MenuBar/Updater.swift` only installs a download signed with our Developer ID
  and newer than the running app. A change of bundle id or team needs a manual
  download for everyone on an older version.

## Release

The update check compares `CFBundleShortVersionString` with the latest GitHub
release's tag, `v1.2.3`. The site and README link to
`releases/latest/download/caffeinate-system.dmg` and `.pkg`, so keep those file
names. The updater only reads the disk image. The installer package is signed
with "Developer ID Installer", a certificate in the login keychain.

```bash
# bump MARKETING_VERSION in project.yml, then
xcodegen generate
scripts/build.sh direct     # Developer ID, notarized through asc
gh release create v1.2.3 build/direct/caffeinate-system.dmg build/direct/caffeinate-system.pkg
(cd web && fly deploy --ha=false)   # build.sh wrote the new download size into the page
```

## Tips

The app links to the site's `#tip` section, which links to Polar ("Tip for
caffeinate-system", custom amount) and GitHub Sponsors. Polar's acceptable use
policy prohibits donations, and a violation can block the whole account. The
owner knows and wants both. If Polar objects, remove "Tip by card" from the
site, the README and `.github/FUNDING.yml`; the app needs no release.

## Website

`web/` is caffeinate.ampersanda.dev on Fly.io (app
`caffeinate-system-web`), a static nginx image serving `web/site/`. Deploy with
`cd web && fly deploy --ha=false`. DNS is DNS-only A and AAAA records in
Cloudflare pointing at Fly.

### CSS naming: BEM

`web/site/site.css` styles by class only: `block`, `block__element`,
`block--modifier`, lowercase with hyphens. Flat selectors, no ids, no element
selectors past the reset (`*`, `html`, `:focus-visible`), no element of an
element. Ids stay for anchors, aria and the script (`#tip`, `#download`,
`#formats`, `#size`, which `scripts/build.sh` rewrites).

Blocks: `page`, `note`, `code`, `icon`, `button` (`--main`), `hero`, `switch`,
`facts`, `dialog`, `footer`.

The switch has no script. The checked state is
`.switch:has(.switch__input:checked) .switch__element`.
