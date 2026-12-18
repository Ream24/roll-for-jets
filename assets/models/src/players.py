"""Modular aircraft. Mesh origins stay at the hull center for either set."""

import itertools
from math import cos, sin, tau

from shapes import Mesh, canopy, flash

# CFrame.new(x, y, z) in Plane/init.luau maps to Blender (x, z, y).
MOUNTS = {
    "Hull": (0, 0, 0),
    "Engine": (0, -5.6, 0),
    "Wings": (0, -0.5, -0.3),
    "FuelTank": (0, 0.5, -1.4),
    "Weapon": (0, -3.5, -0.6),
}
SIDES = (-1, 1)


def hull(m, jet):
    if jet:
        m.body(
            [
                (-5, 0.99, 0.96, 0),
                (-3.9, 1.14, 1.04, 0),
                (-2.2, 1.43, 1.23, 0),
                (0.6, 1.47, 1.17, 0.03),
                (3.8, 0.85, 0.77, 0.13),
                (5, 0.58, 0.52, 0.21),
            ],
            lambda i, j: "Pearl" if j in (7, 8, 9) else "Paint" if j != 5 else "Steel",
        )
        for s in SIDES:
            m.body(
                [
                    (-2.95, 0.29, 0.45, -0.08),
                    (-2.6, 0.47, 0.56, -0.1),
                    (1.55, 0.38, 0.43, -0.03),
                    (2.8, 0.13, 0.24, 0.1),
                ],
                "Steel",
                1.24 * s,
                8,
                "Intake",
            )
            m.box(1.63 * s, -2.36, 0.1, 0.09, 0.63, 0.1, "Glow")
            for i in range(3):
                m.rod(
                    (s * 0.78, 1.43 + i * 0.31, 0.93 - i * 0.055),
                    (s * 1.22, 1.63 + i * 0.31, 0.35 - i * 0.055),
                    0.067,
                    "Rubber",
                    6,
                )
        m.drum(0, 4.81, 0.21, 0.65, 0.49, "Trim", 12, 0.58)
        m.drum(0, 5.08, 0.21, 0.5, 0.12, "Intake")
        m.drum(0, 5.16, 0.21, 0.37, 0.09, "Glow")
        canopy(m, -1.23, 1, 0.91, 4, 1.03)
    else:
        stations = [
            (-5, 1.14, 1.08, 0),
            (-3.2, 1.34, 1.27, 0),
            (-0.65, 1.38, 1.29, 0.02),
            (1.55, 1.11, 1.06, 0.08),
            (4.5, 0.51, 0.55, 0.24),
            (5.3, 0.28, 0.32, 0.28),
        ]
        m.body(
            stations,
            lambda i, j: [
                "Honey",
                "Oak",
                "Ash",
                "Honey",
                "Oak",
                "Honey",
                "Cedar",
                "Oak",
                "Cedar",
                "Oak",
                "Cedar",
                "Oak",
            ][j],
        )
        for y, w, h, z in stations[1:-1]:
            m.body([(y + a, w + 0.045, h + 0.045, z) for a in (-0.075, 0.075)], "Walnut")
            for s in SIDES:
                m.rod((s * (w - 0.045), y, z), (s * (w + 0.04), y, z), 0.075, "Brass", 6)
        for s in SIDES:
            m.rod((s * 1.24, -3.96, 0.21), (s * 1.36, -0.9, 0.26), 0.06, "Ivory", 6)
            m.rod((s * 1.08, 1.51, 0.18), (s * 0.43, 4.86, 0.31), 0.067, "Cherry", 6)
            for i in range(3):
                x = s * (1.17 + i * 0.035)
                m.rod((x, -4.43 + i * 0.34, 0.38), (x + s * 0.2, -4.31 + i * 0.34, 0.69), 0.115, "Steel")
        canopy(m, -1.26, 1.17, 0.89, 3.04, 0.98)
        m.drum(0, 5.18, 0.27, 0.39, 0.39, "Cherry", 10, 0.21)


