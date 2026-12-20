"""New station silhouettes at the original assembly datums."""

import itertools
from math import cos, pi, radians, sin, tau

from geometry import FRONT, SIDES
from mathutils import Euler, Vector
from parts import badge, lens, line, plate, rib, slab


def lever(m, golden=False):
    rail = "Gold" if golden else "Trim"
    handle = "Gold" if golden else "Red"
    casing = "Brass" if golden else "Paint"
    m.prefix = "Base"
    slab(m, "Rubber", 0, 0, 0.17, 4, 3, 0.34, 0.41)
    slab(m, "Steel", 0, 0, 0.4, 3.9, 2.9, 0.13, 0.37)
    slab(m, rail, 0, 0, 0.56, 3.72, 2.69, 0.2, 0.4)
    slab(m, "Black", 0, 0, 0.76, 3.51, 2.46, 0.24, 0.31)
    m.prefix = "Housing"
    plate(m, casing, 0, 0.07, 2.31, 3.23, 2.1, 3.16, 0.41)
    plate(m, "Black", 0, -1.02, 2.32, 2.36, 0.18, 2.72, 0.44)
    plate(m, "SteelDark", 0, -1.126, 2.31, 2.05, 0.072, 2.42, 0.39)
    m.vents(0, -1.18, 1.52, 1.61, 0.62, 4)
    m.post("Black", (0, -1.14, 2.66), (0, -1.23, 2.66), 0.78, 20)
    m.ring("Steel", (0, -1.24, 2.66), 0.81, 0.083, 0.15, 24, FRONT)
    for k in range(12):
        a = radians(-32 + k * 22)
        m.box(
            "Glow" if k > 2 else "Trim",
            (0.59 * cos(a), -1.28, 2.66 + 0.59 * sin(a)),
            (0.16, 0.065, 0.067),
            rot=(0, -a, 0),
        )
    line(m, "Light", (0, -1.33, 2.66), (0.3, -1.33, 3.04), 0.056)
    m.bolt(0, -1.35, 2.66, 0.102, rail)
    for s in SIDES:
        plate(m, "Steel", 1.36 * s, -1, 2.32, 0.23, 0.27, 2.52)
        plate(m, "Glow", 1.36 * s, -1.15, 2.4, 0.11, 0.08, 1.85)
        plate(m, "Black", 1.17 * s, 0.16, 4.17, 0.82, 1.81, 2.65, 0.27)
        m.post(rail, (s * 0.75, 0, 5), (s * 1.65, 0, 5), 0.91, 12)
        m.post("SteelDark", (s * 1.65, 0, 5), (s * 1.75, 0, 5), 0.58, 12)
        m.post("Glow", (s * 1.75, 0, 5), (s * 1.79, 0, 5), 0.32, 8)
        m.box(rail, (s * 1.15, -0.82, 4.15), (0.59, 0.17, 1.16), 0.08)
        for k in range(3):
            rib(m, s * 1.15, -0.916, 3.87 + 0.28 * k, 0.47, "Black")
    for s in SIDES:
        m.post("Steel", (s * 0.59, 0, 5), (s * 1, 0, 5), 0.32, 12)
    m.post("Steel", (-0.59, 0, 5), (0.59, 0, 5), 0.21, 12)
    m.prefix = "Arm"
    for k in ["Arm", "Knob"]:
        m.origins[k] = (0, 0, 5)
    m.post("Black", (-0.55, 0, 5), (0.55, 0, 5), 0.5, 12)
    for s in SIDES:
        m.disc("Steel", s * 0.31, 0, 6.52, 0.144, 2.85, 10)
        m.disc(rail, s * 0.31, 0, 5.88, 0.21, 1.08, 10)
        m.disc("Black", s * 0.31, 0, 6.48, 0.21, 0.17, 10)
    plate(m, "Black", 0, -0.02, 7.19, 0.86, 0.27, 1.05, 0.13)
    for j in range(3):
        rib(m, 0, -0.172, 6.91 + j * 0.24, 0.61, "Glow")
    m.prefix = "Knob"
    m.post("Black", (-1.48, 0, 8.25), (1.48, 0, 8.25), 0.57, 16)
    for s in SIDES:
        for a, b, r, c in [
            (0.52, 1.38, 0.67, handle),
            (1.38, 1.48, 0.7, "Steel"),
            (1.48, 1.64, 0.75, handle),
            (1.64, 1.69, 0.47, "Black"),
            (1.69, 1.72, 0.34, "Glow"),
        ]:
            m.post(c, (s * a, 0, 8.25), (s * b, 0, 8.25), r, 16)
    for s in SIDES:
        for i in range(4):
            u = 0.77 + i * 0.143
            m.post("Black", (s * u, 0, 8.25), (s * (u + 0.045), 0, 8.25), 0.68, 16)
    plate(m, handle, 0, -0.41, 8.25, 1.24, 0.49, 1.03, 0.22)
    badge(m, 0, -0.681, 8.23, 0.52, "Edge", "Light")


