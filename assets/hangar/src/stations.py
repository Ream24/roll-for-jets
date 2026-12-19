"""Freestanding stations. Front faces -Y, with the mounting datum at floor level."""

from math import cos, pi, sin, tau

import bmesh
from geometry import FRONT, SIDES
from mathutils import Euler, Vector


def lever(m, gold=False):
    paint, trim, dark, bright = (
        ("Brass", "Gold", "Black", "PaleGold") if gold else ("Paint", "Trim", "PaintDark", "Steel")
    )
    m.prefix = "Base"
    m.box("Rubber", (0, 0, 0.13), (4, 3, 0.26), 0.12)
    m.box("SteelDark", (0, 0, 0.42), (3.96, 2.96, 0.5), 0.23)
    m.box(trim, (0, 0, 0.69), (3.82, 2.82, 0.14), 0.06)
    m.box(dark, (0, 0, 0.86), (3.58, 2.58, 0.22), 0.09)
    for x in (-1.51, 1.51):
        for y in (-0.99, 0.99):
            m.disc(bright, x, y, 1, 0.15, 0.13, 6)
    m.prefix = "Housing"
    m.box(paint, (0, 0, 2.47), (2.47, 2.17, 3.17), 0.25)
    m.box(dark, (0, -1.06, 2.56), (1.96, 0.15, 2.38), 0.06)
    m.vents(0, -1.16, 2.11, 1.47, 0.84, 4)
    m.wings(0, -1.176, 3.15, 0.84, bright)
    m.box(trim, (0, 0, 1.29), (2.54, 2.24, 0.23), 0.1)
    for s in SIDES:
        m.box(trim, (s * 1.241, 0, 2.75), (0.07, 1.14, 1.81))
        m.box(dark, (s * 1.285, 0, 2.75), (0.08, 0.51, 1.9))
        x = s * 0.86
        m.box(paint, (x, 0, 4.43), (0.79, 1.86, 1.49), 0.22)
        m.post(dark, (x - s * 0.41, 0, 5), (x + s * 0.43, 0, 5), 0.92, 16)
        m.post(trim, (x + s * 0.43, 0, 5), (x + s * 0.54, 0, 5), 0.73, 16)
        m.post(bright, (x + s * 0.54, 0, 5), (x + s * 0.62, 0, 5), 0.47, 10)
        m.post("Black", (x + s * 0.62, 0, 5), (x + s * 0.67, 0, 5), 0.28, 6)
        for z in (1.57, 3.51):
            m.bolt(s * 0.84, -1.16, z, 0.089, bright)
    m.post("Black", (-0.56, 0, 5), (0.56, 0, 5), 0.57, 14)
    m.box("Glow" if not gold else "Light", (0, -1.113, 3.82), (1.5, 0.08, 0.134))
    for label in ("Arm", "Knob"):
        m.origins[label] = (0, 0, 5)
    m.prefix = "Arm"
    m.disc(bright, 0, 0, 6.45, 0.298, 2.9, 14, 0.2)
    for h, r, d, mat in [
        (5.66, 0.362, 0.49, dark),
        (5.93, 0.368, 0.12, trim),
        (7.53, 0.32, 0.28, dark),
        (7.71, 0.364, 0.13, trim),
    ]:
        m.disc(mat, 0, 0, h, r, d, 12)
    m.prefix = "Knob"
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.75)
    bm.verts.index_update()
    m.add(
        "Gold" if gold else "Red",
        [(v.co.x, v.co.y, v.co.z + 8.25) for v in bm.verts],
        [[v.index for v in f.verts] for f in bm.faces],
    )
    bm.free()