def engine(m, jet):
    if jet:
        m.body(
            [(-6.48, 0.93, 0.93, 0), (-6.28, 1.22, 1.22, 0), (-5.66, 1.29, 1.29, 0), (-4.84, 1.06, 1.06, 0)],
            lambda i, j: ["Pearl", "Paint", "Steel"][i],
            n=16,
        )
        m.drum(0, -6.49, 0, 0.89, 0.06, "Intake", 16)
        m.drum(0, -6.53, 0, 0.75, 0.05, "Glow", 16)
        m.drum(0, -6.56, 0, 0.64, 0.04, "Rubber", 16)
        for i in range(10):
            a = i * tau / 10
            m.loft(
                [
                    [
                        (r * cos(a + b), y, r * sin(a + b))
                        for r, b in [(0.2, 0), (0.62, 0.27), (0.62, 0.54), (0.2, 0.35)]
                    ]
                    for y in (-6.62, -6.57)
                ],
                "Trim",
            )
        m.drum(0, -6.89, 0, 0.085, 0.68, "Pearl", 12, 0.29)
        m.drum(0, -5.52, 0, 1.27, 0.13, "Glow", 16)
        for s in SIDES:
            m.fin(s * 1.11, [(-5.43, 0), (-5.38, 0.29), (-4.65, 0.23), (-5.15, -0.14)], 0.27, "Paint")
    else:
        m.drum(0, -5.33, 0, 1.31, 1.02, "Cherry", 16, 1.17)
        m.drum(0, -4.93, 0, 1.26, 0.19, "Brass", 16)
        m.drum(0, -5.81, 0, 1.34, 0.23, "Ivory", 16)
        m.drum(0, -5.98, 0, 1.2, 0.17, "Steel", 16)
        for i in range(10):
            a = i * tau / 10
            m.drum(0.94 * cos(a), -6.09, 0.94 * sin(a), 0.12, 0.11, "Brass", 8)
        m.drum(0, -6.23, 0, 0.51, 0.44, "Walnut")
        for i in range(3):
            a = tau * (i / 3 + 0.21)
            rings = []
            for r, w, offset in [
                (0.2, 0.13, 0),
                (1.54, 0.35, 0.08),
                (2.18, 0.3, 0.03),
                (2.41, 0.26, 0),
                (2.72, 0.16, -0.05),
            ]:
                rings.append(
                    [
                        (
                            r * cos(a) - (u * w + offset) * sin(a),
                            -6.39 + v * 0.095,
                            r * sin(a) + (u * w + offset) * cos(a),
                        )
                        for u, v in [(-1, -0.38), (0.1, -1), (1, 0.05), (0.73, 0.65), (-0.65, 0.72)]
                    ]
                )
            m.loft(rings, lambda j, k: ["Oak", "Honey", "Ivory", "Cherry"][j] if k != 4 else "Walnut")
        m.body(
            [(-7.09, 0.12, 0.12, 0), (-6.94, 0.39, 0.39, 0), (-6.6, 0.56, 0.56, 0), (-6.41, 0.55, 0.55, 0)],
            "Brass",
            n=12,
        )


def wings(m, jet):
    for s in SIDES:
        if jet:
            m.foil(
                s,
                [
                    (0, -2.78, 2.7, -0.31, 0.53),
                    (2.47, -1.94, 2.65, -0.29, 0.49),
                    (5.9, 0.53, 3.05, -0.16, 0.33),
                    (6.35, 0.86, 3.12, -0.14, 0.28),
                    (7.94, 2.02, 3.44, -0.055, 0.16),
                ],
                ["Steel", "Paint", "Glow", "Paint"],
                "Pearl",
            )
            m.fin(7.84 * s, [(1.94, -0.1), (3.08, 0.84), (3.66, 0.97), (3.4, -0.14)], 0.16, "Paint", s * 0.23)
            m.foil(s, [(0, 3.04, 5.03, 0.22, 0.29), (3.42, 5.04, 5.83, 0.34, 0.12)], ["Paint"], "Pearl")
            m.fin(0.48 * s, [(2.54, 0.32), (4.16, 2.29), (5.02, 2.29), (4.89, 0.32)], 0.18, "Paint", s * 0.3)
            m.fin(0.48 * s, [(3.93, 1.95), (4.18, 2.31), (5.06, 2.31), (5.04, 1.95)], 0.2, "Glow", s * 0.3)
            flash(m, s, 4.26, 0.73, 0.027, 1.1, "Cloud", 0.63)
            m.body(
                [
                    (-1.83, 0.07, 0.07, -0.24),
                    (-0.94, 0.29, 0.24, -0.24),
                    (2.79, 0.23, 0.22, -0.16),
                    (3.5, 0.13, 0.14, -0.12),
                ],
                "Steel",
                s * 3.18,
                8,
            )
            m.drum(3.18 * s, 3.52, -0.12, 0.12, 0.07, "Glow", 8)
        else:
            stations = []
            for x in [0, 2.02, 3.28, 4.54, 5.8, 6.18, 6.67, 7.56, 8.05, 8.22]:
                cut = max(0, x - 7.5) ** 2
                stations.append(
                    (x, -2.34 + 0.055 * x + cut, 1.27 + 0.012 * x - cut, -0.3 + 0.028 * x, 0.51 - 0.033 * x)
                )
            m.foil(
                s,
                stations,
                ["Oak", "Honey", "Oak", "Honey", "Oak", "Ivory", "Cherry", "Cherry", "Cherry"],
                "Cedar",
            )
            for x in [2, 3.28, 4.54, 5.8]:
                front = -2.34 + 0.055 * x
                chord = 1.27 + 0.012 * x - front
                h = 0.51 - 0.033 * x
                points = [
                    (s * x, front + chord * t, -0.3 + 0.028 * x + h * k)
                    for t, k in [(0.04, 0.37), (0.17, 0.53), (0.75, 0.39), (0.96, 0.16)]
                ]
                for a, b in itertools.pairwise(points):
                    m.rod(a, b, 0.027, "Cedar", 6)
                for p in points[1:3]:
                    m.rod(p, (p[0], p[1], p[2] + 0.051), 0.065, "Brass", 6)
            m.rod((s * 5.13, -0.65, 0.005), (s * 5.13, -0.65, 0.061), 0.63, "Cherry", 20)
            m.rod((s * 5.13, -0.65, 0.06), (s * 5.13, -0.65, 0.084), 0.43, "Ivory", 20)
            m.rod((s * 5.13, -0.65, 0.08), (s * 5.13, -0.65, 0.103), 0.24, "Sky", 16)
            m.foil(
                s,
                [
                    (0, 3.65, 5.24, 0.33, 0.32),
                    (2.3, 3.98, 5.49, 0.38, 0.25),
                    (2.58, 4.04, 5.5, 0.39, 0.21),
                    (3.21, 4.42, 5.32, 0.42, 0.14),
                ],
                ["Honey", "Ivory", "Cherry"],
                "Cedar",
            )
            m.rod((s * 0.78, -0.31, -0.85), (s * 4.86, -1, -0.21), 0.074, "Brass")
        m.box(s * 0.48, 0, -0.3, 1.02, 1.4, 0.4, "Steel" if jet else "Oak")
    if not jet:
        m.fin(
            0,
            [(3, 0.39), (3.9, 2.05), (4.29, 2.45), (5.02, 2.45), (5.32, 2.13), (5.31, 0.39)],
            0.24,
            "Cherry",
        )
        m.fin(0, [(3.22, 0.81), (3.45, 1.23), (5.32, 1.23), (5.32, 0.81)], 0.26, "Ivory")


