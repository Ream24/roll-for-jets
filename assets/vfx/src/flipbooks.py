"""Blender procedural particle masks. All phases except the burst are periodic."""

from math import tau

import bpy
import numpy as np
from numpy import cos, exp, sin


def glow(d):
    return exp(-d * d) + 0.21 * exp(-0.11 * d * d)


def star(x, y, size):
    u, v = abs(x) / size, abs(y) / size
    return glow(1.35 * (u + v + 6 * u * v))


def burst(x, y, r, a, t):
    # Fast shockwave, a second finer wave and alternating long/short streaks.
    p = 1 - (1 - t) ** 3
    radius = 0.09 + 0.69 * p
    flash = exp(-(((t - 0.135) / 0.125) ** 2))
    result = flash * (1.6 * star(x, y, 0.65) + exp(-12 * r * r) + 0.65 * exp(-95 * y * y - 5 * x * x))
    result += glow((r - radius) / (0.032 - 0.025 * t)) * (1 - t) ** 1.5
    result += glow((r - 0.82 * radius) / 0.008) * 0.46 * (1 - t)
    k = np.rint(a * 24 / tau)
    angle = a - k * tau / 24
    length = np.choose((k % 4).astype(int), [1, 0.63, 0.81, 0.51])
    d = (r - radius * length * 0.81) / (0.03 + 0.18 * length * sin(t * np.pi))
    result += glow(abs(d) + abs(angle) * r * 59) * 1.6
    for i in range(12):
        b = (i + 0.5) * tau / 12
        pos = (0.22 + 0.6 * p) * (0.88 + 0.1 * sin(i * 31))
        result += star(x - pos * cos(b), y - pos * sin(b), 0.032 + 0.055 * sin(t * np.pi + i) ** 2)
    return result * min(1.0, (1 - t) * 2.1, 0.25 + 9 * t)


def aura(x, y, r, a, phase, level):
    # Wrap angular coordinates once per arc. The brightest point travels
    # precisely one sector per cycle without jumping at frame 15 -> 0.
    n = (2, 2, 3, 4, 2, 3)[level - 1]
    theta = n * a - phase
    t = (theta / tau) % 1
    radius = 0.595 + 0.018 * cos(phase)
    band = radius + (t - 0.5) * 0.03 * level
    taper = np.maximum(0, sin(np.pi * t)) ** 0.48
    intensity = 0.3 + 0.65 * t
    shape = glow((r - band) / (0.006 + (0.012 + 0.004 * level) * taper))
    result = shape * taper * intensity + 0.11 * glow((r - radius) / 0.083)
    if level == 1:
        result += 0.7 * glow((r - 0.70) / 0.014) * np.maximum(0, cos(theta * 4)) ** 12
    elif level == 2:
        result += 0.9 * glow((r - 0.72 - 0.10 * (t - 0.5)) / 0.019) * np.maximum(0, sin(theta - 1.6)) ** 0.68
    elif level == 3:
        result += glow((r - 0.76) / 0.011) * np.maximum(0, -cos(theta))
        result += glow(abs(r - radius) * 8.5 + abs(sin(theta * 0.5)) * 10)
    elif level == 4:
        result += glow((r - 0.66 - 0.29 * (t - 0.5)) / (0.01 + 0.028 * taper)) * taper
        result += glow((r - 0.52 - 0.11 * sin(theta + 1)) / 0.012) * 0.66
    elif level == 5:
        # Pairs of swept golden wings with tapered feathers.
        for side in (-1, 1):
            u = x * side
            for j in range(5):
                v = (u - (0.46 - 0.025 * j)) / (0.43 - 0.017 * j)
                edge = y - 0.115 + 0.12 * j - (0.32 - 0.052 * j) * v * v
                width = 0.006 + 0.039 * np.maximum(0, 1 - abs(v - 0.36) * 1.56)
                result += (
                    glow(edge / width)
                    * np.clip(v * 9, 0, 1)
                    * np.clip((1 - v) * 12, 0, 1)
                    * (0.96 + 0.26 * cos(phase - j))
                )
        result += glow((r - 0.72) / 0.013) * np.maximum(0, -cos(2 * a)) ** 2
    else:
        result += glow((r - 0.62 - 0.117 * cos(theta)) / 0.026)
        result += glow((r - 0.625 - 0.13 * sin(3 * a + phase)) / 0.015)
        result += 0.74 * glow((r - 0.48 - 0.025 * cos(6 * a - phase)) / 0.012)
        result += 0.11 * glow((r - 0.59) / 0.13)
    for i in range(n):
        b = (phase + tau * i) / n
        result += star(x - radius * cos(b), y - radius * sin(b), 0.055 + level * 0.015)
    if level >= 3:
        for i in range(level * 2):
            b = tau * i / (level * 2) + 0.08 * sin(phase + i)
            d = 0.76 + 0.046 * sin(phase + 2 * i)
            result += star(
                x - d * cos(b), y - d * sin(b), 0.018 + 0.05 * (0.5 + 0.5 * cos(phase + 5 * i)) ** 2
            )
    return result


