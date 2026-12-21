import random
from math import cos, sin

import bpy
import numpy as np
from airkits import orchard
from build import make
from details import blooms, field
from land import strips
from landmarks import farm, grove
from routes import THEMES, shore
from solids import Kit
from wind import millbase, sails


def bed():
    m = Kit(168)
    stations = [
        (shore(0, 0, -1), 0, shore(0, 0, 1) + 201, 0, 35, 8),
        (-84, 26, 315, 11, 30, 3.8),
        (-54, 59, 372, 22, 24, 0.28),
        (-11, 93, 429, 29, 21, 0.28),
        (54, 127, 478, 36, 22, 0.28),
        (140, 151, 531, 48, 21, 0.28),
        (264, 175, 594, 66, 23, 0.28),
        (342, 195, 650, 103, 23, 0.28),
        (401, 205, 697, 164, 23, 0.28),
        (451, 249, 727, 249, 24, 0.28),
        (489, 298, 738, 326, 23, 0.28),
        (519, 364, 748, 386, 24, 0.28),
        (529, 473, 756, 479, 23, 0.28),
        (518, 560, 732, 560, 23, 0.28),
        (511, 642, 723, 642, 21, 0.28),
        (521, 698, 725, 698, 21, 0.28),
        (513, 748, 717, 748, 23, 8),
        (467, 810, 706, 810, 24, 8),
        (465, 861, 684, 861, 21, 8),
        (503, 942, 703, 942, 19, 8),
        (539, 1026, 723, 1026, 18, 8),
        (514, 1111, 696, 1111, 21, 8),
        (461, 1230, 683, 1230, 21, 8),
    ]
    L = []
    R = []
    T = []
    for j, (l, z, r, q, w, h) in enumerate(stations):
        hh = 0.44 if j == 0 else 0.282
        surf = 0 if j == 0 else 0.244
        L.append(
            [
                (-1200, z, 43),
                (-621, z, 8),
                (-498, z, h),
                (l - 68 - w * 0.53, z, h),
                (l - 14, z, h),
                (l, z, hh),
                (l + w, z, hh),
            ]
        )
        R.append(
            [
                (r - w, q, hh),
                (r, q, hh),
                (r + 14, q, 8),
                (r + 68 + w * 0.53, q, 8),
                (max(621, r + 175), q, 8),
                (1200, q, 43),
            ]
        )
        T.append([(l, z, surf), (r, q, surf)])
    water, shoal, grass, mid, sand, slope = THEMES[0][:6]
    strips(m, L, [slope, mid, mid, grass, sand, shoal])
    strips(m, R, [shoal, sand, grass, mid, slope])
    strips(m, T, [water])
    for n in range(330):
        j = m.r.randint(1, len(stations) - 2)
        a, b, c, d, _, _ = (
            np.array(stations[j])
            + (np.array(stations[j + 1]) - stations[j]) * m.r.random()
        )
        u = m.r.uniform(0.15, 0.85)
        m.box(
            a + (c - a) * u,
            -(b + (d - b) * u),
            0.25,
            m.r.uniform(3, 18),
            1,
            0.08,
            "99edee",
        )
    for j in range(20):
        for i in range(3):
            a, b, c, d, w, h = (
                np.array(stations[j])
                + (np.array(stations[j + 1]) - stations[j]) * m.r.random()
            )
            m.stone(a + m.r.uniform(-3, 4), -b, 0.6, 6, 5, m.r.uniform(2, 6), "739187")
    return m


def edge():
    m = Kit(782)
    for s in (-1, 1):
        for j in range(4):
            m.box(s * (5 + j * 4.44), 106, 0.47, 2.69, 16, 0.049, "ffffff")
        for j in range(7):
            m.tower(
                s * 28,
                10 + j * 17,
                0.27,
                8,
                [(0, 1.3), (1, 0.9), (1.6, 0.68)],
                ["263346", "!ffe068"],
            )
        for j in range(4):
            m.box(53 * s, 68 - j * 16, 0.22, 6, 2.3, 0.22, "ffffff")
        for j in range(13):
            m.box(42 * s, -j * 11, 0.205, 1.2, 5.1, 0.092, "b3de52")
    for j in range(5):
        m.box(0, 136 + j * 14, 0.24, 10, 1.75, 0.16, "e0de79")
        for k in (-1, 0, 1):
            m.box(k * 4, 136 + j * 14, 0.4, 0.7, 0.7, 0.65, "!ffdb65")
    return m


