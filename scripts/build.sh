#!/bin/sh
# Release builds:
#   scripts/build.sh local    signed to run on this Mac, no account needed
#                             -> build/local/caffeinate-system.app
#   scripts/build.sh direct   Developer ID, notarized (asc: asc auth login)
#                             -> build/direct/caffeinate-system.dmg and .pkg
set -e
kind=${1:?usage: scripts/build.sh local|direct}
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
name=caffeinate-system
out=build/$kind
team=ZLF6GH7D4V

build() {
  xcodebuild -project $name.xcodeproj -scheme $name -configuration Release \
    -destination 'generic/platform=macOS,variant=Mac Catalyst' -derivedDataPath build/DerivedData -quiet "$@"
}

case $kind in local|direct) rm -rf "$out" && mkdir -p "$out" ;; *) echo "local or direct" >&2; exit 1 ;; esac

if [ "$kind" = local ]; then
  build build
  ditto build/DerivedData/Build/Products/Release-maccatalyst/$name.app "$out/$name.app"
  echo "$out/$name.app"
  exit 0
fi

cat > "$out/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>developer-id</string>
  <key>teamID</key><string>$team</string>
  <key>signingStyle</key><string>automatic</string>
  <key>destination</key><string>export</string>
</dict></plist>
PLIST

build -archivePath "$out/$name.xcarchive" -allowProvisioningUpdates \
  CODE_SIGN_STYLE=Automatic CODE_SIGN_IDENTITY="Apple Development" DEVELOPMENT_TEAM=$team \
  ENABLE_HARDENED_RUNTIME=YES archive
xcodebuild -exportArchive -archivePath "$out/$name.xcarchive" -exportOptionsPlist "$out/ExportOptions.plist" \
  -exportPath "$out/export" -allowProvisioningUpdates -quiet

# The app gets the notary's ticket stapled, then goes in the disk image, which
# needs no signature of its own (cloud signing can't make one).
app="$out/export/$name.app"
ditto -c -k --keepParent "$app" "$out/notarize.zip"
asc notarization submit --file "$out/notarize.zip" --wait --timeout 1h --output table
asc notarization staple --file "$app" --confirm --output table
spctl -a -vv "$app"

scripts/dmg.sh "$app" "$out/$name.dmg" assets/dmg/background.png
# The site shows the download's size, in Finder's units (1 KB = 1000 bytes).
kb=$(( ($(stat -f %z "$out/$name.dmg") + 500) / 1000 ))
sed -i '' "s|<span id=\"size\">[^<]*</span>|<span id=\"size\">$kb KB</span>|" web/site/index.html

# The installer, for those who want one: the same stapled app, put in
# Applications. Not relocatable, or the installer would write over whatever
# copy of the app Spotlight knows, a build folder included.
mkdir "$out/root"
ditto "$app" "$out/root/$name.app"
pkgbuild --analyze --root "$out/root" "$out/component.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$out/component.plist"
pkgbuild --root "$out/root" --component-plist "$out/component.plist" --install-location /Applications \
  --identifier dev.ampersanda.$name --version "$(defaults read "$PWD/$app/Contents/Info" CFBundleShortVersionString)" \
  "$out/component.pkg"
productbuild --package "$out/component.pkg" --sign "Developer ID Installer: Mochamad Lucky Pradana ($team)" "$out/$name.pkg"
asc notarization submit --file "$out/$name.pkg" --wait --timeout 1h --output table
# asc staples a package too, then fails on its own check of the changed file.
xcrun stapler staple "$out/$name.pkg"
spctl --assess --type install -vv "$out/$name.pkg"
echo "$out/$name.dmg"
echo "$out/$name.pkg"
