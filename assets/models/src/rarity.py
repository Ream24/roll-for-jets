"""Interchangeable flight hardware, in studs about the original hull datum."""

from math import cos, sin, tau

from players import SIDES
from shapes import Mesh, canopy

# RGB swatches for the Blender previews. The game tints Paint and Glow at runtime.
TIERS = {
    "Common": "7d8894",
    "Uncommon": "2fae4e",
    "Rare": "2f7cf6",
    "Epic": "9b44ee",
    "Legendary": "e69500",
    "Mythic": "ff3d8b",
}
BASE = list(TIERS)
SUPER = {
    "Exotic": "00ebba",
    "Chromatic": "ff4eaa",
    "DarkMatter": "a02fff",
    "Godly": "ffd249",
    "Astral": "5898ff",
    "Ethereal": "8effff",
    "Infinite": "fafcff",
}
TIERS.update(SUPER)


def limits(name):
    """Triangle caps per part and per plane, then the per-axis reference multiplier."""
    return (2500, 7000, 2) if name.removeprefix("Plane_") in SUPER else (1500, 4000, 1.5)


def tint(obj, hex_color, unique=False):
    for slot in obj.material_slots:
        mat = slot.material
        if mat.name not in ("Paint", "Glow"):
            continue
        glow = mat.name == "Glow"
        if unique:
            mat = mat.copy()
            slot.material = mat
        color = tuple((v / 255) ** 2.2 for v in bytes.fromhex(hex_color)) + (1,)
        mat.diffuse_color = color
        node = mat.node_tree.nodes.get("Principled BSDF")
        node.inputs["Base Color"].default_value = color
        if glow:
            node.inputs["Emission Color"].default_value = color
            node.inputs["Emission Strength"].default_value = 3.0


def sidebody(m, sign, sections, colors, n=8, cap=None):
    """Sweep an oval through (distance, lateral offset, height, radius X, radius Z)."""
    m.loft(
        [
            [
                (sign * (x + w * cos(tau * (i + 0.5) / n)), y, z + h * sin(tau * (i + 0.5) / n))
                for i in range(n)
            ]
            for y, x, z, w, h in sections
        ],
        lambda i, j: colors[i],
        cap,
    )


def strip(m, s, a, b, width, color):
    m.rod((s * a[0], *a[1:]), (s * b[0], *b[1:]), width, color, 5)


