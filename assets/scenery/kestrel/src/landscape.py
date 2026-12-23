group("08 • Kestrel Valley")
g = Kit(39)
for s in (-1, 1):
    for j in range(18):
        x = s * U(940, 1380)
        y = -2180 + j * 208 + U(-65, 75)
        h = U(445, 784)
        w = U(223, 402)
        g.tower(
            x,
            y,
            -14,
            9,
            [
                (0, w * 1.52),
                (h * 0.41, w),
                (h * 0.69, w * 0.58),
                (h * 0.81, w * 0.35, w * 0.32, 41),
                (h, 0.05 * w, 0.055 * w, 64),
            ],
            ["3c5a5c", "506779", "6d8392", "d9e7ea"],
            0.27,
            0.27,
        )
    for j in range(22):
        x = s * U(840, 1060)
        y = -2146 + j * 148
        w = U(165, 256)
        h = U(133, 411)
        g.tower(
            x,
            y,
            -15,
            9,
            [(0, w * 1.6), (h * 0.44, w), (h * 0.83, w * 0.84), (h, w * 0.53)],
            ["42614e", "485961", choice(["698264", "627765", "57737a"])],
            0.12,
            0.15,
        )
for j in range(12):
    x = -1340 + 236 * j
    y = U(1200, 1550)
    h = U(490, 731)
    w = U(315, 417)
    g.tower(
        x,
        y,
        -25,
        8,
        [
            (0, w * 1.34),
            (0.41 * h, w),
            (0.61 * h, 0.69 * w),
            (0.77 * h, w * 0.4),
            (0.85 * h, w * 0.28),
            (h, w * 0.052, w * 0.07, 52),
        ],
        ["57675c", "465960", "627587", "aabcc4", snow],
        0.075,
        0.23,
    )
for j in range(15):
    x = -1150 + 165 * j
    y = U(797, 1040)
    w = U(154, 212)
    h = U(120, 214)
    g.tower(
        x,
        y,
        -15,
        9,
        [(0, w * 1.35), (h * 0.28, w), (h * 0.86, w * 0.86), (h, w * 0.59)],
        ["42694d", "586566", "718c5e"],
        0.03,
        0.15,
    )
for side in [-1, 1]:
    for j in range(9):
        x = side * U(485, 535)
        y = -424 + 66 * j
        g.stone(
            x,
            y,
            -2,
            U(59, 95),
            U(92, 141),
            U(38, 71),
            choice(["657c4b", "657e4d", "70864e"]),
        )
    for j in range(14):
        x = U(444, 576) * side
        y = -1270 + j * 64
        g.stone(
            x,
            y,
            -3,
            U(110, 213),
            U(110, 180),
            U(38, 113),
            choice(["577955", "537346", "6e8c48"]),
        )
for i in range(9):
    g.stone(
        -516 + i * 127,
        480,
        -3,
        U(100, 135),
        U(65, 105),
        U(18, 42),
        choice(["537544", "608548", "658048"]),
    )
for x, y, w, h in [
    (-331, 596, 142, 176),
    (382, 593, 147, 164),
    (399, -571, 137, 156),
    (-422, -473, 114, 119),
]:
    g.tower(
        x,
        y,
        -12,
        10,
        [
            (0, w * 1.28),
            (h * 0.49, w),
            (h * 0.56, w * 1.01),
            (h * 0.93, w * 0.75),
            (h, w * 0.61),
        ],
        ["465b4c", "86937c", "475f65", "769352"],
        0.1,
        0.13,
    )
reserve_rail(g)
put("Layered granite ridges", g)
dome(-331, 596, 164, 45)
mast(-282, 560, 162, 94)
dome(382, 593, 152, 36)
dome(399, -571, 144, 31)
mast(352, -518, 141, 103)
mast(-422, -473, 107, 81)
g = Kit()

for j in range(638):
    x = U(-600, 600)
    y = U(-1430, 460)
    if -490 < y < 369 and abs(x) < 457:
        continue
    if abs(x) < 170:
        continue
    g.stone(
        x,
        y,
        -1,
        U(2, 7),
        U(3, 8),
        U(2, 6),
        choice(["526a50", "727c6e", "829280", "656c62"]),
    )
for i in range(310):
    x = U(-447, 447)
    y = U(-480, 95)
    if abs(x) < 37 or -96 < y < 93 or abs(x) > 86 and y > -436:
        continue
    g.stone(
        x,
        y,
        -0.6,
        U(0.5, 3),
        U(1, 4),
        U(0.84, 1.34),
        choice(["a1ae5c", "697f46", "aebe72"]),
    )
