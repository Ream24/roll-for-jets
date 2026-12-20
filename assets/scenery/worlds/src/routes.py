"""Parametric 500 m sections with a continuous waterline and local landmarks."""

import random

from details import blooms, cay, curtain, dish, field, floes, lanterne
from heights import *

NAMES = ["Meadow", "Canyon", "Glacier", "Lagoon", "Caldera", "Celestia"]
TITLES = [
    "Windmill Vale",
    "Redstone Narrows",
    "Frostline Reach",
    "Jade Lagoon",
    "Cinder Rift",
    "Cloudspire",
]
KM = [0, 1500, 4000, 9000, 11500, 14000, 16500]
# floor, shore, top, mid, light, dark, sky, haze, sun
THEMES = [
    "249eda 96eaf4 84c541 a6d942 f9dd89 459544 279af4 dff8ff fff4c9",
    "1379a4 4bdbd8 f09a4d ffbb63 ffe6ac c55936 168ee9 ffe3bf ffe484",
    "246db8 48cdfa d5efff b6edff ffffff 4d97d7 081044 5991d1 dcfbff",
    "0b99bc 37edd3 fff1a8 a8e043 ffffd9 3bb45d 138eee c6ffff ffffb0",
    "!fb4313 !ffa005 38233a 54334a !ffcf37 291e37 491c54 ff7553 ffba4c",
    "bd97ef f8daff ffdfff c5b2ff ffeaf6 907ad9 6650dc ffccce fff2ac",
]
THEMES = [a.split() for a in THEMES]
L = 1750


def shore(i, y, s):
    t = tau * y / L
    mid = 101 * sin(t - 0.4) + 54 * sin(t * 2 + 0.6) + 18 * sin(t * 4)
    w = [73, 97, 121, 207, 81, 300][i] * (1 + 0.23 * sin(3 * t - 0.2) + 0.18 * cos(t))
    if i == 1:
        mid = -119 * sin(1.0 * t) + 51 * sin(t * 3)
        w = 88 + 23 * sin(4 * t + 0.9)
    elif i == 2:
        mid = 41 * sin(3 * t - 0.5)
        w = 171 + 71 * cos(2 * t - 0.7) + 13 * cos(9 * t)
    elif i == 3:
        mid = 44 * cos(2 * t + 0.45)
        w = 262 + 43 * cos(3 * t) + 34 * sin(t)
    elif i == 4:
        mid = -53 * sin(t * 3) + 21 * cos(t * 5)
        w = 85 + 44 * sin(2 * t + 0.2) + 13 * sin(t * 8)
    return mid + s * w


def ground(i, k):
    r = random.Random(67 + k + i * 26)
    m = Kit()
    floor, water, top, mid, light, dark = THEMES[i][:6]
    z = 0 if i != 5 else -350
    m.box(0, L * 0.5, z - 26, 2400, L, 26, floor)
    for s in (-1, 1):
        m0 = []
        for j in range(71):
            y = j * 25
            x = shore(i, y, s)
            w = (27 + 8 * cos(y * 0.026)) if i != 3 else 61
            m0.append((x, y, w))
        if i != 5:
            for n, c in enumerate([water, light, top, mid, dark]):
                rows = []
                for x, y, w in m0:
                    a = [
                        (x - s * w, 0.44),
                        (x, 0.44),
                        (x + s * 14, 8),
                        (x + s * (68 + w * 0.53), 8),
                        (s * 621, 8),
                        (s * 1200, 43),
                    ]
                    p, h = a[n]
                    q, g = a[n + 1]
                    rows.append([(p, y, -8), (q, y, -8), (q, y, g), (p, y, h)])
                m.band(rows, c)
            # Patches of colored turf, cracked snow or basalt.
            for j in range(28):
                y = r.uniform(53, L - 53)
                x = s * r.uniform(205, 577)
                if (x - shore(i, y, s)) * s < 110:
                    continue
                m.tower(
                    x,
                    y,
                    7.6,
                    7,
                    [(0, 42, 38), (1.2, 37, 35)],
                    r.choice([top, mid, dark if i != 2 else light]),
                    j,
                    0.21,
                )
        else:
            for j in range(22):
                x = s * r.uniform(22, 1096)
                y = r.uniform(100, L - 100)
                m.stone(
                    x, y, z + 1, 137, 91, r.uniform(18, 77), r.choice([light, top, mid])
                )
    for j in range(90):
        y = r.uniform(6, L - 6)
        left = shore(i, y, -1)
        right = shore(i, y, 1)
        m.box(
            r.uniform(left, right),
            y,
            z + 0.15,
            r.uniform(6, 34),
            r.uniform(1, 4),
            0.26,
            r.choice([water, light if i in (0, 3, 4) else mid]),
            0.08 * sin(y * 0.02),
        )
    return m