def pad(m):
    m.prefix = "Pad"
    m.disc("Base", 0, 0, 0.565, 7.7, 0.32, 48, 7.59)
    m.disc("Black", 0, 0, 0.78, 7.48, 0.22, 48)
    m.ring("Ring", (0, 0, 0.935), 7, 0.59, 0.19, 56)
    m.disc("PaintDark", 0, 0, 0.9, 6.25, 0.16, 40)
    m.disc("SteelDark", 0, 0, 0.982, 3.61, 0.081, 12)
    for r, w, c in [(4, 0.13, "Steel"), (3.21, 0.06, "Glow"), (1.93, 0.15, "Black")]:
        m.ring(c, (0, 0, 1.033), r, w, 0.071, 32)
    for j in range(12):
        a = tau * j / 12

        def tab(r, t, d, w, c, h=0.13, z=1.054, a=a):
            m.box(
                c,
                (r * cos(a) - t * sin(a), r * sin(a) + t * cos(a), z),
                (d, w, h),
                rot=(0, 0, a),
            )

        tab(7.31, 0, 0.49, 1.64, "Steel")
        tab(7.31, 0, 0.34, 0.96, "Black", 0.05, 1.135)
        tab(7.31, 0, 0.17, 0.72, "Light", 0.04, 1.166)
        m.ring("Paint", (0, 0, 1.053), 6.12, 1.67, 0.147, 4, start=a - 0.238, arc=0.476)
        for n in range(3):
            tab(
                5.35,
                n * 0.27 - 0.27,
                0.66,
                0.145,
                "Trim" if j % 3 == 0 else "Slate",
                0.05,
                1.135,
            )
        tab(2.56, 0, 0.86, 0.085, "Steel")
    m.disc("Black", 0, 0, 1.075, 1.47, 0.15, 12)
    m.disc("Glow", 0, 0, 1.162, 1.06, 0.08, 8)


def stand(m):
    for w, z, h, c in [
        (26, 0.68, 0.56, "Rubber"),
        (25.75, 1, 0.13, "Glow"),
        (26, 1.3, 0.51, "PaintDark"),
        (25.75, 1.61, 0.17, "Steel"),
        (24.93, 1.74, 0.19, "SteelDark"),
    ]:
        slab(m, c, 0, 0, z, w, w, h, 4.4)
    m.disc("Black", 0, 0, 1.865, 10.36, 0.086, 32)
    m.disc("Slate", 0, 0, 1.91, 8.9, 0.052, 32)
    for j in range(8):
        a = j * tau / 8
        m.ring("Glow", (0, 0, 1.92), 9.78, 0.22, 0.074, 5, start=a - 0.325, arc=0.65)
        for k in range(3):
            m.box(
                "Trim",
                (
                    9.51 * cos(a + 0.045 * k + 0.35),
                    9.51 * sin(a + 0.045 * k + 0.35),
                    1.934,
                ),
                (0.96, 0.24, 0.036),
                rot=(0, 0, a + 0.35),
            )
        m.box(
            "SteelDark",
            (6.34 * cos(a), 6.34 * sin(a), 1.952),
            (5, 0.1, 0.041),
            rot=(0, 0, a),
        )
    for s in SIDES:
        for t in SIDES:
            slab(m, "Black", s * 10.86, t * 5.7, 1.88, 2.02, 4.13, 0.14, 0.42)
            for k in range(6):
                m.box(
                    "Steel",
                    (s * 10.86, t * 5.7 + k * 0.59 - 1.45, 1.96),
                    (1.74, 0.187, 0.05),
                )
            m.box("Light", (s * 5.28, t * 11.56, 1.91), (4.36, 0.24, 0.12))
            m.box(
                "Trim",
                (s * 8.15, t * 11.09, 1.92),
                (1.56, 0.36, 0.15),
                rot=(0, 0, -s * t * 0.78),
            )
        m.stripes(s * 5.73, -13.02, 1.3, 4.23, 0.43, 9, "Trim")
    m.ring("Edge", (0, 0, 1.967), 3.12, 0.1, 0.058, 20)

    # Retain the lower seat while clearing the Infinite underbody at 1.6x.
    for verts, _ in m.groups.values():
        for pt in verts:
            pt.z = 0.4 + 0.72 * (pt.z - 0.4)