put("Highland pasture", g)
trees = []
for c, d, e in [
    ("214938", "326144", "448252"),
    ("26534b", "317361", "44886a"),
    ("394e31", "52703c", "658548"),
    ("1a4336", "25563b", "386d44"),
]:
    g = Kit()
    post(g, 0, 0, 8, 1.15, "4e3829", 0, 6)
    for z, r, h, col in [(3, 6.6, 12, c), (8, 5.48, 12, d), (13, 4, 10.5, e)]:
        g.tower(0, 0, z, 7, [(0, r), (0.81, r * 0.97), (h, r * 0.028)], col, 0.18)
    trees.append(mesh("Alpine fir", g))


def grove(x, y, rx, ry, n, lo=0.6, hi=1.6, z=0):
    for i in range(n):
        xx = x + U(-rx, rx)
        yy = y + U(-ry, ry)
        obj("Spruce", choice(trees), (xx, yy, z), U(0, 6.2), U(lo, hi))


for s in (-1, 1):
    grove(s * 514, -27, 38, 476, 97, 0.9, 2.4)
    grove(s * 407, -158, 21, 202, 36, 1.2, 2.3)
    grove(s * 142, -644, 42, 149, 51, 0.7, 1.7)
    grove(s * 201, -486, 110, 24, 39, 0.63, 1.46)
    grove(s * 66, -188, 7, 77, 11, 0.34, 0.57)
    grove(s * 66, -288, 6, 21, 7, 0.35, 0.61)
    grove(s * 277, -1003, 120, 280, 130, 0.65, 2.2)
    for y in range(-1340, 380, 160):
        grove(s * U(530, 715), y, 58, 77, 14, 1.2, 3.8, 53)
for i in range(6):
    grove(-378 + i * 150, 407, 58, 12, 23, 1.1, 2.68)
    grove(-374 + i * 150, 338, 55, 4, 14, 0.67, 1.26)
    grove(-385 + i * 150, 615, 78, 43, 20, 1.2, 2.4, 102)
for x, y in [
    (-69, -20),
    (147, -20),
    (447, 72),
    (-443, 94),
    (-362, 92),
    (401, 100),
    (211, -17),
]:
    grove(x, y, 6, 6, 4, 0.55, 0.88)
# A winding turquoise stream appears to the side after takeoff.
g = Kit(731)


def river(j):
    j = min(j, 1662 / 33)
    t = ease_bank(j)
    return (
        192 + 83 * sin(j * 0.23) + 40 * sin(0.45 * j) + 115 * max(0, 1 - j / 10)
    ) * (1 - t) + 8.841 * t, -438 - j * 33


def ease_bank(j):
    u = min(1, max(0, (j - 42) / (1662 / 33 - 42)))
    return u * u * (3 - 2 * u)


for width, z, col, end in [
    (43, 0.18, "cec78f", 97),
    (38, 0.34, "5dd6cf", 83),
    (32, 0.48, "289aae", 48),
]:
    sections = []
    for j in range(52):
        x, y = river(j)
        w = width + (end - width) * ease_bank(j)
        sections.append(
            [(x - w, y, z - 0.16), (x + w, y, z - 0.16), (x + w, y, z), (x - w, y, z)]
        )
    g.band(sections, col)
for side in [-1, 1]:
    edges = [
        (48, 0.44),
        (83, 0.44),
        (97, 8),
        (169.55, 8),
        (side * 621 - 8.841, 8),
        (side * 1200 - 8.841, 43),
    ]
    for k, color in enumerate(["96eaf4", "f9dd89", "84c541", "a6d942", "459544"]):
        a, h = edges[k]
        b, hh = edges[k + 1]
        if k >= 3:
            a = abs(a)
        if k >= 2:
            b = abs(b)
        g.band(
            [
                [
                    (8.841 + side * xx, y, zz)
                    for xx, zz in [(a, -3), (b, -3), (b, hh * t), (a, h * t)]
                ]
                for y, t in [(-1920, 0), (-2100, 1)]
            ],
            color,
        )
for i in range(74):
    x, y = river(R.randint(0, 47))
    g.box(x + U(-19, 19), y + U(-15, 15), 0.53, U(1, 3), U(8, 21), 0.09, "66d6d3", 0.17)
put("Glacial stream", g)
# Viaduct over the distant hills on the departure side.
g = Kit()
g.box(0, 464, 54, 970, 18, 4, slate)
for j in [-1, 1]:
    g.box(0, 464 + 9 * j, 57, 970, 1, 3.1, silver)
    for k in range(55):
        g.box(-470 + 18 * k, 464 + 9.6 * j, 57, 9, 0.7, 2.8, orange)
