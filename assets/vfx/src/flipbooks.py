"""Particle masks and Blender PNG output."""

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
    # All oscillators use whole turns so frame 16 is exactly the first frame.
    pulse = 0.5 + 0.5 * cos(phase)
    if level == 1:
        # A gentle breathing halo with sparse beads of condensation.
        d = r - (0.585 + 0.017 * pulse)
        return (
            (0.52 + 0.12 * pulse) * glow(d / 0.014)
            + 0.11 * glow(d / 0.074)
            + (0.64 * glow((r - 0.665) / 0.018) * np.maximum(0, cos(8 * a - phase)) ** 16)
        )
    if level == 2:
        # Three staggered, leaf-shaped slipstreams.
        u = (3 * a - phase) % tau / tau
        s = np.maximum(0, sin(np.pi * u)) ** 0.8
        edge = r - 0.52 - 0.27 * u
        alpha = (1.55 * glow(edge / (0.006 + 0.055 * s)) + 0.7 * glow((edge + 0.105 * s) / 0.014)) * s
        return alpha + 0.58 * glow((r - 0.52) / 0.009) + 0.25 * glow((r - 0.625) / 0.105)
    if level == 3:
        # Six ice crystals on a rotating instrument dial.
        phi = (a - phase / 6 + np.pi / 6) % (np.pi / 3) - np.pi / 6
        u, v = r * cos(phi), r * sin(phi)
        gem = abs(u - 0.655) / (0.158 + 0.028 * pulse) + abs(v) / 0.064
        alpha = 1.15 * glow((gem - 0.78) / 0.18) + 0.68 * glow(gem / 0.72)
        alpha += glow((r - 0.555) / 0.022) + 0.55 * glow((r - 0.505) / 0.008)
        alpha += glow((r - 0.724) / 0.013) * np.maximum(0, -cos(6 * phi)) ** 0.5
        alpha += 1.32 * star(u - 0.655, v, 0.084)
        return alpha + 0.75 * glow((r - 0.437) / 0.013) * np.maximum(0, cos(24 * a + phase)) ** 3
    if level == 4:
        # Counter-rotating forks of plasma. Triangle waves give a fractured edge.
        def jag(t):
            return 2 * abs((t / np.pi) % 2 - 1) - 1

        edge = (
            0.594
            + 0.077 * sin(4 * a + phase)
            + 0.09 * jag(9 * a - 2 * phase)
            + 0.04 * jag(23 * a + 3 * phase)
        )
        field = r - edge
        alpha = 1.6 * glow(field / 0.014) + 0.58 * glow(field / 0.068)
        alpha += 0.76 * glow((field - 0.115 * sin(6 * a - phase)) / 0.012)
        u = (4 * a - phase) % tau / tau
        alpha += glow((r - 0.72 - 0.19 * (u - 0.5)) / (0.011 + 0.028 * u)) * sin(np.pi * u) ** 0.5
        for i in range(4):
            b = (tau * i + phase) / 4
            alpha += 1.55 * star(x - 0.681 * cos(b), y - 0.681 * sin(b), 0.174)
        return alpha
    if level == 5:
        # The tips lift in sequence while the central wreath rotates independently.
        alpha = glow((r - 0.438 - 0.019 * pulse) / 0.021) + 0.56 * glow((r - 0.502) / 0.009)
        for i in range(6):
            u = (abs(x) - (0.36 - 0.024 * i)) / (0.515 - 0.044 * i)
            v = np.clip(u, 0, 1)
            arc = 0.16 - 0.096 * i + (0.38 - 0.052 * i + 0.065 * sin(phase - 0.39 * i)) * v**1.8
            width = 0.005 + 0.033 * np.maximum(0, sin(np.pi * v)) ** 0.6
            alpha += (
                (1.6 + 0.5 * sin(phase - i * 0.68))
                * glow((y - arc) / width)
                * np.clip(16 * np.minimum(u, 1 - u), 0, 1)
            )
        alpha += 1.65 * star(x, y - 0.585, 0.213) + star(x, y + 0.552, 0.164)
        alpha += 0.65 * glow((r - 0.657) / 0.011) * np.maximum(0, -cos(2 * a)) ** 4
        alpha += 0.95 * glow((r - 0.374) / 0.014) * np.maximum(0, cos(16 * a - 2 * phase)) ** 3
        return alpha
    # A slow pulse, two tilted orbital paths, a segmented inner dial and orbiting sparks.
    d = r - (0.562 + 0.046 * pulse)
    alpha = 0.31 * glow(d / 0.135) + 1.4 * glow(d / 0.022) + 0.58 * glow((d + 0.067) / 0.009)
    alpha += glow((r - 0.407 - 0.021 * cos(6 * a - phase)) / 0.012) * (0.75 + 0.25 * cos(12 * a + 2 * phase))
    for sign in (-1, 1):
        angle = sign * (0.63 + 0.23 * sin(phase))
        u = x * cos(angle) + y * sin(angle)
        v = y * cos(angle) - x * sin(angle)
        rho = np.hypot(u / 0.83, v / (0.375 + 0.045 * pulse))
        alpha += glow((rho - 1) / 0.034) * (0.9 + 0.42 * cos(phase + sign * 3 * a))
    for i in range(6):
        b = (tau * i + 2 * phase) / 6
        # A spark travels two slots per cycle. Its position, not its index,
        # determines how bright it is when it reaches the next slot.
        dist = 0.706 + 0.07 * cos(phase + 3 * b)
        alpha += 1.64 * star(x - dist * cos(b), y - dist * sin(b), 0.131 + 0.052 * cos(phase + 2 * b))
    theta = (a + 0.037 * sin(5 * a + phase)) * 24
    alpha += (
        1.45 * glow((r - 0.812 - 0.031 * sin(9 * a + phase)) / 0.05) * np.maximum(0, cos(theta - phase)) ** 13
    )
    return alpha * (0.89 + 0.31 * pulse)


