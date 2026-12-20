"""The app icon, a wide awake mug in front of the moon:
assets/icon/caffeinate-system.svg, then every AppIcon size and the site's
pictures from it with rsvg-convert. Run from the project root."""
import json
import subprocess

TILE, SHADOW, MOON, MUG = "#1E2F7A", "#101A47", "#FFC83D", "#FFFFFF"
NAME = "caffeinate-system"


def mug(x, y, fill):
    return (f'<g transform="translate({x} {y})">'
            f'<path d="M0 0H40V20A14 14 0 0 1 26 34H14A14 14 0 0 1 0 20Z" fill="{fill}"/>'
            f'<path d="M38 6H43A7.5 7.5 0 0 1 43 21H37" fill="none" stroke="{fill}" stroke-width="5.5"/></g>')


def moon(x, y, r):
    a, b = r * 0.35, r * 0.94
    return (f'<path d="M{x + a:.2f} {y - b:.2f}A{r} {r} 0 1 0 {x + b:.2f} {y + a:.2f}'
            f'A{r * 0.78:.2f} {r * 0.78:.2f} 0 0 1 {x + a:.2f} {y - b:.2f}Z" fill="{MOON}"/>')


def svg():
    # drawn on 100 units, placed on Apple's macOS grid: 824 px tile at 100
    # px in a 1024 canvas. Hard shadow, no blur: lit by a low sun, top left.
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <g transform="translate(100 100) scale(8.24)">
    <rect width="100" height="100" rx="22.5" fill="{TILE}"/>
    {moon(51, 37, 25)}
    {mug(27, 50, SHADOW)}
    {mug(23, 46, MUG)}
    <g fill="none" stroke="{TILE}" stroke-linecap="round">
      <path d="M34 59v4M52 59v4" stroke-width="3.6"/>
      <path d="M39 67q4 4 8 0" stroke-width="2.8"/>
    </g>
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