def hull(m, k):
    # All bodies present the same nose socket at -5. Keep the undercarriage clear.
    beam = [1.28, 1.19, 1.32, 1.45, 1.71, 1.24][k]
    end = [4.4, 5.08, 5.73, 5.22, 5.12, 6.35][k]
    top = [1.07, 0.91, 0.94, 0.98, 1.16, 0.85][k]
    skin = ["Pearl", "Paint", "Paint", "Slate", "Steel", "Pearl"][k]
    edge = ["Paint", "Cloud", "Pearl", "Paint", "Paint", "Paint"][k]
    profile = [
        (-5, 1.03, 0.96, 0),
        (-4.4, 1.1, 1, 0),
        (-2.2, beam, top, 0.01),
        (0.38, beam, top, 0),
        (2.15, beam * 0.81, 0.82, 0.04),
        (3.85, 0.78, 0.62, 0.12),
        (end, 0.46, 0.39, 0.2),
    ]

    def scheme(i, j):
        if j in (7, 8, 9):
            return "Trim" if k < 4 else "Steel"
        if j in (0, 4):
            return edge
        return "Steel" if i == 0 else skin

    m.body(profile, scheme)
    cab = [
        (-1.36, 0.98, 0.85, 3.04, 0.93),
        (-1.43, 0.79, 0.78, 3.88, 0.89),
        (-1.93, 0.84, 0.72, 3.54, 0.8),
        (-1.52, 0.88, 0.86, 4.19, 0.88),
        (-1.2, 1.04, 1.03, 4.61, 0.94),
        (-1.87, 0.76, 0.76, 4.52, 0.67),
    ][k]
    canopy(m, *cab)
    m.drum(0, end, 0.2, 0.49, 0.25, "Steel", 10, 0.42)
    m.drum(0, end + 0.14, 0.2, 0.344, 0.09, "Glow", 10)
    for s in SIDES:
        if k == 0:
            for i in range(3):
                m.box(1.235 * s, -1.7 + 0.35 * i, 0.17, 0.12, 0.19, 0.36, "Steel")
            strip(m, s, (1.13, -3.85, 0.19), (1.28, -1.89, 0.2), 0.083, "Paint")
            continue
        start = [0, -2.36, -2.92, -2.59, -3.12, -3.44][k]
        x = beam + 0.035
        w = [0, 0.25, 0.32, 0.4, 0.52, 0.33][k]
        sidebody(
            m,
            s,
            [
                (start, x - 0.16, 0.07, w * 0.6, 0.37),
                (start + 0.41, x, 0.1, w, 0.49),
                (1.07, x - 0.045, 0.11, w, 0.42),
                (end - 0.54, 0.55, 0.18, 0.194, 0.22),
            ],
            ["Paint", "Paint" if k in (3, 4) else "Steel", edge],
            cap="Intake",
        )
        strip(m, s, (x - 0.14, start - 0.015, 0.14), (x - 0.14, start - 0.015, 0.28), 0.076, "Glow")
        for i in range(k + 1):
            y = start + 0.61 + i * 0.38
            strip(
                m,
                s,
                (x - 0.024, y, 0.57),
                (x + w - 0.065, y + 0.18, 0.36),
                0.055,
                "Glow" if i == 0 else "Intake",
            )
        if k >= 2:
            strip(m, s, (x, 1.02, 0.475), (0.58, end - 0.54, 0.365), 0.064, "Glow")
            strip(m, s, (x - 0.015, start + 0.48, 0.53), (x - 0.04, 1.08, 0.48), 0.051, "Glow")
        if k == 4:
            for i in range(3):
                m.box(s * (1.12 - 0.13 * i), 1.38 + i * 0.65, 0.39, 0.78, 0.51, 0.51, "Trim")
                m.box(s * (1.12 - 0.13 * i), 1.38 + i * 0.65, 0.66, 0.42, 0.18, 0.07, "Paint")
        if k == 5:
            m.fin(0.51 * s, [(0.49, 0.47), (3.3, 1.58), (4.2, 1.46), (3.46, 0.32)], 0.18, "Paint", s * 0.31)
            strip(m, s, (1, 3.29, 1.58), (0.96, 4.19, 1.46), 0.065, "Glow")


def fan(m, x, y, z, r, n, lip="Paint"):
    m.drum(x, y, z, r, 0.16, lip, 12)
    m.drum(x, y - 0.092, z, r * 0.82, 0.095, "Intake", 12)
    m.drum(x, y - 0.152, z, r * 0.665, 0.062, "Glow", 10)
    for i in range(n):
        a = tau * i / n
        m.loft(
            [
                [
                    (x + r * u * cos(a + b), y + d, z + r * u * sin(a + b))
                    for u, b in [(0.12, 0), (0.66, 0.32), (0.67, 0.67), (0.15, 0.43)]
                ]
                for d in (-0.208, -0.174)
            ],
            "Steel",
        )
    m.drum(x, y - 0.23, z, r * 0.116, 0.22, "Pearl", 8, r * 0.234)


