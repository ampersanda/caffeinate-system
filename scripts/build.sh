#!/bin/sh
# Release builds:
#   scripts/build.sh local    signed to run on this Mac, no account needed
#                             -> build/local/caffeinate-system.app
#   scripts/build.sh direct   Developer ID, notarized (asc: asc auth login)
#                             -> build/direct/caffeinate-system.dmg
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

# Needs uv, which fetches dmgbuild.
uvx --from 'dmgbuild[badge_icons]==2.0.0' dmgbuild -s scripts/dmg.py -D app="$app" $name "$out/$name.dmg"
# The site shows the download's size, in Finder's units (1 KB = 1000 bytes).
kb=$(( ($(stat -f %z "$out/$name.dmg") + 500) / 1000 ))
sed -i '' "s|<span id=\"size\">[^<]*</span>|<span id=\"size\">$kb KB</span>|" web/site/index.html
echo "$out/$name.dmg"
