import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from routes import NAMES, TITLES

out = Path(sys.argv[sys.argv.index("--") + 1])
native = (out / "Canyon.png").exists()
for ext in (
    [""]
    if native
    else ["", "_High"] + (["_Chase"] if (out / "Canyon_Chase.jpg").exists() else [])
):
    sheet = Image.new("RGB", (1460, 1450), "#0c182b")
    d = ImageDraw.Draw(sheet)

    def label(x, y, text, pt=27, c="white", d=d):
        d.text(
            (x, y),
            text,
            font=ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", pt),
            fill=c,
        )

    label(22, 9, "ROLL FOR JETS     /     WORLD TOUR", 30)
    label(1197, 19, "BLENDER     •     06 BIOMES", 17, "#79d7ff")
    for i, name in enumerate(NAMES):
        x = 20 + (i % 2) * 718
        y = 66 + i // 2 * 461
        cell = Image.open(out / (name + ext + (".png" if native else ".jpg"))).resize(
            (702, 395), Image.Resampling.LANCZOS
        )
        sheet.paste(cell, (x, y))
        label(x + 3, y + 402, TITLES[i])
        label(
            x + 489,
            y + 411,
            ("NEW   /   " if i > 2 else "") + name.upper(),
            16,
            "#82e8dc" if i > 2 else "#ffcf7c",
        )
    sheet.save(out / ("Worlds" + ext + ".jpg"), quality=95, subsampling=0)