def engine(m, k):
    if k == 0:
        m.body(
            [(-6.14, 0.65, 0.65, 0), (-5.96, 0.98, 0.98, 0), (-5.68, 1.07, 1.07, 0), (-4.81, 1.02, 1.02, 0)],
            lambda i, j: ["Trim", "Paint", "Pearl"][i],
        )
        m.drum(0, -6.18, 0, 0.62, 0.16, "Intake")
        m.drum(0, -6.27, 0, 0.38, 0.09, "Glow")
        for i in range(3):
            a = tau * i / 3 + 0.21
            m.loft(
                [
                    [
                        (d * cos(a) - u * sin(a), -6.38 + y, d * sin(a) + u * cos(a))
                        for u, y in [(-w, 0), (0, -0.076), (w, 0), (0, 0.055)]
                    ]
                    for d, w in [(0.09, 0.08), (1.11, 0.232), (1.63, 0.151), (1.77, 0.066)]
                ],
                lambda i, j: "Signal" if i == 2 else "Steel",
            )
        m.drum(0, -6.53, 0, 0.132, 0.52, "Paint", 10, 0.417)
    elif k == 1:
        m.body(
            [(-6.36, 0.83, 0.72, 0), (-6.12, 1.12, 1, 0), (-5.3, 1.16, 1.07, 0), (-4.8, 1, 1, 0)],
            lambda i, j: ["Cloud", "Paint", "Steel"][i],
        )
        fan(m, 0, -6.37, 0, 0.83, 8)
    elif k == 2:
        m.body(
            [
                (-8.58, 0.025, 0.025, 0),
                (-7.03, 0.51, 0.46, 0),
                (-6.21, 0.86, 0.75, 0),
                (-5.86, 1.01, 0.92, 0),
                (-4.81, 1.04, 0.98, 0),
            ],
            lambda i, j: ["Steel", "Pearl", "Glow", "Paint"][i],
        )
        for s in SIDES:
            strip(m, s, (0.13, -8.19, 0), (0.96, -5.95, 0), 0.043, "Glow")
            m.plate([(s * 0.55, -6.62), (s * 1.35, -5.19), (s * 0.9, -5.13)], 0.02, 0.15, "Paint")
    elif k == 3:
        for s in SIDES:
            sidebody(
                m,
                s,
                [(-6.58, 0.72, 0, 0.71, 0.76), (-5.74, 0.65, 0, 0.8, 0.93), (-4.78, 0.41, 0, 0.64, 0.89)],
                ["Paint", "Steel"],
            )
            fan(m, 0.72 * s, -6.6, 0, 0.7, 7, "Pearl")
            strip(m, s, (0.74, -6.51, 0.71), (0.68, -5.71, 0.89), 0.065, "Glow")
    elif k == 4:
        m.body([(-5.98, 1.32, 1.04, 0), (-4.82, 1, 1, 0)], "Steel", n=8)
        for s in SIDES:
            for q in SIDES:
                x, z = s * 0.726, q * 0.598
                m.drum(x, -5.98, z, 0.617, 1.51, "Paint", 10, 0.56)
                m.drum(x, -6.48, z, 0.639, 0.13, "Trim", 10)
                fan(m, x, -6.74, z, 0.614, 5, "Steel")
    else:
        m.body(
            [(-7.72, 0.067, 0.117, 0), (-6.47, 0.65, 0.69, 0), (-5.33, 1.05, 0.94, 0), (-4.83, 1, 0.96, 0)],
            lambda i, j: "Glow" if j in (2, 8) else "Paint" if i == 0 else "Pearl",
        )
        for s in SIDES:
            sidebody(
                m,
                s,
                [
                    (-7.12, 1.21, 0.03, 0.13, 0.69),
                    (-6.41, 1.06, 0, 0.34, 0.86),
                    (-4.81, 0.76, 0.06, 0.36, 0.63),
                ],
                ["Paint", "Steel"],
                n=6,
                cap="Glow",
            )
            for j in range(3):
                z = (j - 1) * 0.33
                strip(m, s, (0.38, -6.45, z), (1.14, -6.99, z), 0.086, "Glow")
            m.plate(
                [(s * 0.4, -6.21), (s * 1.36, -7.42), (s * 1.53, -6.94), (s * 0.96, -5.31)],
                -0.43,
                0.085,
                "Paint",
            )


