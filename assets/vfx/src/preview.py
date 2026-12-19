"""Blender aircraft passes and texture playback boards for GitHub."""

import json
import sys
import tempfile
from functools import cache
from pathlib import Path

import bpy
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "previews"
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "src"))
from flipbooks import TIERS

sys.path.insert(0, str(ROOT.parent / "models" / "src"))
from build import split_materials
from showcase import studio

SPECS = json.loads((ROOT / "vfx.json").read_text())
BG = ["#0a1225", "#69cfff", "#f5faff"]


def font(size):
    for name in ("segoeuib.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def label(img, x, y, title, size=14, color="#e6f4ff"):
    ImageDraw.Draw(img).text((x, y), title, font=font(size), fill=color, anchor="mm")


@cache
def art(key):
    return Image.open(ROOT / SPECS[key]["file"]).convert("RGBA")


def tile(key, i):
    a = art(key)
    x, y = (i % 4) * 256, (i // 4 % 4) * 256
    return a.crop((x, y, x + 256, y + 256))


def put(dst, img, x, y, w, h=None):
    h = h or w
    im = img.resize((w, h), Image.Resampling.LANCZOS)
    dst.paste(im, (round(x - w / 2), round(y - h / 2)), im)


def plane(tier):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT.parent / "models" / f"Plane_{tier}.blend"))
    scene = bpy.context.scene
    for obj in list(scene.objects):
        if obj.type == "MESH" and "_" not in obj.name:
            split_materials(obj)
    objs = [o for o in scene.objects if o.type == "MESH"]
    studio(scene, objs)
    camera = scene.camera
    camera.location = (0, 0, 50)
    camera.rotation_euler = (0, 0, 0)
    camera.data.ortho_scale = 36
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.resolution_x = scene.render.resolution_y = 480
    scene.cycles.samples = 6
    with tempfile.TemporaryDirectory() as tmp:
        scene.render.filepath = str(Path(tmp) / "jet.png")
        bpy.ops.render.render(write_still=True)
        return Image.open(scene.render.filepath).convert("RGBA")


def gif(name, frames, ms=60):
    frames = [f.quantize(256, dither=Image.Dither.NONE) for f in frames]
    frames[0].save(
        OUT / (name + ".gif"), save_all=True, append_images=frames[1:], loop=0, duration=ms, disposal=2
    )
    print("CHECK", name, len(frames), flush=True)


def auras(planes):
    for overlay in (True, False):
        frames = []
        for i in range(16):
            img = Image.new("RGB", (1200, 786), BG[0])
            for j, tier in enumerate(TIERS):
                x = (j % 5) * 240 + 120
                y = (j // 5) * 262 + 116
                key = "Aura" + tier
                if j == 12:
                    x = 840
                put(img, tile(key, i), x, y, 231)
                if overlay:
                    size = round(231 * 36 / (SPECS[key]["size"] * 1.14))
                    put(img, planes[tier], x, y, size)
                label(img, x, y + 120, f"{j + 1:02}   " + tier.upper().replace("DARKMATTER", "DARK MATTER"))
                if j == 12:
                    for side in (-1, 1):
                        sample = Image.new("RGB", (206, 206), BG[1 if side < 0 else 2])
                        put(sample, tile(key, i), 103, 103, 206)
                        img.paste(sample, (x + side * 232 - 103, y - 103))
            frames.append(img)
        if overlay:
            frames[4].save(ROOT / "preview.png")
        gif("Flight" if overlay else "Auras", frames)


def stream(key, w, h, i):
    roll = np.roll(np.array(art(key)), (i * 64) % 512, axis=1)
    strip = Image.fromarray(np.tile(roll, (1, 4, 1)))
    strip = strip.resize((w, h), Image.Resampling.LANCZOS)
    a = (
        np.asarray(strip.getchannel("A"))
        * np.interp(np.linspace(0, 1, w), [0, 0.55, 1], [1, 0.85, 0])[None, :]
    )
    strip.putalpha(Image.fromarray(a.astype("uint8")))
    return strip


def engines(planes):
    nozzles = [key for key, v in SPECS.items() if v["kind"] == "nozzle"]
    ribbons = [key for key, v in SPECS.items() if v["kind"] == "engineRibbon"]
    frames = []
    for i in range(16):
        img = Image.new("RGB", (1040, 940), BG[0])
        for j, (fire, rib) in enumerate(zip(nozzles, ribbons, strict=True)):
            tier = SPECS[fire]["tiers"][-1]
            x, y = (j % 2) * 520, (j // 2) * 188
            card = Image.new("RGB", (516, 184), "#0d1931")
            pen = ImageDraw.Draw(card)
            for k in range(17):
                xx = (i * 34 + 97 * k) % 544
                yy = (29 * k + 21) % 186
                pen.line([(xx - 28, yy), (xx, yy)], fill="#203050", width=1)
            label(card, 323, 25, " / ".join(SPECS[fire]["tiers"]).upper(), 13)
            put(card, stream(rib, 365, 45, i), 283, 96, 365, 45)
            put(card, tile(fire, i), 155, 96, 130, 114)
            put(card, planes[tier].transpose(Image.Transpose.ROTATE_270), 84, 96, 186)
            img.paste(card, (x, y))
        frames.append(img)
    gif("Engines", frames, 50)


def tips():
    frames = []
    for i in range(16):
        img = Image.new("RGB", (856, 660), BG[0])
        for j, tier in enumerate(TIERS[2:]):
            label(img, 94, j * 60 + 30, tier.upper(), 13)
            put(img, stream("Tip" + tier, 640, 52, i), 514, j * 60 + 30, 640, 52)
        frames.append(img)
    gif("Wingtips", frames)


def combat():
    frames = []
    for i in range(16):
        img = Image.new("RGB", (888, 510), BG[0])
        for j, key in enumerate(k for k, v in SPECS.items() if v["kind"] == "world"):
            x, y = (j % 4) * 222 + 111, (j // 4) * 252 + 108
            put(img, tile(key, i), x, y, 216)
            label(img, x, y + 118, key.upper())
        frames.append(img)
    gif("World", frames, 70)


def contrast():
    for kind in ("aura", "nozzle", "engineRibbon", "wingRibbon", "world"):
        keys = [key for key, v in SPECS.items() if v["kind"] == kind]
        sheet = Image.new("RGB", (835, 155 * len(keys)), BG[0])
        for j, key in enumerate(keys):
            label(sheet, 94, j * 155 + 77, key, 14)
            for i, bg in enumerate(BG):
                card = Image.new("RGB", (211, 151), bg)
                if kind.endswith("Ribbon"):
                    put(card, stream(key, 211, 74, 0), 105, 75, 211, 74)
                else:
                    put(
                        card,
                        tile(key, 6 if key in ("CrashSmoke", "DoorSteam", "CoinBurst") else 2),
                        105,
                        75,
                        151,
                    )
                sheet.paste(card, (190 + 215 * i, j * 155))
        sheet.save(OUT / (kind + ".png"))


if __name__ == "__main__":
    assert bpy.app.background
    planes = {t: plane(t) for t in TIERS}
    auras(planes)
    engines(planes)
    tips()
    combat()
    contrast()