def tank(m, jet):
    m.box(0, 0.5, -1.08, 0.76, 1.86, 0.61, "Steel" if jet else "Walnut")
    if jet:
        m.body(
            [
                (-1.94, 0.08, 0.08, -1.54),
                (-1.21, 0.56, 0.49, -1.54),
                (-0.59, 0.67, 0.59, -1.54),
                (1.64, 0.67, 0.59, -1.54),
                (2.93, 0.27, 0.29, -1.54),
                (3.5, 0.1, 0.12, -1.54),
            ],
            lambda i, j: "Pearl" if j in (7, 8, 9) else ["Trim", "Glow", "Paint", "Paint", "Steel"][i],
        )
        for s in SIDES:
            m.fin(s * 0.65, [(-0.49, -1.4), (1.51, -1.4), (1.8, -1.57), (-0.15, -1.57)], 0.06, "Glow")
            m.plate([(0, 2), (s * 0.97, 3.18), (0, 3.03)], -1.54, 0.1, "Steel")
    else:
        m.body(
            [
                (-1.09, 0.53, 0.53, -1.55),
                (-0.41, 0.665, 0.665, -1.55),
                (1.41, 0.665, 0.665, -1.55),
                (2.09, 0.53, 0.53, -1.55),
            ],
            lambda i, j: "Honey" if j % 2 else "Oak",
            caps="Cedar",
        )
        for y, r in [(-0.98, 0.61), (-0.27, 0.71), (1.27, 0.71), (1.98, 0.61)]:
            m.drum(0, y, -1.55, r, 0.14, "Steel")
        m.drum(0, -1.1, -1.55, 0.25, 0.12, "Brass")


def weapon(m, jet):
    for s in SIDES:
        x = 1.54 * s
        m.rod((-0.1 * s, -3.5, -0.6), (x, -3.34, -0.67), 0.2, "Steel" if jet else "Walnut")
        if jet:
            m.body(
                [
                    (-4.21, 0.27, 0.27, -0.67),
                    (-3.85, 0.44, 0.4, -0.67),
                    (-2.57, 0.41, 0.37, -0.67),
                    (-2.21, 0.22, 0.21, -0.67),
                ],
                "Paint",
                x,
                8,
            )
            m.drum(x, -4.79, -0.67, 0.22, 1.53, "Steel", 10)
            for y in [-4.3, -4.6, -4.9, -5.42]:
                m.drum(x, y, -0.67, 0.27, 0.17, "Pearl" if y != -5.42 else "Glow", 10)
            m.drum(x, -5.61, -0.67, 0.27, 0.31, "Rubber", 10)
            m.drum(x, -5.77, -0.67, 0.17, 0.05, "Glow", 10)
            m.box(x, -3.23, -0.32, 0.16, 0.89, 0.16, "Glow")
        else:
            m.drum(x, -3.46, -0.69, 0.2, 1.84, "Oak", 8)
            for dx in [-0.3, 0.3]:
                tip = (x + dx, -4.49, -0.13)
                m.rod((x, -3.91, -0.69), tip, 0.1, "Honey")
                m.rod(tip, (x, -3.14, -0.15), 0.049, "Cherry", 6)
                m.drum(x + dx, -4.5, -0.13, 0.14, 0.18, "Brass", 8)
            m.rod((x, -3.23, -0.7), (x, -3.15, -0.23), 0.09, "Walnut")
            m.drum(x, -3.11, -0.16, 0.22, 0.36, "Cherry", 8)


BUILD = {"Hull": hull, "Engine": engine, "Wings": wings, "FuelTank": tank, "Weapon": weapon}


def build(slot, jet):
    m = Mesh("Paint" if jet else None)
    BUILD[slot](m, jet)
    return m.finish(slot)