def pad(m):
    m.prefix = "Pad"
    m.disc("Base", 0, 0, 0.39, 7.7, 0.78, 48, 7.44)
    m.disc("PaintDark", 0, 0, 0.82, 7.44, 0.14, 48)
    m.ring("Ring", (0, 0, 0.941), 7, 0.78, 0.146, 64)
    m.disc("Steel", 0, 0, 0.978, 6.19, 0.176, 48)
    m.disc("Black", 0, 0, 1.065, 5.97, 0.1, 48)
    m.ring("Paint", (0, 0, 1.126), 5.31, 0.14, 0.036, 48)
    m.disc("PaintDark", 0, 0, 1.13, 3.82, 0.05, 12)
    for i in range(12):
        t = tau * i / 12
        m.ring("SteelDark", (0, 0, 0.934), 7.52, 0.38, 0.17, 4, start=t + 0.033, arc=tau / 12 - 0.066)
        m.disc("Edge", 7.31 * cos(t), 7.31 * sin(t), 1.04, 0.105, 0.07, 6)
        for j in range(3):
            a = t + j * 0.075
            m.box(
                "Trim" if i % 3 == 0 else "Steel",
                (4.54 * cos(a), 4.54 * sin(a), 1.129),
                (0.58 if j == 0 else 0.25, 0.114, 0.046),
                rot=(0, 0, a),
            )
    # A swept jet inlay on the center puck.
    outline = [
        (0, 3.09),
        (0.36, 2.23),
        (0.45, 0.88),
        (2.78, -0.84),
        (2.78, -1.24),
        (0.42, -0.75),
        (0.33, -1.8),
        (1.21, -2.36),
        (1.21, -2.64),
        (0, -2.37),
    ]
    outline += [(-x, y) for x, y in reversed(outline[1:-1])]
    m.loft("Slate", [[(x, y, h) for x, y in outline] for h in (1.15, 1.175)])


def stand(m):
    m.box("SteelDark", (0, 0, 0.76), (26, 26, 1.52), 0.76)
    m.box("Trim", (0, 0, 1.48), (26.4, 26.4, 0.42), 0.2)
    m.box("PaintDark", (0, 0, 1.68), (25.7, 25.7, 0.24), 0.114)
    for i in range(-2, 3):
        for j in range(-2, 3):
            m.box("Slate" if abs(i) != 2 else "SteelDark", (i * 4.82, j * 4.82, 1.809), (4.756, 4.756, 0.094))
    for s in SIDES:
        m.box("Paint", (0, s * 12.98, 0.86), (21, 0.49, 0.9), 0.16)
        m.box("Paint", (s * 12.98, 0, 0.86), (0.49, 21, 0.9), 0.16)
        m.box("Line", (s * 8.74, 0, 1.88), (0.19, 23.98, 0.05))
        for t in SIDES:
            for i in range(5):
                m.box(
                    "Line",
                    (s * 10.79, t * (5.2 + i * 1.42), 1.88),
                    (2.35, 0.59, 0.049),
                    rot=(0, 0, s * t * 0.45),
                )
            for a, b in [(0, 1), (1, 0)]:
                m.box(
                    "Edge",
                    (s * (7 - 1.6 * a), t * (9.4 - 1.6 * b), 1.889),
                    (3.6 if a else 0.34, 3.6 if b else 0.34, 0.07),
                )
            for i in range(7):
                m.box(
                    "Black", (s * (6 + i * 0.49), t * 13.237, 0.86), (0.26, 0.06, 0.65), rot=(0, -s * 0.28, 0)
                )
            m.box("Glow", (s * 13.24, t * 7, 0.86), (0.06, 3.87, 0.29))
        m.box("Light", (0, s * 13.24, 0.86), (6, 0.09, 0.28))
    m.ring("SteelDark", (0, 0, 1.88), 4.54, 0.18, 0.061, 32)
    for i in range(4):
        m.ring("Line", (0, 0, 1.91), 4.74, 0.56, 0.052, 6, start=i * pi / 2 - 0.38, arc=0.76)
    for i in range(3):
        for s in SIDES:
            m.box("Edge", (s * 1.24, -7.95 + i * 1.29, 1.88), (2.83, 0.48, 0.06), rot=(0, 0, 0.45 * s))


