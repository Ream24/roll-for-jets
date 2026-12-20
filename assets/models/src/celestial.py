"""Seven special aircraft. Dimensions are hull-local studs, nose toward Blender -Y."""

import itertools
from math import cos, sin, tau

from mathutils import Vector
from players import SIDES
from rarity import SUPER, sidebody, strip
from shapes import canopy

SKIN = ["Moss", "Chrome", "Void", "Cloud", "StarPanel", "Crystal", "Void"]
RIM = ["Fuchsia", "Sky", "Violet", "Gold", "Ice", "Cloud", "Cloud"]
SPECTRUM = ["Scarlet", "Signal", "Lemon", "Mint", "Sky", "Violet", "Fuchsia"]


def loop(m, path, width, key, steps=36, sides=6):
    """Sweep a single closed tube with a periodic frame around a continuous path."""
    points = [Vector(path(i * tau / steps)) for i in range(steps)]
    base = len(m.verts)
    for i, p in enumerate(points):
        tangent = (points[(i + 1) % steps] - points[i - 1]).normalized()
        axis = Vector((0, 1, 0) if key != "FloatLight" else (0, 0, 1))
        u = tangent.cross(axis).normalized() * width
        v = tangent.cross(u)
        for j in range(sides):
            a = tau * j / sides
            m.verts.append(p + u * cos(a) + v * sin(a))
    for i in range(steps):
        for j in range(sides):
            a = base + i * sides
            b = base + ((i + 1) % steps) * sides
            k = (j + 1) % sides
            m.face(
                (a + j, b + j, b + k, a + k), f"LoopInfinite{i // 3 + 1:02}" if key == "FloatLight" else key
            )


def orb(m, x, y, z, r, color, n=8):
    m.body(
        [
            (y + t * r, w * r, w * r, z)
            for t, w in [(-0.98, 0.16), (-0.66, 0.77), (0, 1), (0.66, 0.77), (0.98, 0.16)]
        ],
        color,
        x,
        n,
    )


def shard(m, s, a, b, width, color):
    """A tapered, diamond-section lance with a distinct central ridge."""
    x, y, z = a
    dx, dy, dz = Vector(b) - Vector(a)
    direction = Vector((dx, dy, 0)).normalized()
    u = Vector((-direction.y, direction.x, 0)) * width
    v = Vector((0, 0, 0.58 * width))
    rings = []
    for t, r in [(0, 0.38), (0.23, 1), (0.76, 0.49), (1, 0.024)]:
        center = Vector((x + dx * t, y + dy * t, z + dz * t))
        rings.append([(s * p.x, p.y, p.z) for p in (center + r * w for w in [u, v, -u, -v])])
    m.loft(rings, color)