for i in range(8):
    for side in (-1, 1):
        x = side * (136 + 49 * i)
        g.box(x, 464, -4, 9, 14, 58, "889388")
        for s in (-1, 1):
            g.beam((x, 464, 28), (x + 18 * s, 464, 54), 10, 6, "889388")
for y in [455, 473]:
    for a in range(14):
        x0 = -136 + a * (272 / 14)
        x1 = x0 + 272 / 14
        g.beam(
            (x0, y, 53 - 23 * (a % 2)),
            (x1, y, 53 - 23 * ((a + 1) % 2)),
            2,
            2.3,
            vermilion,
        )
    g.box(0, y, 29, 235, 2.8, 2.6, orange)
put("Vale crossing", g)
for j in range(10):
    g = Kit()
    for i in range(8):
        g.stone(
            U(-103, 103),
            U(-40, 40),
            0,
            U(45, 99),
            U(52, 104),
            U(12, 44),
            choice(["e1edf0", "f3f5ef", "ecf3f7"]),
        )
    x = U(-920, 920)
    y = choice([U(-1840, -1145), U(920, 1240)])
    h = U(332, 473)
    path(
        put("Cloudbank", g),
        [
            (
                i + 1,
                (
                    x + 26 * (1 - cos(tau * i / 600)),
                    y,
                    h + 2 * (1 - cos(tau * i / 600)),
                ),
            )
            for i in range(0, 601, 6)
        ],
    )
# Elevated station name, on a retaining wall perched above the six bays.
g = Kit()
g.tower(
    0,
    650,
    -4,
    10,
    [(0, 253, 153), (73, 225, 129), (106, 198, 115), (111, 192, 109)],
    ["455d52", "53666b", "66854b"],
)
g.box(0, 557, 62, 293, 69, 46, forest)
g.box(0, 522, 76, 293, 0.8, 4, orange)
for x in [-143, -136, 136, 143]:
    g.box(x, 521, 80, 3, 2, 27, khaki)
for x in range(-120, 121, 40):
    g.box(x, 532, 108, 3, 3, 19, slate)
    post(g, x, 532, 1, 0.76, red, 128, 8)
g.box(0, 532, 112, 278, 2.1, 2.8, slate)
put("Base sign", g)
label("K E S T R E L", (0, 529, 123), 39, ivory)
label("A I R     S T A T I O N     /     0 7", (0, 521, 94), 17, ivory)
for x in [-205, 205]:
    mast(x, 576, 0, 158)
for i in range(14):
    grove(-429 + i * 66, 698, 25, 48, 13, 0.85, 2.38, 88)
for x, y in [
    (-388, -458),
    (442, -447),
    (347, -399),
    (-376, -359),
    (445, -182),
    (-438, -235),
    (327, -560),
    (-310, -617),
]:
    grove(x, y, 61, 44, 27, 1.4, 2.6, 42)
# Keep the middle of departure clear and lead into Windmill Vale.
sys.path.insert(0, str(ASSETS / "scenery/motion/src"))
from wind import millbase, sails
from landmarks import farm

for x, y, s in [
    (-166, -897, 0.78),
    (358, -1141, 0.82),
    (-306, -1366, 0.89),
    (148, -1630, 0.94),
]:
    root = put("Vale • tower", millbase(), (x, y, 0), pi, s)
    spin(put("Vale • turning sails", sails(), (0, -38, 102), parent=root), 0.089, 1)
for x, y in [(-236, -1077), (-184, -1284), (313, -1410), (100, -1311)]:
    put("Farmstead", farm(), (x, y, 1.5), pi + 0.22, 0.54)
g = Kit(81)
for i in range(87):
    x = choice([-1, 1]) * U(58, 220)
    y = U(-1460, -740)
    if abs(x - river(round((-y - 397) / 33))[0]) < 50:
        continue
    g.box(
        x,
        y,
        0.06,
        U(18, 55),
        U(57, 92),
        U(0.31, 0.52),
        choice(["afc260", "a3b144", "6f9c48", "c8c963"]),
        0.35,
    )
for sign in [-1, 1]:
    for j in range(5):
        y = -483 - j * 18
        g.box(sign * 24, y, 0, 2.7, 1.5, 0.4, slate)
        g.box(sign * 24, y, 0.4, 2.7, 1.5, 0.4, lamp)
    for j in range(35):
        y = -544 - 12 * j
        x = sign * (47 + U(0, 28))
        g.stone(
            x,
            y,
            0,
            U(2, 6),
            U(2, 8),
            U(0.3, 0.87),
            choice(["9db24f", "99af62", "7c934f"]),
        )