def gantry(m):
    for s in SIDES:
        x = 16 * s
        m.box("SteelDark", (x, 0, 0.52), (4, 6, 1.04), 0.41)
        m.box("Paint", (x, 0, 2.18), (3.26, 4.78, 2.72), 0.27)
        m.stripes(x, -2.41, 2.35, 2.88, 1.04, 4)
        for t in SIDES:
            y = t * 1.59
            m.box("PaintDark", (x, y, 15), (1.9, 0.97, 23.72), 0.14)
            m.box("Trim", (x, y + t * 0.48, 15), (0.48, 0.12, 22.58))
            for h in (3.8, 14.61, 25.6):
                m.box("Steel", (x, y, h), (2.12, 1.19, 0.52))
            for j in range(7):
                m.box(
                    "Slate",
                    (x + t * 0.8, 0, 5.44 + 3 * j),
                    (0.28, 4.28, 0.32),
                    rot=((1 if j % 2 else -1) * 0.79, 0, 0),
                )
        m.box("Paint", (x, 0, 26), (3.26, 4.87, 1.6), 0.33)
        m.box("Black", (x, -2.46, 26), (2.46, 0.12, 0.87))
        m.box("Light", (x, -2.54, 26), (2.05, 0.08, 0.51))
        m.post("Trim", (x, 0, 21.28), (10 * s, 0, 27.23), 0.42, 8)
        m.post("SteelDark", (x, 0, 23), (11.65 * s, 0, 27.23), 0.23, 8)
        for i in range(12):
            m.box("Steel", (x + s * 1.01, 0, 5 + i * 1.69), (0.18, 2.84, 0.18))
    m.box("Trim", (0, 0, 28), (35.2, 3.72, 2.68), 0.28)
    for z in (26.74, 29.3):
        m.box("SteelDark", (0, 0, z), (35.81, 4.24, 0.46), 0.18)
    for s in SIDES:
        m.stripes(s * 13.16, -1.91, 28, 6.7, 1.78, 5)
        for x in (4, 8.5):
            m.box("PaintDark", (x * s, -1.9, 28), (1.22, 0.19, 2.05))
            for z in (27.4, 28.6):
                m.bolt(s * x, -2, z, 0.2)
        m.post("Rubber", (0.62 * s, 0, 25), (0.62 * s, 0, 18.16), 0.12)
    m.box("Paint", (0, 0, 27.43), (5.52, 4.82, 5.14), 0.32)
    m.box("PaintDark", (0, -2.47, 27.44), (4.56, 0.26, 3.49), 0.12)
    m.wings(0, -2.67, 27.42, 2.01)
    m.box("SteelDark", (0, 0, 18.1), (2.5, 1.6, 2.27), 0.3)
    m.stripes(0, -0.83, 18.17, 2.22, 1.5, 3)
    m.disc("Trim", 0, 0, 16.58, 0.47, 1.14)
    m.ring("Steel", (0, 0, 14.98), 1.46, 0.52, 0.52, 18, FRONT, pi / 2, pi * 1.54)
    m.post("Steel", (1.13, 0, 15.05), (0.87, 0, 15.82), 0.25, 8, 0.07)


def console(m):
    m.box("SteelDark", (0, 0, 0.24), (4, 2.52, 0.48), 0.17)
    m.box("Trim", (0, 0, 0.52), (3.81, 2.38, 0.14), 0.06)
    m.box("Paint", (0, 0.14, 1.66), (3.29, 1.94, 2.21), 0.24)
    m.vents(0, -0.872, 1.12, 2.35, 0.67, 4)
    m.wings(0, -0.888, 1.983, 1.22)
    for s in SIDES:
        m.box("PaintDark", (s * 1.52, -0.76, 1.66), (0.24, 0.31, 2.11), 0.09)
        m.box("Steel", (s * 1.54, 0.12, 2.71), (0.37, 1, 1.37), 0.14)
    # Keep the display's local normal on -Y even on the sloped console.
    tilt = -25 * pi / 180
    m.tilts["ConsoleScreen"] = tilt

    def panel(mat, x, y, z, size, b=0):
        pos = Vector((0, 0.3, 3.9)) + Euler((tilt, 0, 0)).to_matrix() @ Vector((x, y, z))
        m.box(mat, pos, size, b, (tilt, 0, 0))

    panel("PaintDark", 0, 0.14, 0, (4.26, 0.79, 2.89), 0.24)
    panel("Steel", 0, -0.26, 0, (4.04, 0.13, 2.69), 0.06)
    panel("Black", 0, -0.339, 0, (3.81, 0.06, 2.44))
    panel("ConsoleScreen", 0, -0.382, 0, (3.6, 0.062, 2.2))
    for x in (-1.88, 1.88):
        panel("Trim", x, -0.38, 0, (0.085, 0.06, 2.18))
    m.box("SteelDark", (0, -0.62, 2.55), (4.38, 1.42, 0.34), 0.14)
    for i in range(5):
        m.box("Trim" if i == 4 else "Steel", ((i - 2) * 0.73, -1.03, 2.77), (0.51, 0.43, 0.134), 0.055)


