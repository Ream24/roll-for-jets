"""Print a review sheet from the finished Cycles renders."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[1]
sheet = Image.new("RGB", (1464, 1570), "#0a1424")
draw = ImageDraw.Draw(sheet)


def write(x, y, txt, size, tint):
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", size)
    draw.text((x, y), txt, fill=tint, font=font)


write(22, 12, "HANGAR  01     /     ROLL FOR JETS", 31, "#eef5ff")
write(1150, 22, "BLENDER     •     22 MODELS", 19, "#83ecff")
for j, (n, label) in enumerate(
    [
        ("Apron", "Runway entrance"),
        ("BuildBay", "Build bay"),
        ("Throttle", "Twin-shaft lever"),
        ("Shop", "Parts shop"),
        ("Service", "Upgrade bench"),
        ("Parts", "Display pad"),
    ]
):
    x = 20 + (j % 2) * 720
    y = 68 + j // 2 * 499
    cell = Image.open(root / "previews" / (n + ".png")).resize(
        (704, 440), Image.Resampling.LANCZOS
    )
    sheet.paste(cell, (x, y))
    write(x + 3, y + 448, "0" + str(j + 1), 22, "#ffb35a")
    write(x + 48, y + 444, label, 27, "#f1f8ff")
sheet.save(root / "Overview.jpg", quality=95, subsampling=0)
