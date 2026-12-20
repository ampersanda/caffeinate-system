"""The app icon, a cup of coffee seen from above on a scalloped saucer, with
a power sign for latte art: assets/icon/caffeinate-system.svg, then every
AppIcon size and the site's pictures from it with rsvg-convert. Run from the
project root."""
import json
import math
import subprocess

TILE, SAUCER, SHADOW, CUP, COFFEE, CREAM = "#FFF0E0", "#F2843B", "#7A3414", "#FFFFFF", "#5B2E16", "#FFE3C2"
NAME = "caffeinate-system"


def cookie(cx, cy, r, n=9, amp=0.08, steps=216):
    """A circle with n soft scallops, the same as Browserlane's."""
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        rr = r * (1 - amp + amp * math.cos(n * t))
        pts.append(f"{cx + rr * math.sin(t):.2f} {cy - rr * math.cos(t):.2f}")
    return "M" + "L".join(pts) + "Z"


def cup(c, fill):
    return (f'<circle cx="{c}" cy="{c}" r="21" fill="{fill}"/>'
            f'<rect x="{c + 14}" y="{c - 7}" width="15" height="14" rx="6" fill="none" stroke="{fill}" stroke-width="4.5"/>')


def svg():
    # drawn on 100 units, placed on Apple's macOS grid: 824 px tile at 100
    # px in a 1024 canvas. Hard shadow, no blur: lit by a low sun, top left.
    c, d = 48, 5  # centre, shadow offset down-right
    a = math.radians(40)
    x, y = 8 * math.sin(a), 8 * math.cos(a)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <g transform="translate(100 100) scale(8.24)">
    <rect width="100" height="100" rx="22.5" fill="{TILE}"/>
    <path d="{cookie(c + d, c + d, 36)}" fill="{SHADOW}"/>
    <path d="{cookie(c, c, 36)}" fill="{SAUCER}"/>
    <g opacity="0.55">{cup(c + 2.5, SHADOW)}</g>
    {cup(c, CUP)}
    <circle cx="{c}" cy="{c}" r="16.5" fill="{COFFEE}"/>
    <path d="M{c + x:.2f} {c - y:.2f}A8 8 0 1 1 {c - x:.2f} {c - y:.2f}M{c} {c - 10}V{c - 2}" fill="none" stroke="{CREAM}" stroke-width="3.2" stroke-linecap="round"/>
  </g>
</svg>
"""


def png(px, out):
    subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), f"assets/icon/{NAME}.svg", "-o", out], check=True)


if __name__ == "__main__":
    with open(f"assets/icon/{NAME}.svg", "w") as f:
        f.write(svg())
    icons = "App/Assets.xcassets/AppIcon.appiconset"
    for px in (16, 32, 64, 128, 256, 512, 1024):
        png(px, f"{icons}/app_icon_{px}.png")
    images = [{"idiom": "mac", "size": f"{s}x{s}", "scale": f"{k}x", "filename": f"app_icon_{s * k}.png"}
              for s in (16, 32, 128, 256, 512) for k in (1, 2)]
    with open(f"{icons}/Contents.json", "w") as f:
        json.dump({"images": images, "info": {"author": "xcode", "version": 1}}, f, indent=2)
    # AppIcon can't be loaded as an image, so About has its own.
    png(256, "App/Assets.xcassets/Icon.imageset/icon.png")
    for px, name in ((64, "favicon"), (180, "apple-touch-icon"), (256, "icon")):
        png(px, f"web/site/{name}.png")
    print("icon ok")
