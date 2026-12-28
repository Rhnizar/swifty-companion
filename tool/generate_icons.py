"""Creates every app icon size from the pictures in assets/icon.

Run from the project folder: python3 tool/generate_icons.py (needs Pillow).
"""

import json
from pathlib import Path

from PIL import Image

BACKGROUND = "#10151C"
SOURCE = Path("assets/icon")
RES = Path("android/app/src/main/res")
IOS = Path("ios/Runner/Assets.xcassets/AppIcon.appiconset")

icon = Image.open(SOURCE / "icon.png").convert("RGB")


def save(image, path, size):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.resize((size, size), Image.Resampling.LANCZOS).save(path)


def with_margin(image):
    """Shrinks the bird so round and other icon shapes don't cut it off."""
    canvas = Image.new("RGBA", image.size)
    side = round(image.width * 0.68)
    offset = (image.width - side) // 2
    small = image.resize((side, side), Image.Resampling.LANCZOS)
    canvas.paste(small, (offset, offset))
    return canvas


foreground = with_margin(Image.open(SOURCE / "foreground.png").convert("RGBA"))
monochrome = with_margin(Image.open(SOURCE / "monochrome.png").convert("RGBA"))

# Android: a plain icon for old versions, layers for Android 8 and later.
densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for name, scale in densities.items():
    save(icon, RES / f"mipmap-{name}/ic_launcher.png", round(48 * scale))
    layers = RES / f"drawable-{name}"
    save(foreground, layers / "ic_launcher_foreground.png", round(108 * scale))
    save(monochrome, layers / "ic_launcher_monochrome.png", round(108 * scale))

adaptive = RES / "mipmap-anydpi-v26/ic_launcher.xml"
adaptive.parent.mkdir(exist_ok=True)
adaptive.write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
    <monochrome android:drawable="@drawable/ic_launcher_monochrome"/>
</adaptive-icon>
""")
(RES / "values/ic_launcher_background.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">{BACKGROUND}</color>
</resources>
""")

# iOS: the sizes Xcode lists.
for entry in json.loads((IOS / "Contents.json").read_text())["images"]:
    if "filename" in entry:
        points = float(entry["size"].split("x")[0])
        scale = int(entry.get("scale", "1x")[0])
        save(icon, IOS / entry["filename"], round(points * scale))

# Web.
maskable = Image.new("RGBA", icon.size, BACKGROUND)
maskable.alpha_composite(foreground)
for size in (192, 512):
    save(icon, Path(f"web/icons/Icon-{size}.png"), size)
    save(maskable, Path(f"web/icons/Icon-maskable-{size}.png"), size)
save(icon, Path("web/favicon.png"), 32)