def shop(m):
    m.box("SteelDark", (0, -0.11, 0.26), (8.83, 5.67, 0.52), 0.19)
    m.box("Paint", (0, -0.11, 1.74), (8.55, 5.5, 2.69), 0.26)
    m.box("PaintDark", (0, -2.86, 1.85), (7.7, 0.17, 2.21), 0.08)
    m.wings(0, -2.99, 1.88, 2.14)
    for s in SIDES:
        m.vents(s * 2.99, -2.95, 1.84, 1.17, 1.36, 5)
        for z in (0.86, 2.83):
            m.bolt(s * 3.64, -2.96, z, 0.089)
        m.box("Trim", (s * 4.29, 0, 1.83), (0.07, 4.14, 0.35))
    m.box("Trim", (0, 0, 3.15), (8.96, 5.96, 0.29), 0.14)
    m.box("Edge", (0, 0, 3.39), (9, 6, 0.26), 0.12)
    m.box("PaintDark", (0, 2.6, 4.68), (8.96, 0.67, 2.88), 0.17)
    for s in SIDES:
        m.box("Paint", (s * 4.26, 1.83, 4.74), (0.41, 2.23, 2.7), 0.12)
    for h in (3.64, 4.86, 6.11):
        m.box("SteelDark", (0, 1.65, h), (8.92, 2.27, 0.14))
        m.box("Trim", (0, 0.51, h), (8.88, 0.12, 0.14))
    for j in range(2):
        for i in range(6):
            x = (i - 2.5) * 1.31
            z = 4.18 + j * 1.22
            color = ("Paint", "Trim", "Steel", "Red")[(i // 2 + j) % 4]
            m.box(color, (x, 1.66, z), (1.19, 1.55, 0.97), 0.09)
            m.box("Edge", (x, 0.876, z + 0.08), (0.81, 0.048, 0.29))
            m.box("SteelDark", (x, 0.85, z + 0.08), (0.54, 0.026, 0.057))
    # Countertop register, card reader, receipt and keypad.
    m.box("SteelDark", (2.43, -1, 3.87), (2.28, 1.94, 0.69), 0.14)
    m.box("Black", (2.43, -0.46, 4.52), (2.06, 0.5, 1.32), 0.15, (-0.24, 0, 0))
    m.box("Glow", (2.43, -0.735, 4.58), (1.74, 0.07, 0.87), rot=(-0.24, 0, 0))
    for i in range(4):
        for j in range(2):
            m.box(
                "Trim" if i == 3 else "Steel", (1.86 + i * 0.37, -1.24 - 0.37 * j, 4.26), (0.29, 0.25, 0.13)
            )
    m.box("Black", (-1.3, -1.19, 3.57), (3.81, 2.51, 0.1))
    m.box("Steel", (-2.41, -1.45, 3.69), (1.08, 1.17, 0.23), 0.1)
    m.box("PaintDark", (-2.41, -1.48, 3.827), (0.85, 0.89, 0.06))
    m.box("Glow", (-2.41, -1.27, 3.864), (0.66, 0.27, 0.024))
    for i in range(3):
        m.box("Steel", (-2.66 + i * 0.24, -1.67, 3.88), (0.16, 0.29, 0.05))


def bench(m):
    for x in (-2.9, 2.9):
        for y in (-1.43, 1.43):
            m.box("SteelDark", (x, y, 1.64), (0.58, 0.58, 3.28), 0.09)
            m.box("Rubber", (x, y, 0.18), (0.88, 0.88, 0.36), 0.12)
    m.box("PaintDark", (0, 0, 0.68), (6.36, 3.27, 0.34), 0.12)
    m.box("Paint", (-1.28, -0.04, 1.99), (3.31, 3.12, 2.34), 0.12)
    for i in range(3):
        h = 1.28 + i * 0.74
        m.box("Black", (-1.28, -1.61, h), (3, 0.11, 0.62))
        m.box("Paint", (-1.28, -1.68, h), (2.88, 0.13, 0.54))
        m.box("Steel", (-1.28, -1.79, h), (1.87, 0.17, 0.13))
    m.box("Trim", (0, 0, 3.31), (7, 4, 0.43), 0.17)
    m.box("Steel", (0, 0, 3.54), (6.9, 3.9, 0.13))
    m.box("PaintDark", (0, 1.66, 4.86), (6.63, 0.37, 2.77), 0.16)
    m.box("SteelDark", (0, 1.39, 6.16), (6.76, 1.24, 0.23), 0.1)
    m.box("Light", (0, 1, 6.04), (5.82, 0.33, 0.15))
    # Battery packs and raised charge contacts, then a miniature turbine on a cradle.
    for i in range(3):
        x = 1 + i * 0.61
        m.box("Black", (x, -0.39, 1.59), (0.57, 2.18, 1.47), 0.13)
        m.box("Line", (x, -1.492, 1.64), (0.36, 0.03, 0.77))
        m.box("Steel", (x, -0.37, 2.43), (0.27, 0.53, 0.27))
    m.box("SteelDark", (-1.5, -0.35, 3.86), (2.93, 2.26, 0.52), 0.14)
    for x in (-2.44, -0.56):
        m.box("Trim", (x, -0.35, 4.24), (0.48, 1.46, 0.86), 0.15)
    m.post("Slate", (-1.5, -1.24, 4.82), (-1.5, 1.21, 4.82), 0.91, 20, 0.61)
    m.post("Black", (-1.5, -1.36, 4.82), (-1.5, -1.23, 4.82), 0.86, 20)
    m.ring("Edge", (-1.5, -1.32, 4.82), 0.924, 0.135, 0.29, 20, FRONT)
    for j in range(10):
        a = j * tau / 10
        m.box(
            "Steel",
            (-1.5 + 0.47 * cos(a), -1.42, 4.82 + 0.47 * sin(a)),
            (0.63, 0.124, 0.167),
            rot=(0, 0.36 - a, 0),
        )
    m.post("Trim", (-1.5, -1.67, 4.82), (-1.5, -1.43, 4.82), 0.121, 12, 0.23)
    for i in range(4):
        x = 0.55 + i * 0.68
        m.disc("Steel", x, 1.18, 4.97, 0.085, 1.84, 6)
        m.disc("Trim" if i % 2 else "Glow", x, 1.18, 5.32, 0.19, 0.77, 8)
    m.box("Slate", (1.58, 1.1, 4.8), (3, 0.61, 0.18))
    m.box("Paint", (1.58, -0.54, 3.84), (2.67, 1.57, 0.49), 0.17)
    m.stripes(1.58, -1.36, 3.85, 2.09, 0.34, 6)
    for i in range(4):
        m.disc("Steel", 0.69 + i * 0.59, -0.51, 4.16, 0.22, 0.21, 8)
        m.disc("Black", 0.69 + i * 0.59, -0.51, 4.27, 0.145, 0.07, 6)


def board(m):
    m.box("PaintDark", (0, 0.14, 8.5), (16, 1.67, 17), 0.61)
    m.box("SteelDark", (0, -0.64, 8.47), (15.56, 0.54, 16.42), 0.24)
    m.box("Black", (0, -0.96, 8.18), (14.67, 0.18, 14.23), 0.08)
    m.box("LeaderboardScreen", (0, -1.063, 8.18), (14.18, 0.08, 13.71))
    for s in SIDES:
        x = 7.49 * s
        m.box("Paint", (x, -0.92, 8.5), (0.81, 0.44, 13.99), 0.2)
        m.box("Trim", (x, -1.15, 8.5), (0.21, 0.084, 11.42))
        for z in (1.14, 15.86):
            m.box("Steel", (x, -1.035, z), (0.97, 0.51, 1.29), 0.21)
            for h in (-0.31, 0.31):
                m.bolt(x, -1.312, z + h, 0.159, "SteelDark")
        m.vents(s * 4.96, -0.957, 16, 3.86, 0.8, 3)
        m.box("Trim", (s * 4.53, -1, 0.71), (4.78, 0.22, 0.28))
        for k in range(3):
            m.box("Glow", (s * (0.47 + k * 0.52), -1, 0.71), (0.34, 0.21, 0.27))
        for z in (2, 15):
            m.box("SteelDark", (s * 5, 0.99, z), (3, 0.94, 1.51), 0.21)
    m.wings(0, -1.086, 16, 2.12)


STATIONS = {
    "RollLever": lever,
    "LuckyLever": lambda m: lever(m, True),
    "RollPad": pad,
    "BuildStand": stand,
    "Gantry": gantry,
    "BuildConsole": console,
    "ShopCounter": shop,
    "UpgradeBench": bench,
    "LeaderboardFrame": board,
}
