"""The app icon, a smiling 8-bit mug in Game Boy greens:
assets/icon/caffeinate-system.svg, then every AppIcon size and the site's
pictures from it with rsvg-convert. Run from the project root."""
import json
import subprocess

NAME = "caffeinate-system"
TILE = "#9BBC0F"
COLORS = {"0": "#0F380F", "1": "#306230", "2": "#C4D94A"}
# one character is one pixel
MUG = """
...1...1......
....1...1.....
...1...1......
..............
00000000000...
01111111110000
02222222220..0
02202220220..0
02202220220..0
02222222220..0
02022222020000
02200000220...
.022222220....
..0000000.....
""".strip("\n").split("\n")


def svg():
    # Apple's macOS grid: an 824 px tile at 100 px in a 1024 canvas
    px = 42
    left, top = (1024 - len(MUG[0]) * px) // 2, (1024 - len(MUG) * px) // 2
    pixels = "\n".join(
        f'    <rect x="{left + x * px}" y="{top + y * px}" width="{px}" height="{px}" fill="{COLORS[c]}"/>'
        for y, row in enumerate(MUG) for x, c in enumerate(row) if c != ".")
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <rect x="100" y="100" width="824" height="824" rx="185" fill="{TILE}"/>
  <g shape-rendering="crispEdges">
{pixels}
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