def trail(x, y, phase):
    u = (0.81 - y) / 1.62
    shock = cos(7 * np.pi * u - phase)
    center = 0.042 * sin(16 * u - phase) * u
    radius = 0.135 * np.maximum(0, 1.05 - u) * (1 + 0.27 * shock)
    result = 0.86 * glow((x - center) / (0.015 + radius)) * np.clip(1.26 - u, 0, 1)
    result += glow((x - center) / 0.045) * np.maximum(0, shock) ** 3
    for side in (-1, 1):
        flow = 0.21 * (1 - u) + 0.046 * sin(12 * u - phase)
        result += 0.75 * glow((x - side * flow) / 0.02) * np.clip(1 - 1.25 * u, 0, 1)
        result += 0.45 * glow((x - side * 0.32 * (1 - u)) / 0.009) * np.maximum(0, sin(u * 15 - phase + side))
    return result * np.clip((1 - u) * 6, 0, 1) * np.clip(u * 25 + 0.3, 0, 1)


def frame(level, index, size):
    # Sample twice on each axis for the thin filaments.
    axis = np.linspace(-1, 1, 2 * size, endpoint=False, dtype=np.float32) + 0.5 / size
    x, y = np.meshgrid(axis, -axis)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    if level == 0:
        energy = burst(x, y, r, a, index / 15)
    elif level == 7:
        energy = trail(x, y, tau * index / 16)
    else:
        energy = aura(x, y, r, a, tau * index / 16, level)
    pad = np.clip((0.93 - np.maximum(abs(x), abs(y))) * 15, 0, 1)
    return (np.tanh(energy) * pad).reshape(size, 2, size, 2).mean(axis=(1, 3))


def save(path, rgba):
    h, w, _ = rgba.shape
    image = bpy.data.images.new(path.stem, w, h, alpha=True)
    image.alpha_mode = "STRAIGHT"
    image.colorspace_settings.name = "Non-Color"
    image.pixels.foreach_set(np.ascontiguousarray(rgba[::-1], dtype=np.float32).ravel())
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()
    bpy.data.images.remove(image)


def atlas(path, level, tint):
    size = 256 if level in (0, 5, 6, 7) else 128
    sheet = np.ones((4 * size, 4 * size, 4), dtype=np.float32)
    for i in range(16):
        row, col = divmod(i, 4)
        sheet[row * size : (row + 1) * size, col * size : (col + 1) * size, 3] = frame(level, i, size)
    save(path, sheet)
    mask = frame(level, 4, 256)[:, :, None]
    tile = np.ones((256, 256, 4), dtype=np.float32)
    tile[:, :, :3] = (1 - mask) * np.array([0.025, 0.063, 0.125]) + mask * np.array(
        list(bytes.fromhex(tint))
    ) / 255
    return tile
