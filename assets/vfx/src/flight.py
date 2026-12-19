"""Continuous ribbons, nozzle plumes, combat and world sprites."""

from math import cos, sin, tau

import numpy as np
from flipbooks import PAL, RAIN, Ink, add, arc, xy
from PIL import Image


def nozzle(k, u):
    p = Ink()
    t = tau * u
    pal = PAL[k]
    if k == 0:
        pal = ("363045", "8796ae", "ffe1b4")
    if k == 8:
        pal = ("100621", "8301fe", "ff5ed7")
    if k == 12:
        pal = ("070817", "869dcb", "ffffff")
    # Fuel-rich outer tongues and the continuous hot central jet share a wide root.
    for j in range(13):
        f = j / 6 - 1
        length = 190 - 76 * abs(f) + 17 * sin(3 * t + j * 17)
        pts = [
            (
                -111 + length * i / 31,
                f * (26 + 13 * sin(i * 0.112)) + sin(0.32 * i - t * 2 + 3 * j) * i * 0.25,
            )
            for i in range(32)
        ]
        col = RAIN[j % 7] if k == 7 else pal[1]
        p.sweep(pts, 12 - 3 * abs(f), (pal[0], col, pal[2] if abs(f) < 0.28 else col))
    for s in (-1, 1):
        p.sweep([(-112 + 6 * i, s * (13 + 2 * cos(t + i * 0.3)) * (1 - i / 36)) for i in range(36)], 9, pal)
    p.sweep([(-116 + 7 * i, 2 * sin(i * 0.23 + t)) for i in range(32)], 12, (pal[1], pal[2], "ffffff"))
    if k == 0:
        for i in range(7):
            v = (i / 7 + u) % 1
            p.dot((-86 + 172 * v, 29 * sin(55 * i + t)), 15 * sin(v * 3.14159), "d8dfe6a6")
    if k in (3, 7, 9, 11):
        for j in range(4):
            x = -77 + j * 43 + 4 * cos(2 * t + j)
            p.poly([(x - 26, 0), (x, -15), (x + 25, 0), (x, 15)], "ffffff")
            p.star((x, 0), 18, pal[2])
    if k == 8:
        for j in range(6):
            v = (j / 6 - u) % 1
            p.bolt(
                [
                    (-88 + 190 * v + 6 * cos(a), sin(a) * (34 + 10 * v))
                    for a in [tau * i / 30 for i in range(31)]
                ],
                pal,
                3,
            )
    if k in (6, 9, 10, 11):
        for j in range(16):
            v = (j / 16 + u) % 1
            pos = (-96 + 194 * v, (-1) ** j * (37 + 14 * cos(j * 71 + t)))
            if k in (9, 10):
                p.star(pos, 10 * sin(v * 3.14159), ["fff384", "fc89ff"][k - 9], t)
            elif k == 6:
                p.dot(pos, 5 * sin(v * 3.14159), "ff1286")
            else:
                p.lance(pos, 0, 18 * sin(v * 3.14159), 4, pal)
    if k == 12:
        p.bolt([(99 * sin(i * tau / 80), 40 * sin(i * tau / 40 + t)) for i in range(81)], PAL[12], 7)
    return p.finish(0.82 if k == 0 else 1, 1.26, 1.9 if k == 0 else 0)


def ribbon(k, wing):
    # A periodic cross section. All layers are functions of integer harmonics of x.
    x = np.linspace(0, tau, 512)[None, :]
    y = np.linspace(-1, 1, 128)[:, None]
    rim, body, hot = [np.array(list(bytes.fromhex(c)), float) for c in PAL[k]]
    if k == 0:
        rim, body, hot = [np.array(v) for v in [(45, 45, 65), (120, 135, 152), (253, 231, 189)]]
    if k == 7:
        body = 128 + 127 * np.cos(x[:, :, None] + np.array([0, 2.1, 4.2]) + y[:, :, None] * 3)
    phase = x * (1 if k < 10 else 2) + 0.32 * np.sin(3 * x)
    d = np.abs(y - 0.054 * np.sin(phase))
    width = (0.21 if wing else 0.48) + 0.043 * np.cos(phase)
    alpha = np.exp(-((d / width) ** 2.4))
    layer = np.clip((1 - d / width) * 1.6, 0, 1)[:, :, None]
    rgb = rim * (1 - layer) + body * layer
    core = np.exp(-((d / (width * 0.32)) ** 2))[:, :, None]
    rgb = rgb * (1 - core) + hot * core
    for j in (-1, 1):
        offset = 0.52 + 0.14 * np.sin(phase + j)
        if k in (8, 12):
            offset = 0.55 * np.sin(2 * x)
        if k in (3, 4):
            offset = 0.31 + 0.23 * np.sin(2 * x) ** 2
        if k == 6:
            offset = 0.46 + 0.23 * np.sin(3 * x + j) * np.cos(x)
        if k == 9:
            offset = 0.45 + 0.21 * np.sin(x) ** 8
        if k == 10:
            offset = 0.32 + 0.27 * np.cos(2 * x + j)
        if k == 11:
            offset = 0.44 + 0.18 * np.sin(2 * x) + 0.07 * np.cos(5 * x)
        for size, strength in [(0.14, 0.37), (0.035, 0.95)]:
            line = np.exp(-(((y - j * offset) / size) ** 2)) * strength
            tint = np.array([255, 28, 158]) if k in (6, 10) and j > 0 else hot
            rgb = rgb * (1 - line[:, :, None]) + tint * line[:, :, None]
            alpha = np.maximum(alpha, line)
    alpha *= np.clip((0.995 - np.abs(y)) * 10, 0, 1)
    pixels = np.dstack((rgb, alpha * 255)).clip(0, 255).round().astype("uint8")
    pixels[:, -1] = pixels[:, 0]
    return Image.fromarray(pixels)