def hull(m, k, *, ornaments=True):
    skin, edge = SKIN[k], RIM[k]
    w = [1.67, 1.58, 1.84, 1.61, 1.85, 1.47, 1.89][k]
    end = [6.5, 6.1, 5.73, 6.87, 7.17, 7.78, 8.35][k]
    h = [1.17, 0.92, 1.22, 1.09, 1.04, 1.29, 0.98][k]
    n = [14, 8, 7, 12, 10, 6, 8][k]

    def panel(i, j):
        if j in (0, n // 2 - 1):
            return "Paint" if i < 4 else edge
        if k == 1 and i in (0, 5):
            return "Steel"
        return skin

    m.body(
        [
            (-5, 1.05, 1, 0),
            (-4.06, 1.23, 1.07, 0),
            (-1.75, w, h, 0),
            (0.38, w * 0.98, h, -0.02),
            (2.31, w * 0.84, 0.88, 0.06),
            (4.07, 0.95, 0.67, 0.15),
            (end - 0.2, 0.37, 0.31, 0.39),
            (end, 0.081, 0.083, 0.46),
        ],
        panel,
        n=n,
    )
    canopy(m, [-1.42, -1.89, -1.55, -1.3, -1.71, -1.62, -1.96][k], h * 0.88, 0.87, 3.94, 0.76)
    if k == 5:
        m.body(
            [(-4.84, 0.5, 0.5, 0), (-1, 0.82, 0.77, 0), (2, 0.72, 0.7, 0), (7.52, 0.11, 0.11, 0.46)],
            "Ice",
            n=8,
        )
    for s in SIDES:
        sidebody(
            m,
            s,
            [
                (-4.32, 0.93, 0.1, 0.19, 0.2),
                (-2.87, w - 0.16, 0.19, 0.48, 0.65),
                (-0.17, w + 0.06, 0.22, 0.52, 0.65),
                (2.87, w * 0.66, 0.23, 0.39, 0.45),
                (end - 0.47, 0.39, 0.38, 0.095, 0.15),
            ],
            [edge, skin, "Paint" if k != 6 else "Cloud", skin],
            n=7,
        )
        strip(m, s, (w - 0.18, -2.87, 0.83), (w + 0.06, -0.17, 0.85), 0.084, "Glow")
        strip(m, s, (w + 0.06, -0.17, 0.85), (w * 0.66, 2.87, 0.66), 0.078, "Glow")
        if not ornaments:
            continue
        if k == 0:
            for j in range(4):
                shard(
                    m,
                    s,
                    (1.47, -2 + j * 0.96, 0.49),
                    (2.99 - j * 0.23, 0.66 + j * 1.1, 1.03 + j * 0.31),
                    0.48 - j * 0.049,
                    ["Paint", "Fuchsia"][j % 2],
                )
            for j in range(4):
                orb(m, s * (1.97 - j * 0.035), -0.24 - j * 0.53, 0.46, 0.156, "Glow", 6)
        elif k == 1:
            for j, c in enumerate(SPECTRUM):
                start = -2.69 + 0.38 * j
                strip(m, s, (1.43 + j * 0.028, start, 0.8), (1.96 + j * 0.029, start + 0.23, 0.38), 0.117, c)
            shard(m, s, (0.39, 1, 0.41), (2.75, 6.13, 1.86), 0.6, "Chrome")
        elif k == 2:
            for j in range(3):
                shard(
                    m,
                    s,
                    (1.58 - 0.18 * j, -1.32 + 1.52 * j, 0.51),
                    (2.84 - 0.5 * j, 0.42 + 2.01 * j, 2.07 + j * 0.42),
                    0.59,
                    "Void",
                )
                strip(
                    m,
                    s,
                    (1.58 - 0.18 * j, -1.32 + 1.52 * j, 0.54),
                    (2.84 - 0.5 * j, 0.42 + 2.01 * j, 2.08 + j * 0.42),
                    0.11,
                    "Glow",
                )
            m.fin(s * 0.38, [(0.62, 0.39), (3.23, 2.86), (4.22, 2.03), (3.66, 0.12)], 0.42, "Void", s * 0.22)
        elif k == 3:
            for j in range(4):
                shard(
                    m,
                    s,
                    (0.58, 1.26 + j * 0.53, 0.43),
                    (2.84 - j * 0.6, 3.86 + j * 0.89, 1.04 + j * 0.65),
                    0.42,
                    "Gold",
                )
            m.fin(s * 0.44, [(0.49, 0.62), (4.88, 3.06), (4.36, 0.71), (3.39, 0.31)], 0.31, "Cloud", s * 0.28)
        elif k == 4:
            for j in range(5):
                orb(m, s * (1.54 + 0.05 * j), -2.67 + 0.55 * j, 0.83, 0.14 if j % 2 else 0.18, "Ice", 5)
            shard(m, s, (1, 0.71, 0.32), (3.12, 6.94, 1.14), 0.71, "StarPanel")
            shard(m, s, (0.35, 1.67, 0.61), (1.23, 7.25, 2.89), 0.49, "Paint")
        elif k == 5:
            for j in range(5):
                a = (1.34 - j * 0.18, -1.7 + j * 0.99, 0.47)
                b = (2.91 - j * 0.54, 1.7 + 1.59 * j, 1.72 + j * 0.58)
                shard(m, s, a, b, 0.75, "Crystal")
                strip(m, s, a, b, 0.092, "Glow")
        else:
            for j in range(3):
                a = (1.12, -2.94 + j * 0.87, 0.31)
                b = (2.95 - j * 0.38, 1.06 + j * 0.6, 1.29 + 0.37 * j)
                shard(m, s, a, b, 0.62, "Cloud" if j % 2 else "Void")
                strip(m, s, a, b, 0.104, "Glow")
            shard(m, s, (0.74, 0.61, 0.41), (0.68, 8.32, 1.52), 0.49, "Cloud")
            shard(m, s, (0.81, 1.12, 0.37), (2.12, 7.48, 1.69), 0.59, "Void")
    if ornaments and k in (3, 4, 6):
        shard(m, 1, (0, 0.27, 0.54), (0, end, 0.95 if k == 6 else 2.62), 0.56, "Gold" if k == 3 else "Glow")


def engine(m, k):
    skin, edge = SKIN[k], RIM[k]
    collar = [1.15, 1.18, 1.32, 1.24, 1.36, 1.3, 1.39][k]
    start = [-6.49, -6.83, -5.82, -6.81, -6.7, -6.41, -6.69][k]
    m.body(
        [
            (start, collar * 0.72, collar * 0.72, 0),
            (start + 0.21, collar, collar, 0),
            (start + 0.41, collar, collar, 0),
            (-5.09, 1.11, 1.11, 0),
            (-4.8, 0.93, 0.91, 0),
        ],
        lambda i, j: [edge, "Glow", skin, "Paint"][i],
        n=[14, 8, 7, 12, 16, 6, 8][k],
        caps="Intake",
    )
    m.drum(0, start, 0, 0.71, 0.19, "Paint", 12)
    m.drum(0, start - 0.09, 0, 0.61, 0.14, "Intake", 12)
    if k == 2:
        orb(m, 0, -7.21, 0, 0.831, "FloatCore", 12)
    else:
        m.drum(0, start - 0.156, 0, 0.51, 0.1, "Glow", 12)
        m.drum(0, start - 0.34, 0, 0.11, 0.49, edge, 8, 0.35)
    if k == 0:
        loop(
            m,
            lambda a: (
                (1.56 + 0.21 * cos(3 * a)) * cos(a),
                -8.88 + 0.16 * sin(3 * a),
                (1.56 + 0.21 * cos(3 * a)) * sin(a),
            ),
            0.093,
            "FloatJade",
        )
    if k == 1:
        loop(m, lambda a: (1.85 * cos(a), -8.93 + 0.36 * sin(a), 1.85 * sin(a)), 0.14, "FloatChrome", 8, 5)
    if k == 3:
        loop(m, lambda a: (1.89 * cos(a), -8.94, 1.89 * sin(a)), 0.146, "FloatGold", 44)
    if k == 4:
        loop(
            m,
            lambda a: (2.28 * cos(a), -9.18 + 0.45 * sin(a), 1.81 * sin(a) + 0.72 * cos(a)),
            0.092,
            "FloatOrbit",
            48,
        )
    if k == 5:
        loop(m, lambda a: (1.94 * cos(a), -9.17 + 0.46 * cos(2 * a), 1.94 * sin(a)), 0.106, "FloatPrism", 12)
    if k == 6:
        loop(m, lambda a: (2.24 * cos(a), -9.16 + 0.34 * sin(4 * a), 2.24 * sin(a)), 0.11, "FloatEclipse", 48)
    # Each intake sits behind its own moving detail.
    if k == 1:
        m.drum(0, -7.42, 0, 0.07, 1.34, "Chrome", 7, 0.51)
    elif k == 3:
        for s in SIDES:
            shard(m, s, (0.54, -5.47, 0.34), (1.67, -6.62, 1.08), 0.39, "Cloud")
            shard(m, s, (0.54, -5.47, 0.34), (1.31, -6.41, 1.53), 0.31, "Gold")
    elif k == 4:
        orb(m, 0, -7.36, 0, 0.49, "StarPanel")
        m.drum(0, -7.45, 0, 0.501, 0.13, "Ice", 12)
    elif k == 6:
        m.body(
            [(-9.78, 0.04, 0.04, 0), (-8.14, 0.47, 0.47, 0), (-7.93, 0.48, 0.48, 0), (-6.79, 0.31, 0.31, 0)],
            lambda i, j: ["Cloud", "Glow", "Void"][i],
            n=6,
        )
    for j in range([6, 7, 5, 10, 8, 9, 8][k]):
        a = tau * j / [6, 7, 5, 10, 8, 9, 8][k]
        r = [1.59, 1.35, 1.8, 1.38, 1.19, 1.48, 1.76][k]
        y = [-7.62, -7.82, -6.63, -7.68, -7.93, -8.79, -9.41][k] + (j % 2) * 0.49
        p = (cos(a), -5.31, sin(a))
        q = (r * cos(a + 0.19), y, r * sin(a + 0.19))
        c = SPECTRUM[j] if k == 1 else (skin if j % 2 else edge)
        shard(m, 1, p, q, 0.36 if k != 2 else 0.53, c)
        if k >= 2:
            strip(m, 1, p, q, 0.058, "Glow")


def blade(m, s, plan, skin, edge="Glow", lit=True):
    """Skin the foil, then inlay a light along its ridge."""
    m.foil(s, plan, [skin] * (len(plan) - 1), edge)
    ridge = [(x, y + 0.17 * (back - y), z + 0.53 * t) for x, y, back, z, t in plan]
    if lit:
        for a, b in itertools.pairwise(ridge):
            strip(m, s, a, b, 0.065, edge)


def chain(m, s, a, b, key, n, r=0.105):
    a, b = Vector(a), Vector(b)
    for i in range(n):
        strip(m, s, a.lerp(b, i / n), a.lerp(b, (i + 1) / n), r, f"{key}{i + 1:02}")


def side(s):
    return "Left" if s < 0 else "Right"


def exotic(m, s):
    blade(
        m,
        s,
        [
            (0, -2.16, 3.8, -0.25, 0.68),
            (3.1, -2.67, 3.82, -0.21, 0.68),
            (5, -2.51, 2.7, 0.03, 0.62),
            (7.12, -1.84, 1.34, 0.28, 0.46),
            (9, -0.51, 1.6, 0.47, 0.42),
            (10.16, 0.83, 2.11, 0.57, 0.3),
            (11.08, 2.49, 3.31, 0.91, 0.26),
            (11.5, 4.36, 4.51, 1.73, 0.11),
        ],
        "Paint",
        "Fuchsia",
    )
    for j in range(4):
        x = 3.82 + 1.47 * j
        a = (x, -0.21, 0.94 + 0.15 * j)
        b = (x + 1.52, 7.77 - 0.78 * j, 2.38 + 0.08 * j)
        shard(m, s, a, b, 0.85, f"Spine{side(s)}{j + 1:02}")
        tip = Vector(a).lerp(Vector(b), 0.85)
        shard(m, s, tip, (b[0] + 0.12, b[1] + 0.62, b[2] + 0.23), 0.24, f"Thorn{side(s)}{j + 1:02}")
    strip(m, s, (1.98, -1.62, 0.21), (3.84, -1.62, 0.31), 0.109, "Glow")
    chain(m, s, (3.84, -1.62, 0.31), (8.64, 0.52, 0.79), "FinJade" + side(s), 7)
    for j in range(3):
        orb(m, s * (4.22 + j * 1.52), -0.46 + 0.22 * j, 0.32 + 0.14 * j, 0.21, "Fuchsia", 6)


def chromatic(m, s):
    blade(
        m,
        s,
        [
            (0, -3.69, 3.67, -0.29, 0.62),
            (4.5, -1.63, 2.66, -0.16, 0.49),
            (8.62, 0.45, 2.96, 0.14, 0.42),
            (12.48, 2.49, 3.47, 0.65, 0.16),
        ],
        "Chrome",
    )
    blade(
        m,
        s,
        [(0, 1.21, 4.19, -0.12, 0.51), (4.59, 2.37, 5.04, 0.21, 0.33), (9.83, 6.41, 6.63, 1.33, 0.16)],
        "Paint",
        "Chrome",
    )
    for j, c in enumerate(SPECTRUM):
        x = 2.98 + j * 1.26
        y = -3.49 + x * 0.492
        z = 0.28 + j * 0.083
        chain(m, s, (x, y - 0.23, z), (x + 1.94, 4.24 + 0.32 * j, z + 1.01), "Band" + c, 4, 0.162)
        if j % 2 == 1:
            shard(
                m,
                s,
                (x - 0.43, y + 0.81, z + 1.59),
                (x + 2.64, 6.03 + 0.21 * j, z + 2.81),
                0.56,
                f"Vane{side(s)}{j // 2 + 1:02}",
            )
    shard(m, s, (0.6, -2.72, -0.16), (6.37, -4.78, 0.67), 0.65, "Chrome")


def dark_matter(m, s):
    blade(
        m,
        s,
        [
            (0, -2.91, 4.25, -0.28, 0.72),
            (4.4, -1.67, 4.06, -0.21, 0.66),
            (8.64, -3.94, 1.77, 0.24, 0.52),
            (11.5, -5.78, -1.61, 0.62, 0.48),
            (13.14, -6.61, -6.24, 2.31, 0.19),
        ],
        "Void",
    )
    for j in range(5):
        x = 2.27 + j * 1.89
        y = 2.3 - 0.26 * j - max(0, j - 2) * 1.47
        z = -0.17 + j * 0.18
        shard(m, s, (x - 1.21, y - 1.64, z - 0.16), (x + 1.31, 7.36 - 0.89 * j, z + 1.37), 1.18, "Void")
        shard(m, s, (x - 0.81, y - 1.68, z - 0.13), (x + 1.15, 6.96 - 0.89 * j, z + 1.23), 0.53, "Paint")
        crack = [
            (x - 0.52, y - 2.23, z + 0.18),
            (x + 0.49, y - 0.71, z + 0.35),
            (x + 0.17, y + 0.12, z + 0.47),
            (x + 1.31, 7.36 - 0.89 * j, z + 1.35),
        ]
        for a, b in itertools.pairwise(crack):
            strip(m, s, a, b, 0.121, f"Rift{side(s)}{j + 1:02}")
        shard(
            m,
            s,
            (4.34 + j * 1.47, -1.65 - j * 0.47, 1.24 + 0.23 * j),
            (5.76 + j * 1.91, -8.44 + j * 0.42, 2.26 + 0.4 * j),
            0.65,
            f"Claw{side(s)}{j + 1:02}",
        )
    blade(
        m,
        s,
        [(0.21, -0.19, 3.71, -0.25, 0.69), (2.87, 0.81, 4.64, 0.42, 0.53), (4.61, 8.48, 8.74, 2.31, 0.21)],
        "Void",
        "Violet",
    )


def godly(m, s):
    blade(
        m,
        s,
        [
            (0, -2.84, 3.76, -0.28, 0.78),
            (3.71, -2.11, 4.47, -0.15, 0.66),
            (7.88, -1.93, 2.87, 0.42, 0.54),
            (11.61, -2.92, -0.59, 0.77, 0.41),
            (13.96, -4.91, -4.71, 2.13, 0.13),
        ],
        "Gold",
    )
    for j in range(9):
        x = 4.18 + 0.86 * j
        y = 2.8 - 0.5 * j
        z = 1.48 + 0.083 * j
        tip = 4.62 + 1.98 * j - 0.091 * j * j
        back = 9.16 - 0.76 * j - 0.06 * j * j
        shard(m, s, (x, y, z), (tip, back, 3.54 - 0.09 * j), 0.83, f"Feather{side(s)}{j + 1:02}")
    chain(m, s, (3.71, -2.16, 0.11), (7.88, -1.98, 0.65), "Edge" + side(s), 5, 0.136)
    for j in range(5):
        a = Vector((7.88, -1.98, 0.65))
        b = Vector((11.61, -2.97, 0.94))
        strip(m, s, a.lerp(b, j / 5), a.lerp(b, (j + 1) / 5), 0.136, f"Edge{side(s)}{j + 6:02}")
    for j in range(3):
        shard(
            m,
            s,
            (1.08, -1.74 + j * 0.88, -0.18),
            (6.28 - j * 0.87, -3.29 + j * 0.37, 0.82 + j * 0.12),
            0.51,
            "Paint",
        )


def astral(m, s):
    blade(
        m,
        s,
        [
            (0, -4.11, 4.66, -0.26, 0.68),
            (3.8, -2.46, 4.13, -0.09, 0.61),
            (7.86, -1.49, 5.94, 0.04, 0.57),
            (10.66, -1.71, 5.31, 0.26, 0.49),
            (14.79, 2.43, 2.52, 1.02, 0.16),
        ],
        "StarPanel",
    )
    blade(
        m,
        s,
        [(0.5, -0.36, 3.37, -0.14, 0.42), (4.66, -2.47, 2.87, 0.13, 0.61), (7.96, -6.49, -5.96, 1.74, 0.19)],
        "Paint",
        "Ice",
    )
    blade(
        m,
        s,
        [(1.34, 1.08, 3.72, -0.21, 0.52), (5.47, 3.62, 6.82, 0.31, 0.52), (8.43, 8.74, 9.13, 1.78, 0.14)],
        "StarPanel",
    )
    stars = [
        (2.46, 2.47, 0.21),
        (4.21, 0.16, 0.53),
        (6.45, 2.13, 0.43),
        (8.84, 0.13, 0.51),
        (10.49, 1.26, 0.61),
        (9.7, 3.77, 0.48),
        (6.45, 2.13, 0.43),
    ]
    for i, (a, b) in enumerate(itertools.pairwise(stars)):
        strip(m, s, a, b, 0.113, f"Trace{side(s)}{i + 1:02}")
        x, y, z = a
        tag = f"Star{side(s)}{i + 1:02}"
        orb(m, x * s, y, z, 0.27 if i % 2 else 0.21, tag, 5)
        for q in SIDES:
            shard(m, s, a, (x + 0.1, y + q * 0.76, z + 0.05), 0.13, tag)
    for j in range(6):
        x = 3.1 + (j * 4.12) % 8.5
        y = -0.84 + (j * 1.42) % 4.53
        z = 0.34 + 0.042 * (x - 3) + max(0, x - 9) * 0.053
        m.rod((s * x, y, z - 0.43), (s * x, y, z), 0.107, f"Star{side(s)}{j + 7:02}", 5)


def ethereal(m, s):
    blade(
        m,
        s,
        [
            (0, -2.67, 3.41, -0.24, 0.79),
            (4.61, -1.61, 3.15, -0.04, 0.58),
            (9.63, -3.1, 0.94, 0.13, 0.41),
            (14.84, -5.82, -5.49, 2.03, 0.15),
        ],
        "Crystal",
    )
    for j, c in enumerate("ABCDE"):
        a = (9.44 - j * 1.38, -1.36 + 0.56 * j, 1.71)
        b = (14.96 - 0.55 * j * j, -3.47 + 3.06 * j, 3.16 + 0.31 * j)
        shard(m, s, a, b, 0.85, "Spire" + side(s) + c)
        chain(m, s, Vector(a).lerp(Vector(b), 0.08), Vector(a).lerp(Vector(b), 0.829), "Beam" + c, 5, 0.093)
        shard(m, s, (a[0], a[1], a[2] - 1.43), (b[0] - 0.58, b[1] - 0.37, b[2] - 1.41), 0.44, "Paint")
    for j in range(3):
        x = 14.75 - 0.42 * j
        sidebody(
            m,
            s,
            [
                (-4.83 + 1.24 * j, x, 2.05, 0.14, 0.21),
                (-2.39 + j, x + 0.95, 1.97, 0.21, 0.23),
                (0.88 + j, x + 0.77, 1.8, 0.14, 0.15),
                (4.94 + j, x + 0.13, 1.79, 0.039, 0.037),
            ],
            [f"Wisp{side(s)}{j + 1:02}"] * 3,
            6,
        )


def infinite(m, s):
    blade(
        m,
        s,
        [
            (0, -4.15, 4.52, -0.31, 0.73),
            (4.36, -2.42, 4.36, -0.17, 0.71),
            (8.55, -2.73, 3.06, 0.08, 0.54),
            (12.52, -4.32, 0.37, 0.31, 0.49),
            (15.94, -7.11, -6.95, 1.81, 0.13),
        ],
        "Void",
    )
    for j in range(4):
        x = 1.2 + j * 2.52
        a = (x, -0.34, 0.07)
        b = (5.23 + 3.46 * j, -7.73 + 0.97 * j, 0.82 + 0.41 * j)
        shard(m, s, a, b, 1.33, "Cloud" if j % 2 else "Void")
        chain(m, s, (x, -0.34, 0.66), (b[0], b[1], b[2] + 0.14), "Seam" + "ABCD"[j], 3, 0.189)
        shard(m, s, (x + 0.52, -0.92, 0.17), (b[0] + 0.39, b[1] + 1, b[2] + 0.18), 0.45, "Void")
        blade(
            m,
            s,
            [
                (x, -1.16, 2.84, -0.16, 0.49),
                (x + 2.08, 1.19, 4.16, 0.37, 0.62),
                (x + 4.57, 8.65 - 0.82 * j, 8.98 - 0.82 * j, 1.74 + 0.37 * j, 0.11),
            ],
            "Void" if j % 2 else "Paint",
        )
    shard(m, s, (0.58, 1.22, -0.13), (3.22, 8.62, 2.19), 0.93, "Void")
    shard(m, s, (0.58, 1.22, -0.07), (3.22, 8.62, 2.24), 0.32, "Glow")


def wings(m, k):
    for s in SIDES:
        [exotic, chromatic, dark_matter, godly, astral, ethereal, infinite][k](m, s)
    if k == 6:
        # The two branches cross at different heights over the aircraft spine.
        loop(
            m,
            lambda a: (12.34 * sin(a), 1.84 + 4.2 * sin(2 * a), 3.12 + 1.1 * cos(a) ** 2 + 0.52 * cos(a)),
            0.247,
            "FloatLight",
            96,
            5,
        )


def tank(m, k):
    skin, edge = SKIN[k], RIM[k]
    front = [-1.82, -2.13, -2.51, -2.32, -2.97, -2.71, -3.22][k]
    back = [3.78, 4.27, 3.54, 4.56, 4.88, 5.47, 6.11][k]
    w = [0.81, 0.89, 1.08, 0.88, 0.84, 0.97, 1.16][k]
    m.box(0, 0.52, -1.03, 1.09, 2.38, 0.83, "Paint")
    m.body(
        [
            (front, 0.11, 0.11, -1.51),
            (front + 0.86, w, 0.65, -1.62),
            (-0.19, w, 0.76, -1.64),
            (0.07, w, 0.76, -1.64),
            (back - 1.14, w * 0.59, 0.49, -1.59),
            (back, 0.092, 0.13, -1.57),
        ],
        lambda i, j: [edge, skin, "Glow", "Paint" if k == 0 else skin, edge][i],
        n=[12, 8, 7, 10, 14, 6, 8][k],
    )
    if k == 4:
        for i in range(3):
            m.drum(0, 0.94 + i * 0.43, -1.66, 0.77 - i * 0.03, 0.119, "Ice", 12)
    if k == 5:
        m.drum(0, 0.07, -1.69, 0.34, 4.23, "Ice")
    for s in SIDES:
        for j in range([3, 1, 3, 4, 2, 5, 3][k]):
            y = front + 0.91 + j * 0.72
            a = (w * 0.64, y, -1.65)
            b = (1.68 - 0.19 * j, back - 0.28 * j, -1.16 - 0.37 * j)
            shard(m, s, a, b, 0.37, SPECTRUM[j] if k == 1 else (skin if j % 2 else edge))
            strip(m, s, a, b, 0.076, "Glow")
        if k == 1:
            for j, c in enumerate(SPECTRUM):
                m.rod((0.47 * s, 0.31 * j - 1.23, -2.21), (s * 0.82, 0.31 * j - 0.98, -1.72), 0.102, c, 5)
        if k == 6:
            shard(m, s, (0.49, -1.71, -1.68), (1.72, 4.82, -2.82), 0.43, "Cloud")
            strip(m, s, (0.49, -1.71, -1.68), (1.72, 4.82, -2.82), 0.118, "Glow")


def weapon(m, k):
    skin, edge = SKIN[k], RIM[k]
    x = [1.93, 2.09, 2.38, 2.24, 2.33, 2.64, 2.57][k]
    front = [-6.64, -7.21, -7.54, -7.36, -7.94, -8.07, -8.48][k]
    for s in SIDES:
        strip(m, s, (0, -3.5, -0.6), (x, -3.45, -0.78), 0.203, edge)
        sidebody(
            m,
            s,
            [
                (-5.09, x, -0.78, 0.27, 0.25),
                (-4.64, x, -0.78, 0.52, 0.49),
                (-4.38, x, -0.78, 0.54, 0.49),
                (-2.87, x, -0.78, 0.45, 0.39),
                (-2.32, x, -0.76, 0.17, 0.13),
            ],
            ["Paint", "Glow", skin, edge],
            n=[10, 8, 7, 12, 10, 6, 8][k],
        )
        strip(m, s, (x, -4.95, -0.78), (x, front, -0.78), 0.148, "Glow")
        for j in range([3, 7, 4, 2, 5, 3, 6][k]):
            a = tau * j / [3, 7, 4, 2, 5, 3, 6][k] + 0.19 * k
            u, v = cos(a), sin(a)
            radius = [0.56, 0.42, 0.71, 0.64, 0.53, 0.69, 0.65][k]
            start = (x + 0.32 * u, -3.77, -0.78 + 0.29 * v)
            tip = (x + radius * u, front + 0.44 * (j % 2), -0.78 + radius * v)
            shard(
                m,
                s,
                start,
                tip,
                0.23 if k in (1, 6) else 0.34,
                SPECTRUM[j] if k == 1 else (skin if j % 2 else edge),
            )
            if k in (0, 2, 5, 6):
                strip(m, s, start, tip, 0.063, "Glow")
        if k == 0:
            sidebody(
                m,
                s,
                [
                    (-6.47, x + 0.9, -0.68, 0.04, 0.08),
                    (-5.09, x + 0.76, -0.55, 0.18, 0.24),
                    (-4.2, x + 0.48, -0.59, 0.23, 0.26),
                    (-3.16, x + 0.26, -0.62, 0.12, 0.19),
                ],
                ["Fuchsia", "Moss", "Paint"],
                7,
            )
        if k == 2:
            shard(m, s, (x, -3.18, -0.78), (x + 1.19, -6.37, -1.03), 0.45, "Void")
            shard(m, s, (x, -3.46, -0.81), (x + 0.88, -5.27, -1.29), 0.39, "Paint")
        if k == 6:
            shard(m, s, (x - 0.03, -2.61, -0.77), (x + 0.91, -7.36, -0.46), 0.42, "Void")
            strip(m, s, (x - 0.03, -2.61, -0.77), (x + 0.91, -7.36, -0.46), 0.093, "Glow")
        if k in (3, 4):
            for j in range(k):
                m.drum(s * x, -5.24 - j * 0.35, -0.78, 0.47 - j * 0.052, 0.143, edge, 10)


def sculpt(m, slot, tier):
    {"Hull": hull, "Engine": engine, "Wings": wings, "FuelTank": tank, "Weapon": weapon}[slot](
        m, list(SUPER).index(tier)
    )
    k = list(SUPER).index(tier)
    if slot == "Hull":
        for s in SIDES:
            if k == 0:
                chain(m, s, (1.59, -3.04, 0.89), (1.72, 0.05, 0.97), "Vein" + side(s), 7, 0.124)
            if k == 2:
                for j in range(5):
                    a = (1.61 + j * 0.044, -2.74 + j * 0.51, 0.88)
                    b = (1.98 + j * 0.044, -2.47 + j * 0.51, 0.71)
                    strip(m, s, a, b, 0.101, f"Crack{side(s)}{j + 1:02}")
        if k == 1:
            for j, c in enumerate("ABC"):
                x = 1.83 + j * 0.47
                shard(m, 1, (x, -0.21, 2.77), (x + 0.47, 0.52, 3.98), 0.34, "Prism" + c)
        if k == 3:
            m.drum(0, 6.68, 2.31, 0.86, 0.29, "Sun", 16)
    if slot == "Engine":
        if k == 2:
            loop(m, lambda a: (1.16 * cos(a), -7.26 + 0.26 * sin(a), 1.16 * sin(a)), 0.067, "FloatDisk", 32)
        if k == 3:
            for i in range(6):
                a = tau * i / 6
                shard(
                    m,
                    1,
                    (1.42 * cos(a), -8.38, 1.42 * sin(a)),
                    (2.42 * cos(a), -8.76, 2.42 * sin(a)),
                    0.14,
                    f"Ray{i + 1:02}",
                )
        if k == 4:
            orb(m, 2.28, -9.18, 0.72, 0.258, "Moon", 8)
        if k == 5:
            loop(
                m,
                lambda a: (2.39 * cos(a), -9.17 - 0.33 * cos(3 * a), 2.39 * sin(a)),
                0.086,
                "FloatFrost",
                36,
            )
        if k == 6:
            loop(
                m, lambda a: (1.16 * cos(a), -9.39 + 0.31 * cos(5 * a), 1.16 * sin(a)), 0.098, "FloatDawn", 40
            )
    # Reserve independent draws for the spectral chases.
    if k == 1:
        for i, index in enumerate(m.indices):
            if m.colors[index] in SPECTRUM:
                m.indices[i] = m.colors.index("Paint")
