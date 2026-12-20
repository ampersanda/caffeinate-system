"""The disk image's window, read by dmgbuild (scripts/build.sh): drag the app to Applications."""

app = defines["app"]  # noqa: F821
files = [app]
symlinks = {"Applications": "/Applications"}
badge_icon = app + "/Contents/Resources/AppIcon.icns"

window_rect = ((400, 200), (520, 320))
default_view = "icon-view"
icon_locations = {"caffeinate-system.app": (140, 140), "Applications": (380, 140)}
icon_size = 112
text_size = 13