def gantry(m):
    for s in SIDES:
        x = 28.24 * s
        slab(m, "Black", x, 0, 0.62, 4.35, 6, 1.24, 0.5)
        slab(m, "Trim", x, 0, 1.48, 4.25, 5.88, 0.5, 0.5)
        slab(m, "Paint", x, 0, 2.95, 4.07, 5.41, 2.56, 0.48)
        m.stripes(x, -2.74, 2.85, 3.4, 1.02, 5)
        slab(m, "Black", x, 0, 14.4, 2.83, 3.45, 21.8, 0.46)
        for t in SIDES:
            m.box("Steel", (x + t * 0.96, 0, 14.3), (0.45, 3.8, 20.5))
            m.box("Glow", (x + t * 0.94, -1.976, 17), (0.19, 0.12, 12.3))
            for z in [4.1, 12.1, 23.1]:
                slab(m, "Paint", x, 0, z, 3.44, 4.3, 0.68, 0.38)
        m.box("Trim", (x, -1.81, 15.2), (0.88, 0.28, 18.6))
        for z in [6, 14, 22]:
            m.bolt(x, -2.18, z, 0.23, "Edge")
        line(m, "Trim", (x, 0, 19), (s * 19.41, 0, 26), 1.3, 1.31)
        line(m, "Black", (x, -0.27, 18), (s * 19.41, -0.27, 25), 0.38, 0.38)
        # Folded manipulator with a telescoping hydraulic ram.
        joints = [(x, -2.26, 9.3), (s * 22.41, -2.26, 17.73), (s * 17.48, -2.26, 15.64)]
        for p, q in itertools.pairwise(joints):
            line(m, "Trim", p, q, 1.38, 1.38)
            line(m, "Black", (p[0], -2.99, p[2]), (q[0], -2.99, q[2]), 0.57, 0.14)
        m.post("Steel", (x, -2.03, 13), (s * 22.81, -2.03, 17), 0.245, 8)
        for j, (u, v, w) in enumerate(joints):
            rad = [1.29, 1.11, 0.84][j]
            m.post("SteelDark", (u, -1.42, w), (u, -3.04, w), rad, 12)
            lens(m, u, -3.11, w, rad * 0.69, "Glow")
        for t in SIDES:
            p = (s * 17.26 + t * 0.48, -2.41, 15.12)
            line(m, "Steel", p, (p[0] + t * 0.48, -2.41, 13.81), 0.33, 0.68)
        slab(m, "PaintDark", x, 0, 24.73, 4, 5, 2, 0.56)
        plate(m, "Light", x, -2.53, 24.73, 2.89, 0.16, 0.62)
    for z, w, d, h, c in [
        (26, 60, 3.7, 1.26, "Black"),
        (27.5, 60.9, 3.2, 2.47, "Paint"),
        (29, 61, 3.94, 0.62, "Steel"),
        (29.59, 60.8, 2.65, 0.71, "Trim"),
    ]:
        slab(m, c, 0, 0, z, w, d, h, 0.62)
    for s in SIDES:
        m.stripes(s * 26.19, -1.69, 27.47, 7.9, 1.49, 9, "Trim")
        plate(m, "Black", s * 16.62, -1.74, 27.49, 10.38, 0.34, 1.86, 0.22)
        for j in range(7):
            line(
                m,
                "Steel",
                (s * (11.82 + j * 1.35), -1.98, 26.78),
                (s * (13.17 + j * 1.35), -1.98, 28.14),
                0.28,
                0.21,
            )
        line(m, "Glow", (s * 12, -1.91, 26.1), (s * 22, -1.91, 26.1), 0.18, 0.19)
        m.box("Light", (s * 16.9, 0, 25.28), (9.82, 2, 0.18))
        plate(m, "SteelDark", s * 7.82, -1.69, 27.47, 6.14, 0.33, 1.58)
        m.box("Glow", (s * 7.82, -1.91, 27.47), (5.7, 0.16, 0.28))
        m.box("Light", (s * 6, 0, 25.28), (9.82, 2, 0.18))
        m.post("Steel", (s * 0.61, 0, 25.5), (s * 0.61, 0, 20.56), 0.125, 8)
    plate(m, "Black", 0, -1.62, 27.7, 7, 2.34, 4.55, 0.8)
    plate(m, "Paint", 0, -2.86, 27.7, 6.52, 0.32, 4, 0.63)
    badge(m, 0, -3.12, 27.7, 2.73)
    slab(m, "Trim", 0, 0, 19.94, 2.9, 2, 2, 0.31)
    m.stripes(0, -1.02, 20, 2.51, 0.91, 4)
    m.ring(
        "Steel", (0, 0, 18.18), 1.01, 0.31, 0.43, 13, FRONT, start=pi / 2, arc=1.48 * pi
    )