def trail(x, y, phase):
    # The hot nozzle feeds diamond shock cells, then breaks up into smoke.
    u = (0.864 - y) / 1.71
    s = np.clip(u, 0, 1)
    shock = cos(28 * s - 2 * phase)
    center = 0.053 * sin(14 * s - phase) * s + 0.018 * sin(32 * s - 2 * phase) * s
    offset = abs(x - center)
    radius = 0.024 + 0.145 * (1 - s) ** 1.55 * (1 + 0.25 * shock)
    core = 2.57 * glow(offset / radius) * np.clip(1.46 - 1.91 * s, 0, 1)
    core += 1.38 * glow(offset / 0.038) * np.maximum(0, shock) ** 2 * (1 - s)
    core += 0.81 * glow((offset - radius * 1.35) / 0.015) * (1 - s) ** 2
    billow = 0.19 + 0.13 * s + 0.027 * cos(31 * s - 2 * phase)
    haze = glow(offset / billow) * (0.39 + 0.08 * sin(phase - 18 * s + 12 * x))
    haze += 0.21 * glow((x - center + 0.16 * sin(phase - 10 * s)) / (0.15 + 0.09 * s)) * s
    return (core + haze) * np.clip((1 - u) * 3.2, 0, 1) * np.clip(u * 34, 0, 1)


def frame(level, index, size, loop=True):
    # Sample twice on each axis for the thin filaments.
    axis = np.linspace(-1, 1, 2 * size, endpoint=False, dtype=np.float32) + 0.5 / size
    x, y = np.meshgrid(axis, -axis)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    if callable(level):
        energy = level(x, y, r, a, index / 16 if loop else (index + 1) / 16)
    elif level == 0:
        energy = burst(x, y, r, a, index / 15)
    elif level == 7:
        energy = trail(x, y, tau * index / 16)
    else:
        energy = aura(x, y, r, a, tau * index / 16, level)
    pad = np.clip((0.93 - np.maximum(abs(x), abs(y))) * 15, 0, 1)
    assert np.isfinite(energy).all(), (level, index)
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
