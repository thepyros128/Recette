"""Génère l'icône « Mes repas » (assiette + couverts) pour Android."""
import os
import sys
from PIL import Image, ImageDraw

OUT = sys.argv[1]
S = 1024
ORANGE = (230, 81, 0)
ORANGE_DARK = (191, 54, 12)
WHITE = (255, 255, 255)
CREAM = (255, 224, 178)


def foreground(size_px):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = S // 2, S // 2
    # Assiette
    d.ellipse((cx - 210, cy - 210, cx + 210, cy + 210), fill=WHITE)
    d.ellipse((cx - 150, cy - 150, cx + 150, cy + 150), fill=CREAM)
    # Fourchette (gauche)
    fx = cx - 270
    d.rounded_rectangle((fx - 14, cy - 40, fx + 14, cy + 230), radius=14, fill=WHITE)
    d.rounded_rectangle((fx - 44, cy - 230, fx + 44, cy - 20), radius=30, fill=WHITE)
    for dx in (-22, 0, 22):
        d.rectangle((fx + dx - 5, cy - 232, fx + dx + 5, cy - 110), fill=ORANGE)
    # Couteau (droite)
    kx = cx + 270
    d.rounded_rectangle((kx - 14, cy - 20, kx + 14, cy + 230), radius=14, fill=WHITE)
    d.pieslice((kx - 60, cy - 240, kx + 40, cy + 40), 270, 90, fill=WHITE)
    d.rectangle((kx - 14, cy - 240, kx + 10, cy - 10), fill=WHITE)
    return img.resize((size_px, size_px), Image.LANCZOS)


def legacy(size_px):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((40, 40, S - 40, S - 40), radius=220, fill=ORANGE)
    fg = foreground(S).resize((int(S * 1.2), int(S * 1.2)), Image.LANCZOS)
    off = (S - fg.width) // 2
    img.alpha_composite(fg, (off, off))
    return img.resize((size_px, size_px), Image.LANCZOS)


DENS = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for name, f in DENS.items():
    folder = os.path.join(OUT, f"mipmap-{name}")
    os.makedirs(folder, exist_ok=True)
    legacy(int(48 * f)).save(os.path.join(folder, "ic_launcher.png"))
    foreground(int(108 * f)).save(os.path.join(folder, "ic_launcher_foreground.png"))

any_dpi = os.path.join(OUT, "mipmap-anydpi-v26")
os.makedirs(any_dpi, exist_ok=True)
with open(os.path.join(any_dpi, "ic_launcher.xml"), "w") as fh:
    fh.write('<?xml version="1.0" encoding="utf-8"?>\n'
             '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
             '    <background android:drawable="@color/ic_launcher_background"/>\n'
             '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
             '    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>\n'
             '</adaptive-icon>\n')
values = os.path.join(OUT, "values")
os.makedirs(values, exist_ok=True)
with open(os.path.join(values, "ic_launcher_background.xml"), "w") as fh:
    fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
             '    <color name="ic_launcher_background">#E65100</color>\n'
             '</resources>\n')
legacy(512).save(os.path.join(OUT, "..", "apercu_icone.png"))
print("icônes générées")