def stage(sc):
    geom = {}

    def add(f, x, z, h=0.28, s=1, yaw=0):
        name = "Review_" + f.__name__
        if name not in geom:
            geom[name] = make(name, f())
        o = bpy.data.objects.new(name, geom[name])
        sc.collection.objects.link(o)
        o.location = (-x, z, h)
        o.rotation_euler.z = yaw
        o.scale = (s, s, s)
        return o

    mills = []
    for o in list(sc.objects):
        if o.type not in ("MESH", "FONT"):
            continue
        n = o.data.name
        x, z, h = -o.location.x, o.location.y, o.location.z
        if n.startswith("Meadow_Mill"):
            mills.append((x, z, h, o.scale.x, o.rotation_euler.z))
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        if n.startswith("Meadow_"):
            if n.startswith(("Meadow_Watercourse0", "Meadow_Shore0")) and abs(z) < 1:
                o.data = o.data.copy()
                for v in o.data.vertices:
                    xx, yy = -v.co.x, -v.co.y
                    if 35 < xx < 620 and yy < 238:
                        val = max(0, min(1, 1 - yy / 238))
                        v.co.x -= 201 * val**2 * min(1, (620 - xx) / 400)
            if (
                z >= -151
                and 0 < x < 390
                and any(q in n for q in ["Pines", "Flowers", "Foothill"])
            ):
                o.location.x -= 165
            continue
        if n.startswith("Vale_"):
            k = n[5:].split(".")[0]
            zone = o.users_collection[0].name
            if k in [
                "Banks",
                "Jetbreak",
                "Farm",
                "Field",
                "Pond",
                "Millbase",
                "Sails",
            ] or (k == "Rise" and abs(x) < 500 and z > 600 and z < 900):
                bpy.data.objects.remove(o, do_unlink=True)
                continue
            # Keep the relocated outside rail and all six leads unobstructed.
            if zone == "Hills" and x == -510 and z == 489:
                o.location.x += 115
            if k == "Balloon" and 650 < z < 775:
                o.location.y += 140
            if zone == "Hills" and z > 975:
                o.location.y += 201
            if zone == "Peaks" and z > 1200:
                o.location.y += 158
            if zone == "Timber" and z > 820:
                o.location.y += 162
            if zone == "Viaduct":
                o.location.y += 139
                continue
            if zone == "Sky" or zone == "Peaks" or zone == "Hills":
                continue
            if zone == "Timber":
                if abs(x) > 490:
                    continue
                if z > 450:
                    bpy.data.objects.remove(o, do_unlink=True)
                    continue
            if zone == "Verge" and k == "Orchard" and x > 0:
                o.location.z = 0.28
            if k == "Boat":
                o.location.y += 300 if z > 410 else -25
                o.location.x -= 24
                continue
            if k == "Blooms" and z > 500:
                bpy.data.objects.remove(o, do_unlink=True)
                continue
        o.location.y += 350
    add(bed, 0, 0, 0)
    add(edge, 0, 350, 0)
    for x, z, h, s, a in mills + [
        (-423, 197, 0.28, 0.84, 0.21),
        (329, 284, 0.28, 0.84, -0.23),
    ]:
        add(millbase, x, z, h, s, a)
        add(sails, x + 39 * sin(a) * s, z + 39 * cos(a) * s, h + 104 * s, s, a)
    for x, z, s, a in [
        (-238, 280, 0.94, 0.18),
        (188, 288, 0.66, -0.41),
        (529, -68, 0.52, -0.1),
    ]:
        add(farm, x, z, 8 if z < 0 else 0.285, s, a)
    for x, z, s in [
        (-123, 163, 0.91),
        (-256, 118, 1.05),
        (-400, 316, 0.8),
        (117, 211, 0.48),
        (390, 366, 0.66),
        (-526, 132, 0.72),
        (-361, 870, 0.84),
        (142, 877, 0.81),
    ]:
        add(field, x, z, 8 if z > 760 else 0.29, s, 0.12)

    def fir():
        return grove(0, 1)

    rng = random.Random(67)
    for j, (x, z) in enumerate(
        [
            (-122, 305),
            (-119, 226),
            (-320, 158),
            (-90, 131),
            (-428, 115),
            (-352, 238),
            (-535, 341),
            (-480, 271),
            (-391, 38),
            (-221, 48),
            (-146, 48),
            (94, 286),
            (154, 178),
            (271, 274),
            (428, 280),
            (333, 216),
            (432, 391),
            (390, 233),
            (450, 325),
            (-235, 866),
            (339, 884),
            (0, 884),
            (-461, 887),
        ]
    ):
        add(
            [fir, orchard, orchard][j % 3],
            x,
            z,
            8 if z > 760 else 0.285,
            rng.uniform(0.36, 0.75),
            rng.random(),
        )
        add(blooms, x + 11, z + 15, 8 if z > 760 else 0.285, 0.59, rng.random())
    add(lambda: boatmake(), 239, 86, 0.27, 0.87, 1.31)
    return sc


from land import boat as boatmake