def world(name, u):
    p = Ink()
    t = tau * u
    fire = ("810a04", "ff5200", "fff269")
    if name == "SpeedLines":
        for j in range(46):
            a = j * 47.384
            v = (u + j * 0.62) % 1
            r = 60 + 81 * v
            p.lance(xy(r, a), a, 48, 1.7 + 1.6 * cos(j * 7.37), ("081d63", "1682ff", "e7ffff"))
        return p.finish(0.91, 1.3)
    if u >= 1:
        return p.finish(0)
    if name in ("HitSpark", "MuzzleFlash"):
        muzzle = name == "MuzzleFlash"
        for j in range(12 if muzzle else 19):
            a = j * 2.39
            r = (19 + 15 * sin(43 * j) + 60 * u) if not muzzle else 21
            p.lance(
                xy(r, a),
                a,
                (64 + 14 * sin(j * 77)) * (1 - u),
                8 if muzzle else 4,
                fire if j % 3 else ("2b109b", "06b6ff", "ebffff"),
            )
        p.star((0, 0), 107 * (1 - u), "ff9900", 0 if muzzle else 0.37)
        p.star((0, 0), 91 * (1 - u), "ffffff", 0 if muzzle else 0.37)
        p.dot((0, 0), 21 * (1 - u), "fffddb")
        return p.finish(1 - u**1.3, 1.8)
    if name == "Explosion":
        for j in range(22):
            a = j * 2.4
            r = (11 + 44 * u**0.55) * (1 + 0.18 * sin(63 * j))
            p.lance(xy(r, a), a, 49 * (1 - u) + 18, 6, fire)
            pos = xy(r, a)
            size = (15 + 14 * sin(j * 56) ** 2) * (0.51 + u)
            p.dot(pos, size, "300f22")
            p.dot(pos, size * 0.79, "952010" if u < 0.56 else "622838")
            p.dot(pos, size * 0.53, "ff5d0c" if u < 0.65 else "b1400f")
        p.bolt(arc(14 + 99 * u**0.55, 0, tau, 84), fire, 4 * (1 - u))
        for j in range(32):
            a = j * 2.4 + sin(j * 3.1)
            p.lance(xy((24 + 82 * u**0.53) * (0.91 + 0.14 * cos(j * 41)), a), a, 13, 3, fire)
        p.star((0, 0), 105 * (1 - u), "ff8600", 0.53, 13)
        p.dot((0, 0), 42 * (1 - u), "ffe43d")
        p.star((0, 0), 78 * (1 - u), "ffffff", 0.2)
        return p.finish(min(1, (1 - u) * 2), 1.6)
    if name in ("DoorSteam", "CrashSmoke"):
        dark = name == "CrashSmoke"
        for j in range(24):
            v = (j + 1) / 24
            x = (sin(j * 2.39 + u * 2) * 0.61 + cos(v * 5 + t) * 0.36) * v * (48 if dark else 68)
            y = 76 - v * (38 + 108 * u)
            size = (6 + 17 * v + 9 * sin(36 * j) ** 2) * (0.7 + 0.6 * u)
            p.dot((x, y), size, "110e21" if dark else "457297")
            p.dot((x - 2, y - size * 0.19), size * 0.87, "302943" if dark else "8ad7ed")
            p.dot((x - 6, y - size * 0.38), size * 0.58, "534b60" if dark else "f3ffff")
            if dark:
                p.lance((x + 19 * cos(j), y + 9), -1.6, 6, 1.8, fire)
        return p.finish(min(1, (1 - u) * 2) * (0.94 if dark else 0.73), 0.52, 4.4 if dark else 7)
    assert name == "CoinBurst"
    for j in range(12):
        a = j * 2.4
        r = (14 + 80 * u**0.64) * (0.7 + 0.29 * cos(j * 51))
        pos = add(xy(r, a), (0, -36 * u + 48 * u * u))
        w = 0.21 + 0.79 * abs(cos(t + j))
        for rad, c in [(14, "7f3100"), (12, "ffbc00"), (9, "da5900"), (7, "ffde25")]:
            p.dot(pos, w * rad, c, 1 / w)
        p.star(add(pos, (3, -8)), 7 + 4 * sin(2 * t + j), "ffffdd")
    return p.finish(min(1, 3 * (1 - u)), 1.28)