def console(m):
    slab(m, "Black", 0, 0, 0.24, 4.3, 2.53, 0.48, 0.36)
    slab(m, "Glow", 0, 0, 0.52, 3.91, 2.26, 0.14, 0.32)
    slab(m, "Paint", 0, 0.11, 1.42, 3.29, 1.93, 1.67, 0.43)
    badge(m, 0, -0.963, 1.5, 1.13)
    for s in SIDES:
        line(m, "Steel", (s * 1.31, -0.48, 0.41), (s * 1.91, -0.48, 2.31), 0.29, 0.43)
        m.disc("Trim", s * 1.69, 0.44, 2.55, 0.25, 1.81, 8)
    tilt = radians(-25)
    m.tilts["ConsoleScreen"] = tilt

    def panel(c, y, w, d, h, b=0):
        pos = Vector((0, 0.3, 3.9)) + Euler((tilt, 0, 0)).to_matrix() @ Vector(
            (0, y, 0)
        )
        m.box(c, pos, (w, d, h), b, rot=(tilt, 0, 0))

    panel("Steel", 0.12, 4.48, 0.85, 2.98, 0.22)
    panel("Black", -0.286, 4.26, 0.19, 2.72, 0.08)
    panel("ConsoleScreen", -0.401, 3.6, 0.062, 2.2)
    slab(m, "Black", 0, -0.41, 2.33, 4.53, 1.95, 0.36, 0.22)
    for j in range(6):
        m.box(
            "Glow" if j < 3 else "Slate",
            ((j - 2.5) * 0.406, -1.058, 2.548),
            (0.297, 0.39, 0.091),
        )
    for s in SIDES:
        m.disc("Steel", 1.76 * s, -0.89, 2.55, 0.28, 0.14, 10)
        m.disc("Red" if s < 0 else "Trim", 1.76 * s, -0.89, 2.69, 0.193, 0.18, 10)
        m.box("Glow", (s * 2.15, -0.56, 2.314), (0.14, 1.19, 0.44))
    # Offset the screen beside long noses without moving the base datum.
    for verts, _ in m.groups.values():
        for pt in verts:
            pt.x -= 6.68
    slab(m, "Black", -2.64, 0, 0.089, 6.17, 1.01, 0.178, 0.14)
    for i in range(9):
        m.box(
            "Trim", (-4.39 + i * 0.51, 0, 0.196), (0.24, 0.79, 0.041), rot=(0, 0, -0.34)
        )


from utilities import bench, board, shop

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