# Outboard foil stations: span, leading edge, trailing edge, camber center, thickness.
PLANS = [
    [
        (0, -2.14, 1.42, -0.3, 0.51),
        (5.4, -1.89, 1.15, -0.17, 0.37),
        (5.86, -1.86, 1.13, -0.15, 0.33),
        (6.64, -1.72, 0.97, -0.12, 0.28),
        (7.02, -1.24, 0.45, -0.08, 0.14),
    ],
    [
        (0, -2.67, 1.94, -0.3, 0.52),
        (3.2, -1.08, 1.75, -0.16, 0.41),
        (6.71, 1.34, 2.7, 0.16, 0.29),
        (7.15, 1.61, 2.82, 0.22, 0.21),
        (7.8, 2.05, 3.05, 0.34, 0.15),
    ],
    [
        (0, -3.14, 4.52, -0.3, 0.49),
        (2.28, -2.16, 4.7, -0.26, 0.43),
        (6.9, 1.76, 4.89, -0.14, 0.28),
        (7.21, 2.04, 4.9, -0.12, 0.26),
        (8.64, 3.28, 5.08, -0.09, 0.12),
    ],
    [
        (0, -1.67, 3.22, -0.3, 0.55),
        (2.73, -0.84, 3.45, -0.14, 0.42),
        (6.75, -2.52, 0.25, 0.16, 0.31),
        (7.28, -2.85, -0.15, 0.24, 0.25),
        (9.05, -4.32, -1.83, 0.48, 0.12),
    ],
    [
        (0, -2.68, 3.01, -0.3, 0.68),
        (3.45, -1.91, 3.29, -0.19, 0.6),
        (6.67, 0.52, 3.41, -0.09, 0.54),
        (7.35, 0.93, 3.42, -0.05, 0.46),
        (9.74, 2.14, 3.89, 0.02, 0.28),
    ],
    [
        (0, -2.66, 1.79, -0.3, 0.49),
        (3.28, -1.43, 1.62, -0.13, 0.37),
        (7.56, 1.74, 3.57, 0.18, 0.24),
        (7.95, 2.05, 3.71, 0.23, 0.22),
        (10.96, 5.26, 5.82, 0.83, 0.09),
    ],
]


def tail(m, k):
    if k in (0, 2):
        cap = 1.89 if k == 0 else 2.67
        y = 3.63 if k == 0 else 4.77
        m.fin(0, [(2.24, 0.13), (y, cap), (y + 0.89, cap), (y + 0.78, 0.17)], 0.21, "Paint")
        m.fin(0, [(y - 0.22, cap - 0.27), (y, cap), (y + 0.9, cap), (y + 0.91, cap - 0.27)], 0.24, "Glow")
    for s in SIDES:
        if k not in (0, 2):
            h = [0, 1.95, 0, 2.25, 2.51, 2.95][k]
            y = [0, 4.48, 0, 4.87, 4.23, 5.43][k]
            lean = [0, 0.58, 0, 0.39, 0.18, 0.64][k]
            m.fin(
                0.51 * s, [(2.35, 0.14), (y, h), (y + 1.06, h - 0.12), (4.59, 0.18)], 0.235, "Paint", s * lean
            )
            m.fin(
                0.51 * s,
                [(y - 0.32, h - 0.32), (y, h), (y + 1.06, h - 0.12), (y + 0.96, h - 0.37)],
                0.25,
                "Glow",
                s * lean,
            )
        if k != 2:
            reach = [2.92, 3.24, 0, 3.4, 4.14, 4.81][k]
            tip = [3.03, 4.41, 0, 3.93, 4.36, 5.97][k]
            m.foil(
                s,
                [(0, 2.64, 4.26, 0.18, 0.227), (reach, tip, tip + 1.19, 0.28 + k * 0.05, 0.102)],
                ["Pearl" if k in (0, 5) else "Paint"],
                "Glow" if k > 2 else "Steel",
            )