put("Vale • windrows", g)
# Leave an open horizon along the playable route.
for x in [-1, 1]:
    grove(382 * x, -1650, 154, 176, 112, 0.82, 2.43)
    grove(336 * x, -1010, 105, 181, 54, 1.4, 2.68)
    grove(x * 340, 551, 136, 68, 38, 1.17, 2.37)
    grove(x * 97, -738, 56, 83, 13, 0.44, 1.07)
g = Kit(442)
for side in [-1, 1]:
    for j in range(20):
        x = side * U(485, 592)
        y = U(-490, 399)
        h = U(54, 130)
        w = U(30, 65)
        g.tower(
            x,
            y,
            0,
            7,
            [(0, w * 1.35), (h * 0.67, w), (h * 0.92, w * 0.79), (h, w * 0.62)],
            ["52615b", "536669", "729052"],
            0.15,
            0.16,
        )
reserve_rail(g)
put("Ledges", g)
# Project every tree onto the actual mountain mesh.
from mathutils.bvhtree import BVHTree

bpy.context.view_layer.update()
rock = [
    o
    for o in sc.objects
    if o.name
    in [
        "Layered granite ridges",
        "Distant range",
        "Base sign",
        "Pass portal",
        "Pass portal.001",
        "Ledges",
    ]
]
surfaces = [
    BVHTree.FromPolygons(
        [v.co.copy() for v in o.data.vertices],
        [tuple(p.vertices) for p in o.data.polygons],
    )
    for o in rock
]
for tree in list(sc.objects):
    if tree.type != "MESH" or not tree.data.name.startswith("Alpine fir"):
        continue
    x, y, _ = tree.location
    if y < -438 and abs(x - river((-438 - y) / 33)[0]) < 45:
        bpy.data.objects.remove(tree, do_unlink=True)
        continue
    if (
        abs(y - 464) < 25
        or (abs(x) < 170 and 505 < y < 692)
        or (y < -414 and abs(x) < 65)
    ):
        bpy.data.objects.remove(tree, do_unlink=True)
        continue
    h = 0
    steep = False
    for bvh in surfaces:
        hit, nrm, _, _ = bvh.ray_cast((x, y, 1000), (0, 0, -1))
        if hit is not None and hit.z > h:
            h = hit.z
            steep = abs(nrm.z) < 0.60
    if steep or (
        h > 86
        and min(
            math.hypot(x - a, y - b) for a, b in [(-331, 596), (382, 593), (399, -571)]
        )
        < 61
    ):
        bpy.data.objects.remove(tree, do_unlink=True)
        continue
    tree.location.z = h - 0.4 * tree.scale.z
# Commuter train on the rear viaduct.
g = Kit()
for j in range(5):
    x = j * 44
    rect(g, x, 0, 2.4, 42, 11, 8.5, ivory)
    rect(g, x, 0, 10.6, 42, 11, 1.6, orange)
    rect(g, x, 0, 2, 43, 11.3, 1.54, vermilion)
    for k in range(7):
        g.box(x - 17 + k * 5.7, -5.58, 5.6, 4.35, 0.4, 3.8, glass)
    for xx in [-14, 14]:
        g.box(x + xx, 0, 0.98, 8, 7.2, 1.54, slate)
        for t in [-2.4, 2.4]:
            g.beam(
                (x + xx + t, -4.2, 1.12), (x + xx + t, 4.2, 1.12), 2.24, 2.24, coal, 12
            )
            g.beam(
                (x + xx + t, -4.4, 1.12), (x + xx + t, 4.4, 1.12), 1.24, 1.24, metal, 12
            )
    if j < 4:
        rect(g, x + 22, 0, 3.8, 3.2, 8.5, 6.1, slate, 0.3)
    rect(g, x, 0, 12.16, 22, 6, 0.61, silver, 0.6)
    for k in range(7):
        g.box(x - 17 + k * 5.7, 5.58, 5.6, 4.35, 0.4, 3.8, glass)
    for xx in [-19, 19]:
        g.box(x + xx, -5.64, 4, 1.5, 0.4, 6, orange)
g.box(-21.18, 0, 5.6, 0.33, 9, 4.4, glass)
for k in [-1, 1]:
    g.beam((-21.82, k * 3.3, 4.33), (-21, k * 3.3, 4.33), 1.39, 1.39, lamp, 14)
    g.box(197.52, k * 3.3, 4.43, 0.2, 1.1, 1.3, red)
g.box(-21.52, 0, 8, 0.28, 0.59, 4.8, slate)
path(put("Ridge line express", g), [(1, (365, 464, 58.5)), (601, (-551, 464, 58.5))])
