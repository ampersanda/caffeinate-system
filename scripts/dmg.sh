#!/bin/sh
# dmg.sh <Name.app> <out.dmg> <background.png, its @2x beside it>
# One icon in a white window, "Double-click the icon below."; the look is in
# dmg.py beside this file. Needs uv, which fetches dmgbuild.
set -e
name=$(basename "$1" .app)
rm -f "$2"
uvx --from 'dmgbuild[badge_icons]==2.0.0' dmgbuild -s "$(dirname "$0")/dmg.py" \
  -D app="$1" -D background="$3" "$name Installer" "$2"