def wings(m, k):
    tail(m, k)
    for s in SIDES:
        if k == 3:
            m.foil(s, [(0, -4.04, -2.38, 0.35, 0.21), (3.31, -3.17, -2.82, 0.49, 0.13)], ["Paint"], "Glow")
        plan = PLANS[k]
        m.foil(
            s,
            plan,
            ["Paint", "Paint" if k else "Pearl", "Glow" if k >= 2 else "Cloud", "Paint"],
            "Glow" if k > 1 else "Steel",
        )
        x, f, b, h, _ = plan[-1]
        if k == 0:
            m.plate(
                [(s * 3.1, -0.82), (s * 4.68, -0.82), (s * 4.68, -0.52), (s * 3.1, -0.52)],
                0.021,
                0.064,
                "Paint",
            )
        elif k in (1, 3, 5):
            m.fin(
                s * (x - 0.12),
                [(f, h), (b - 0.18, h + 0.79), (b + 0.35, h + 0.93), (b, h - 0.01)],
                0.17,
                "Paint",
                0.16 * s,
            )
            strip(m, s, (x - 0.12, f, h), (x + 0.012, b - 0.18, h + 0.79), 0.061, "Glow")
        if k >= 2:
            for j in (1, 2, 3) if k >= 4 else (2,):

                def spot(row, frac):
                    u, a, b, z, t = row
                    return (u, a + (b - a) * frac, z + t * (0.55 - (frac - 0.17) * 0.24))

                frac = 0.28 if j % 2 else 0.65
                strip(m, s, spot(plan[j], frac), spot(plan[j + 1], frac), 0.047, "Glow" if j % 2 else "Pearl")
        if k == 2:
            for i in range(3):
                m.plate(
                    [(s * 2.7, 1.39 + i * 0.46), (s * 4.92, 2.15 + i * 0.46), (s * 3.11, 1.97 + i * 0.46)],
                    -0.032,
                    0.065,
                    "Steel",
                )
        if k == 3:
            m.foil(s, [(1.5, 1.22, 2.85, -0.23, 0.31), (4.9, 2.68, 3.57, -0.11, 0.16)], ["Steel"], "Glow")
        if k == 4:
            for x, y in [(4.73, -0.57), (8.48, 1.48)]:
                m.body(
                    [
                        (y - 1.62, 0.06, 0.06, -0.22),
                        (y - 0.92, 0.365, 0.325, -0.21),
                        (y + 1.91, 0.37, 0.31, -0.18),
                        (y + 2.61, 0.3, 0.28, -0.15),
                    ],
                    lambda i, j: ["Pearl", "Steel", "Paint"][i],
                    s * x,
                    8,
                )
                m.drum(s * x, y + 2.65, -0.15, 0.255, 0.19, "Glow", 8)
        if k == 5:
            m.foil(
                s,
                [
                    (0.85, 0.85, 3.23, -0.33, 0.33),
                    (4.5, 2.19, 3.92, -0.13, 0.23),
                    (8.97, 5.26, 5.54, 0.12, 0.1),
                ],
                ["Steel", "Pearl"],
                "Glow",
            )
            m.foil(
                s,
                [
                    (1.1, -1.83, -0.43, -0.21, 0.29),
                    (5.15, -1.98, -1.44, 0.22, 0.13),
                    (7.48, -2.88, -2.75, 0.65, 0.089),
                ],
                ["Paint", "Steel"],
                "Glow",
            )
            m.rod((s * 1.73, 4.71, 1.91), (s * 2, 5.52, 2.22), 0.086, "Glow", 6)
    if k == 5:
        m.box(0, 5.6, 2.23, 4.36, 0.63, 0.112, "Steel")


