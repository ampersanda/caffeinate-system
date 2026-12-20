"""The disk image's window, read by dmgbuild (dmg.sh). The words are in the
background picture: dmg_background.swift, same 480 x 540."""
import os
import plistlib

app = defines["app"].rstrip("/")  # noqa: F821
name = os.path.basename(app)
# not called icon: dmgbuild reads every name here, and icon is its setting
with open(app + "/Contents/Info.plist", "rb") as f:
    icns = plistlib.load(f).get("CFBundleIconFile") or "AppIcon"

files = [app]
hide_extension = [name]
background = defines["background"]  # noqa: F821
# the app's icon on the system's drive icon, in the title bar
badge_icon = f"{app}/Contents/Resources/{icns.removesuffix('.icns')}.icns"

window_rect = ((400, 200), (480, 540))
default_view = "icon-view"
icon_locations = {name: (240, 310)}
icon_size = 160
text_size = 14