def shorelife(i, k):
    m = Kit(511 + k)
    r = m.r
    for s in (-1, 1):
        for j in range(28):
            y = r.uniform(24, L - 24)
            x = shore(i, y, s) + s * r.uniform(-24, 43)
            w = r.uniform(4, 17)
            color = r.choice(
                ["779699", "cfd5b6", "456964"]
                if i == 0
                else ["ad4d2a", "ee7943", "eeb56a"]
                if i == 1
                else ["718eb5", "beeaff", "ecffff"]
                if i == 2
                else ["e8b669", "328379", "e6e2bb"]
                if i == 3
                else ["452335", "652d3f", "2a1b34"]
            )
            m.stone(x, y, 5, w, w * 0.91, r.uniform(4, 13), color, 6)
    return m


def puffs(i):
    m = Kit()
    c = ["fff6d8", "ffe3c2", "f6faff", "fffde8", "8b435a", "ffebf5"][i]
    for j in range(8):
        m.stone(
            j * 63 - 238,
            (-1) ** j * 45,
            0,
            123,
            136,
            135 if j == 3 else m.r.uniform(36, 87),
            c,
            8,
        )
    return m


class Route:
    def __init__(self, i):
        self.i = i
        self.kits = {}
        self.places = []
        self.length = (KM[i + 1] - KM[i]) * 3.5
        self.clearance = 1e6
        self.r = random.Random(1234 + i)
        self.build()

    def put(self, name, make, x, y, z, scale=1, a=0, group="Landmarks", guard=True):
        if name not in self.kits:
            self.kits[name] = make()
        m = self.kits[name]
        if guard:
            s = 1 if x >= 0 else -1
            near = min(s * (cos(a) * p[0] - sin(a) * p[1]) for p in m.v) * scale
            x = s * max(abs(x), 122 - near)
            self.clearance = min(self.clearance, abs(x) + near)
        self.places.append(
            (
                name,
                group,
                round(x, 3),
                round(y, 3),
                round(z, 3),
                round(scale, 4),
                round(a, 5),
            )
        )

    def build(self):
        i = self.i
        r = self.r
        put = self.put
        for k in range(round(self.length / L)):
            b = k * L
            alt = k % 3
            put(
                "Watercourse" + str(alt),
                lambda alt=alt: ground(i, alt),
                0,
                b,
                0,
                group="Relief",
                guard=False,
            )
            if i in (2, 4):
                put(
                    "Floes" + str(alt),
                    lambda alt=alt: floes(i, alt),
                    0,
                    b,
                    0,
                    group="Relief",
                    guard=False,
                )
            if i == 2:
                put("Curtain", curtain, 0, b + 1171, 0, group="Sky", guard=False)
            if i != 5:
                put(
                    "Shore" + str(alt),
                    lambda alt=alt: shorelife(i, alt),
                    0,
                    b,
                    0,
                    group="Relief",
                    guard=False,
                )
            for s in (-1, 1):
                for j in range(6):
                    y = b + 155 + j * 284 + r.uniform(-45, 45)
                    sc = r.uniform(0.73, 1.31)
                    x = r.uniform(726, 1050)
                    if i == 1 and s == -((-1) ** k) and y - b < 900:
                        x = max(x, 943)
                    if i == 5:
                        z = r.uniform(35, 370)
                        put("Isle", lambda: summit(5, 0), s * x, y, z, sc, 0, "Relief")
                        if j % 3 == 0:
                            put("Sanctuary", shrine, s * x, y, z, 0.67 * sc)
                        else:
                            put(
                                "Sakura0",
                                lambda: grove(5, 0),
                                s * x,
                                y,
                                z,
                                sc,
                                0,
                                "Woods",
                            )
                    else:
                        v = r.randrange(3)
                        put(
                            "Ridge" + str(v),
                            lambda v=v: summit(i, v),
                            s * x,
                            y,
                            0,
                            sc,
                            r.uniform(-1, 1),
                            "Relief",
                        )
                        if (
                            i == 1 and not (s == -((-1) ** k) and y - b < 900)
                        ) or i == 3:
                            put(
                                "Ridge" + str(v),
                                lambda v=v: summit(i, v),
                                s * r.uniform(480, 627),
                                y + 53,
                                0,
                                r.uniform(0.36, 0.78),
                                j,
                                "Relief",
                            )
                put(
                    "Cirrus",
                    lambda: puffs(i),
                    s * 807,
                    b + r.uniform(406, 1346),
                    r.uniform(492, 654),
                    r.uniform(0.6, 1.41),
                    0,
                    "Sky",
                )
                if i == 5:
                    continue
                for j in range(13):
                    y = b + 65 + j * 134
                    v = r.randrange(3)
                    for layer in range(2 if i == 0 else 1):
                        edge = s * shore(i, y, s)
                        x = max(
                            168 + layer * 208 + r.uniform(0, 142),
                            edge + 104 + r.uniform(0, 62),
                        )
                        if i == 3 and (
                            x > 493 or abs(y - b - 510) < 135 and s == (-1) ** k
                        ):
                            continue
                        if i == 0 and any(
                            (ax - x * s) ** 2 + (ay - y) ** 2 < 136**2
                            for ax, ay in [
                                (-210 * (-1) ** k, b + 258),
                                (-188 * (-1) ** k, b + 663),
                                (301 * (-1) ** k, b + 577),
                            ]
                        ):
                            continue
                        if any(
                            (ax - x * s) ** 2 + (ay - y) ** 2 < 154**2
                            for ax, ay in self.reserved(k)
                        ):
                            continue
                        put(
                            ["Pines", "Cactus", "Spruce", "Palms", "Basalt", "Sakura"][
                                i
                            ]
                            + str(v),
                            lambda v=v: grove(i, v),
                            s * x,
                            y,
                            8,
                            r.uniform(0.48, 1.19),
                            r.uniform(-1, 1),
                            "Woods",
                        )
                if i == 0:
                    for j in range(9):
                        y = b + 84 + j * 187
                        x = s * max(173, s * shore(i, y, s) + 67)
                        put("Flowers", blooms, x, y, 8, 0.81, r.uniform(-1, 1), "Woods")
                if i in [0, 2]:
                    for j in range(7):
                        y = b + 127 + j * 248

                        def hill():
                            m = Kit()
                            m.stone(
                                0,
                                0,
                                -12,
                                162,
                                183,
                                117,
                                "73b73d" if i == 0 else "bee2ff",
                                9,
                            )
                            return m

                        put(
                            "Foothill",
                            hill,
                            s * r.uniform(494, 656),
                            y,
                            3,
                            r.uniform(0.64, 1.28),
                            j,
                            "Relief",
                        )
            self.accents(k)

    def reserved(self, k):
        s = (-1) ** k
        return [
            [
                (-282 * s, k * L + 484),
                (316 * s, k * L + 791),
                (331 * s, k * L + 966),
                (-319 * s, k * L + 1359),
            ],
            [(-372 * s, k * L + 610), (350 * s, k * L + 1060)],
            [(302 * s, k * L + 709), (-305 * s, k * L + 1107)],
            [(-345 * s, k * L + 674), (390 * s, k * L + 1167)],
            [(364 * s, k * L + 496), (-532 * s, k * L + 889)],
            [],
        ][self.i]

    def accents(self, k):
        r = self.r
        put = self.put
        i = self.i
        s = (-1) ** k
        b = k * L
        if i == 0:
            put("Wheat", field, -238 * s, b + 663, 8, 1.04, 0.21)
            put("Wheat", field, 301 * s, b + 577, 8, 1.18, -0.07)
            put("Wheat", field, -243 * s, b + 258, 8, 1.12, -0.33)
            put("Mill", mill, -280 * s, b + 496, 8, 1.21, 0.08)
            put("Farm", farm, 324 * s, b + 837, 8, 1.04, -s * 0.43)
            put("Mill", mill, 313 * s, b + 1055, 8, 0.78, -0.2)
            put("Farm", farm, -340 * s, b + 1361, 8, 0.78, 0.3)
            for j in range(3):
                put(
                    "Aerostat",
                    lambda: balloon(i),
                    s * (-1) ** j * (208 + j * 67),
                    b + 735 + j * 348,
                    212 + j * 46,
                    0.72 + 0.26 * j,
                )
        elif i == 1:
            put("WindowRock", arch, -378 * s, b + 644, 8, 1.07, s * 0.46)
            put(
                "City" if k % 2 else "Mesa",
                lambda: town(k % 2),
                s * 373,
                b + 917,
                8,
                1,
                -s * 0.33,
            )
            for j in range(3):
                put(
                    "Ridge0",
                    lambda: summit(i, 0),
                    s * (-1) ** j * (280 + r.uniform(0, 50)),
                    b + [285, 1280, 1570][j],
                    0,
                    [0.45, 0.56, 0.67][j],
                    j,
                    "Relief",
                )
        elif i == 2:
            put("Observatory", dish, s * 381, b + 668, 8, 1.03, -s * 0.36)
            put("Outpost", lambda: farm(True), -s * 350, b + 1171, 8, 1, 0.31)
            for j in range(5):
                put(
                    "Serac",
                    lambda: shard(0),
                    s
                    * (-1) ** (j + 1)
                    * max(
                        222,
                        s
                        * (-1) ** (j + 1)
                        * shore(i, b + 423 + 291 * j, s * (-1) ** (j + 1))
                        + 49,
                    ),
                    b + 423 + 291 * j,
                    8,
                    r.uniform(0.47, 1.23),
                    j,
                )
        elif i == 3:
            put("Pharos", beacon, -s * 422, b + 673, 8, 1.19, 0.3 * s)
            put("Atoll", cay, s * 216, b + 618, 0, 0.84, -s * 0.32)
            put("Village", farm, s * 467, b + 1145, 8, 0.74, -s * 0.3)
            for j in range(4):
                y = b + 371 + j * 359
                side = (-1) ** j
                if abs(y - b - 618) > 180 and side * shore(i, y, side) > 190:
                    put(
                        "Dhow", sail, side * 152, y, 0, r.uniform(0.7, 1.12), 0.6 * side
                    )
        elif i == 4:
            put("Furnace", foundry, s * 357, b + 532, 8, 1, -0.28 * s)
            put("Crater", volcano, -s * 521, b + 969, 8, 1.15, 0.22)
            for j in range(4):
                put(
                    "Obsidian",
                    lambda: shard(1),
                    s * (-1) ** (j + 1) * 240,
                    b + 330 + j * 389,
                    5,
                    0.65,
                    j,
                )
        else:
            for j in range(5):
                x = s * (-1) ** (j + 1) * r.uniform(276, 393)
                y = b + 445 + j * 273
                z = [72, 128, 18, 231, 96][j]
                sc = [0.97, 1.14, 0.73, 0.77, 0.71][j]
                put("Isle", lambda: summit(5, 0), x, y, z, sc, 0, "Relief")
                if j in (0, 3):
                    put("Sakura1", lambda: grove(i, 1), x, y, z, 1.18, 0, "Woods")
                elif j in (1, 4):
                    put("Sanctuary", shrine, x, y, z, 0.78 * sc, -0.32 * s)
                else:
                    put("Quartz", lambda: shard(2), x, y, z, sc)
                put("Lantern", lanterne, -x * 0.65, y + 97, 227 + 42 * (j % 3), 0.61)
                put("Lantern", lanterne, -x * 0.79, y + 141, 191 + 42 * (j % 3), 0.36)