def tank(m, k):
    m.box(0, 0.5, -1.13, 0.75, 1.7, 0.68, "Steel")
    count = 2 if k in (3, 4) else 1
    w = [0.54, 0.5, 0.61, 0.41, 0.492, 0.59][k]
    front = [-1.03, -1.36, -1.84, -1.25, -1.72, -2.23][k]
    back = [2, 2.67, 3.47, 3.19, 2.77, 3.76][k]
    for i in range(count):
        x = (i - (count - 1) / 2) * w * 2.04
        r = w * (0.47 if k in (0, 4) else 0.13)
        m.body(
            [
                (front, r, r, -1.55),
                (front + 0.66, w, w, -1.55),
                (front + 0.84, w, w, -1.55),
                (back - 0.94, w, w, -1.55),
                (back, 0.118, 0.123, -1.43),
            ],
            lambda i, j: ["Pearl", "Glow", "Paint", "Steel"][i],
            x,
            [10, 8, 6, 8, 10, 6][k],
        )
        if k >= 2:
            for s in SIDES:
                m.plate(
                    [(x, back - 1.28), (x + s * w * 1.82, back + 0.12), (x, back - 0.08)],
                    -1.51,
                    0.114,
                    "Glow" if k > 3 else "Paint",
                )
    if k in (1, 5):
        m.fin(0, [(0.97, -1.71), (back - 0.92, -2.21), (back, -2.31), (back - 0.23, -1.49)], 0.16, "Glow")


def weapon(m, k):
    for s in SIDES:
        x = [1.49, 1.67, 1.72, 1.86, 2.14, 2.02][k] * s
        m.rod((-0.11 * s, -3.5, -0.6), (x, -3.41, -0.75), 0.19, "Steel")
        z = -0.76
        w = [0.27, 0.33, 0.33, 0.42, 0.49, 0.35][k]
        m.body(
            [
                (-4.33, w * 0.62, w * 0.62, z),
                (-4.07, w, w, z),
                (-2.78, w, w, z),
                (-2.48, w * 0.52, w * 0.52, z),
            ],
            lambda i, j: ["Steel", "Paint", "Glow"][i],
            x,
            8,
        )
        if k in (0, 1):
            for i in range(1 + k):
                u = x + (0.32 * i - 0.16 * k)
                m.drum(u, -4.48, z, 0.148, 1.37, "Steel", 8)
                m.drum(u, -5.17, z, 0.153, 0.143, "Glow", 8)
        elif k == 4:
            m.box(x, -3.32, -0.37, 0.41, 2.13, 0.22, "Steel")
            m.body(
                [
                    (-6.51, 0.036, 0.036, z),
                    (-5.84, 0.298, 0.298, z),
                    (-5.57, 0.317, 0.317, z),
                    (-4.13, 0.31, 0.31, z),
                ],
                lambda i, j: ["Signal", "Glow", "Pearl"][i],
                x,
                8,
            )
            m.plate([(x, -4.29), (x + 0.62, -3.56), (x - 0.62, -3.56)], z, 0.15, "Paint")
        else:
            end = [0, 0, -6.14, -5.62, 0, -6.93][k]
            m.drum(x, (end - 4) / 2, z, 0.138, -4 - end, "Glow", 8, 0.235)
            for q in SIDES:
                sidebody(
                    m,
                    1,
                    [
                        (end - 0.14, x + q * 0.196, z, 0.039, 0.079),
                        (-4.71, x + q * 0.3, z, 0.103, 0.17),
                        (-3.82, x + q * 0.255, z, 0.115, 0.232),
                    ],
                    ["Paint", "Steel"],
                    6,
                )
            if k in (3, 5):
                m.fin(x, [(-4.58, -0.59), (-3.04, -0.19), (-2.41, -0.23), (-3.31, -0.58)], 0.16, "Glow")


def build_slot(slot, tier):
    m = Mesh("Paint")
    if tier in SUPER:
        from celestial import sculpt

        sculpt(m, slot, tier)
    else:
        k = BASE.index(tier)
        {"Hull": hull, "Engine": engine, "Wings": wings, "FuelTank": tank, "Weapon": weapon}[slot](m, k)
    obj = m.finish(slot)
    tint(obj, TIERS[tier])
    return obj
