"""A labeled proof of the actual sheet frames. Only this image uses color."""

import re
import tempfile
from pathlib import Path

import bpy
import numpy as np
from flipbooks import save


def captions(specs, w, h, step):
    # Rasterize all model labels in one Blender pass using the bundled font.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    bpy.ops.object.camera_add(location=(0, 0, 20))
    scene.camera = bpy.context.object
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = w
    scene.camera.data.clip_end = 4000
    for i, spec in enumerate(specs):
        row, col = divmod(i, 7)
        bpy.ops.object.text_add(location=((col - 3) * step, h / 2 - (row + 1) * step + 24, 0))
        data = bpy.context.object.data
        data.body = re.sub(r"(?<!^)([A-Z])", r" \1", spec.name.removeprefix("Aura")).upper()
        data.align_x = data.align_y = "CENTER"
        data.size = 17
        data.space_character = 1.12
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "labels.png"
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(str(path))
        pixels = np.empty(w * h * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        return pixels.reshape(h, w, 4)[::-1, :, 3, None]


def gallery(path, specs, samples):
    step = 224
    w, h = 7 * step, 2 * step
    result = np.ones((h, w, 4), dtype=np.float32)
    rgb = result[:, :, :3]
    rgb[:] = (0.029, 0.05, 0.093)
    y, x = np.mgrid[0:step, 0:step]
    dist = ((x - step / 2) ** 2 + (y - 96) ** 2) / (step**2)
    for i, (spec, alpha) in enumerate(zip(specs, samples, strict=True)):
        row, col = divmod(i, 7)
        tile = rgb[row * step : (row + 1) * step, col * step : (col + 1) * step]
        tint = np.array(list(bytes.fromhex(spec.color))) / 255
        tile[4:-4, 4:-4] = (0.047, 0.079, 0.139)
        tile += np.exp(-dist * 20)[:, :, None] * tint * 0.082
        idx = np.clip((np.arange(192) + 0.5) * len(alpha) / 192 - 0.5, 0, len(alpha) - 1.001)
        lo = idx.astype(int)
        f = idx - lo
        strip = alpha[:, lo] * (1 - f) + alpha[:, lo + 1] * f
        mask = (strip[lo] * (1 - f[:, None]) + strip[lo + 1] * f[:, None])[:, :, None]
        tile[:192, 16:-16] += mask * tint + 0.48 * mask**4 * (1 - tint)
        tile[-9:-6, step // 2 - 13 : step // 2 + 13] = tint * 0.78
    a = captions(specs, w, h, step)
    rgb[:] = rgb * (1 - a) + a * np.array([0.88, 0.925, 1])
    save(path, np.clip(result, 0, 1))
