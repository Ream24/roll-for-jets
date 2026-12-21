import random
from math import cos, pi, sin, tau

import bpy
import numpy as np
from breach import JUMPS, dolphin
from build import make
from details import lanterne
from landmarks import blossom
from mathutils import Matrix
from routes import shore
from solids import Kit


def birds():
    m = Kit(1)
    m.stone(0, 0, -0.8, 1.34, 4.1, 1.63, "fef7df")
    m.beam((0, 3, -0.03), (0, 5.1, -0.47), 0.7, 0.54, "ff8f22")
    for s in (-1, 1):
        m.shell(
            [
                [
                    (x * s, y, z - 0.56 * w),
                    (x * s, y + 2.6 * w, z),
                    (x * s, y, z + 0.38 * w),
                    (x * s, y - 1.6 * w, z),
                ]
                for x, y, z, w in [
                    (0, 0, 0, 1),
                    (5, 0, 1, 0.95),
                    (11, -1, 1.5, 0.7),
                    (16, -4, 0.16, 0.11),
                ]
            ],
            ["fff8e4", "f1f8fb", "234068"],
        )
        m.beam((0, -1, -0.11), (s * 2, -5.7, 0.02), 1.44, 0.68, "dbeaff")
    return m


def fish(koi=False):
    m = Kit(88)
    warm = "!ff983d" if koi else "1681a1"
    pearl = "fff7c9" if koi else "c4f6fd"
    back = "fb3f47" if koi else "245278"
    rings = []
    for x, z, w, h in [
        (-24, -3, 1, 1),
        (-18, -1, 2.1, 2.5),
        (-9, 1, 4, 4),
        (1, 1, 6, 6),
        (10, 1, 5, 4.8),
        (15, 0, 3.8, 3),
        (18, 0, 1.4, 1.4),
    ]:
        rings.append(
            [(x, cos(j * tau / 12) * w, z + sin(j * tau / 12) * h) for j in range(12)]
        )
    m.shell(rings, [warm, back, pearl if koi else back, warm, back, warm])
    for idx, f in enumerate(m.f):
        x, y, z = np.mean([m.v[k] for k in f], axis=0)
        if z < 0.2 or koi and sin(0.45 * x + 0.47 * y + z * 0.3) > 0.36:
            m.m[idx] = pearl
    if not koi:
        m.beam((13, 0, -0.7), (22, 0, -1.1), 3.7, 2.2, "75d1e4", 7)
    for s in (-1, 1):
        m.stone(10.3, 4.43 * s, 1.9, 1, 0.8, 1, "142759", 6)
        for x, w, z, h, r in [(-23, 12, -3, 12, 4), (3, 12, -1, 11, 4.2)]:
            if koi:
                h *= 1.62
                w *= 1.23
            m.shell(
                [
                    [
                        (X - r0, Y * s, Z),
                        (X, Y * s, Z + 0.77),
                        (X + r0, Y * s, Z),
                        (X, Y * s, Z - 1.02),
                    ]
                    for X, Y, Z, r0 in [
                        (x, 0, z, r),
                        (x - h * 0.42, w * 0.56, z - 1, r * 0.97),
                        (x - h, w, z + 0.53, 0.32),
                    ]
                ],
                [warm, back if not koi else "!ffce61"],
            )
    m.shell(
        [
            [(x - w, 0, z), (x, 1.1, z), (x + w, 0, z), (x, -1.1, z)]
            for x, w, z in [(-3, 6, 3), (-4, 3.5, 8), (-9, 0.32, 13)]
        ],
        warm,
    )
    if koi:
        for s in [-1, 1]:
            m.beam((14, s * 3, -0.3), (8, s * 10, -6), 0.61, 0.64, "!ffcf60")
            m.beam((8, s * 10, -6), (-1, s * 14, -6), 0.48, 0.55, "!ffce54")
            for j in range(3):
                path = []
                for l in range(12):
                    x = -19 - l * 4
                    y = (1 + l * 0.69 + j) * s
                    z = 1.5 * cos(l * 0.6) + l * (j - 1) * 0.52 - 2
                    w = (12 - l) * 0.14
                    path.append(
                        [
                            (x, y - w, z),
                            (x, y, z + w * 0.7),
                            (x, y + w, z),
                            (x, y, z - w * 0.7),
                        ]
                    )
                m.shell(path, ["!ffb74c", "ff5966", "!ffe6a4"][j])
    return m


def wildflowers(seed):
    m = Kit(seed)
    for j in range(49):
        x = m.r.uniform(-29, 29)
        y = m.r.uniform(-13, 13)
        z = m.r.uniform(2, 6)
        col = m.r.choice(["87b82c", "3c962f", "659e26", "438943"])
        for s in [-1, 1]:
            m.shell(
                [
                    [
                        (x - 1.28, y, -0.55),
                        (x, y + 0.8, -0.55),
                        (x + 1.28, y, -0.55),
                        (x, y - 0.8, -0.55),
                    ],
                    [
                        (x + 2.3 * s + i * 0.2, y + v * 0.2, z)
                        for i, v in [(-1, 0), (0, 1), (1, 0), (0, -1)]
                    ],
                ],
                col,
            )
        if j % 3 == 0:
            m.tower(
                x + 2.1,
                y,
                z - 0.73,
                6,
                [(0, 0.73), (1, 1.77), (1.6, 0.57)],
                [["ffeff7", "ff8255", "ffe935", "ef6683"][seed % 4], "ffdf54"],
            )
    return m


def scrub():
    m = Kit(15)
    for j in range(14):
        a = j * 2.39
        p = 4 + j * 0.48
        m.beam(
            (0, 0, -1.1),
            (p * cos(a), p * sin(a), 14 - j * 0.64),
            2,
            3,
            ["518040", "cca042", "f5b443"][j % 3],
        )
    return m


def bridge():
    m = Kit(876)

    def h(x):
        return 37 + 0.00042 * x * x

    for j in range(87):
        x = j * 7 - 301
        m.box(x, 0, h(x), 6.2, 32, 2, ["813d24", "ae5d2f", "d98447"][j % 3])
        if j % 3 == 0:
            for s in (-1, 1):
                m.box(x, 15 * s, h(x), 1.8, 1.8, 14, "302a33")
                if j < 84:
                    m.beam(
                        (x, 15 * s, h(x) + 14),
                        (x + 21, 15 * s, h(x + 21) + 14),
                        1.87,
                        1.7,
                        "593333",
                    )
        if j % 4 == 0:
            m.tower(x, -15, h(x) + 13, 6, [(0, 1.1), (4, 1.4), (5, 1.2)], "!ffd159")
    for s in [-1, 1]:
        for x in [-301, -246, 246, 301]:
            m.box(x, 15 * s, 0, 8, 7, h(x) + 46, "5a2c2d")
            m.box(x, 15 * s, h(x) + 44, 10, 9, 3, "f59a38")
        for x in range(-246, 246, 12):
            f = lambda x: 55 + 0.00109 * x * x
            m.beam((x, 15 * s, f(x)), (x + 12, 15 * s, f(x + 12)), 2.35, 2.3, "4c2631")
            m.beam((x, 15 * s, h(x)), (x, 15 * s, f(x)), 0.94, 0.97, "713728")
    for x in [-308, 308]:
        m.tower(
            x,
            0,
            0,
            8,
            [(0, 86), (55, 68), (75, 72), (81, 65)],
            ["b04629", "ea6935", "ff9942"],
            0.13,
            0.14,
        )
    return m


def arc(k):
    m = Kit(187)
    for s in (-1, 1):
        for j in range(13):
            x = s * (196 + m.r.uniform(-29, 53))
            y = m.r.uniform(-93, 77)
            h = m.r.uniform(37, 156)
            m.tower(
                x,
                y,
                0,
                6,
                [(0, 21), (0.79 * h, 17, 17, -16 * s), (h, 1.2, 1.7, -23 * s)],
                ["1e6cd2", "78efff"],
                j,
            )
    rings = []
    for j in range(29):
        a = j * pi / 28
        r = m.r.uniform(23, 39)
        rings.append(
            [
                (
                    (218 + cos(b) * r) * cos(a),
                    r * 1.52 * sin(b),
                    (267 + r * cos(b)) * sin(a),
                )
                for b in [l * tau / 8 for l in range(8)]
            ]
        )
    m.shell(rings, ["2e91e5", "488ded", "61cef8", "3eabea"] * 7)
    for j in range(31):
        a = m.r.uniform(0.61, 2.53)
        x = 206 * cos(a)
        z = 253 * sin(a)
        h = m.r.uniform(16, 54)
        m.tower(
            x,
            m.r.uniform(-21, 21),
            z - h,
            6,
            [(0, 0.54), (0.71 * h, 8), (h, 10)],
            ["!60eeff", "97ecff"],
        )
    return m


def geode(seed):
    m = Kit(seed)
    for j in range(21):
        a = j * 2.4
        x = 34 * cos(a)
        y = 33 * sin(a)
        h = m.r.uniform(19, 111)
        m.tower(x, y, 0, 6, [(0, 15), (h - 5, 13), (h, 11)], ["362135", "743341"], 0.3)
        if j % 3 == 0:
            m.tower(x, y, h - 0.4, 6, [(0, 9), (0.9, 8)], "!ff4512")
    return m


def populate(sc, i):
    meshes = {}

    def add(key, build, x, y, z, s=1, yaw=0):
        if key not in meshes:
            meshes[key] = make(key, build())
        o = bpy.data.objects.new(key, meshes[key])
        sc.collection.objects.link(o)
        o.location = (-x, -y, z)
        o.rotation_euler.z = yaw
        o.scale = (s, s, s)

    r = random.Random(878 + i)
    if i == 0:
        for j in range(91):
            s = (-1) ** j
            y = 50 + j * 22
            x = shore(0, y, s) + s * r.uniform(28, 114)
            if y < 201 and s == 1:
                x += 201 * (1 - y / 238) ** 2
            add(
                "Blade" + str(j % 4),
                lambda j=j: wildflowers(j % 4),
                x,
                y,
                8,
                r.uniform(0.79, 1.38),
                r.random() * 3.0,
            )
        for j in range(32):
            x = r.choice([-1, 1]) * r.uniform(74, 379)
            add(
                "Blade" + str(j % 4),
                lambda j=j: wildflowers(j % 4),
                x,
                -r.uniform(231, 437),
                0.32,
                0.81,
                r.random() * 3.0,
            )
    if i in (0, 1, 3):
        for j in range(13):
            add(
                "FlightBird",
                birds,
                (-1) ** j * (32 + abs(j - 5) * 22),
                358 + abs(j - 5) * 28 + 655 * (j > 8),
                159 + 12 * cos(j * 3),
                r.uniform(0.71, 1.18),
                -0.35,
            )
    if i == 1:
        add("Crossing", bridge, 0, 865, 0)
        for j in range(80):
            y = r.uniform(40, 1850)
            s = (-1) ** j
            x = shore(1, y, s) + s * r.uniform(25, 221)
            add("CactusSmall", scrub, x, y, 8, r.uniform(0.47, 1.43), j)
    if i == 2:
        add("PolarSpan", lambda: arc(1), 0, 927, 0)
    if i == 3:
        for j, (x, y, *_) in enumerate(JUMPS):
            add("Spinner" + str(j), dolphin, x, y, 0)
    if i == 4:
        for j in range(13):
            add(
                "Geode" + str(j % 3),
                lambda j=j: geode(j),
                (-1) ** j * r.uniform(170, 242),
                190 + j * 162,
                7,
                r.uniform(0.54, 1.28),
                j,
            )
    if i == 5:
        for j in range(45):
            add(
                "LanternFlock",
                lanterne,
                (-1) ** j * r.uniform(133, 267),
                r.uniform(170, 1730),
                r.uniform(110, 447),
                r.uniform(0.09, 0.24),
            )
        for j in range(5):
            add(
                "SunKoi",
                lambda: fish(True),
                (-1) ** j * 133,
                410 + j * 284,
                170 + 42 * sin(2.4 * j),
                1.14 + 0.52 * cos(3 * j),
                pi if j % 2 == 0 else 0,
            )

        def cherry():
            m = Kit(31)
            blossom(m, 0, 0, 101)
            return m

        for x, y, z in [
            (-315, 445, 72),
            (322, 718, 128),
            (-353, 991, 18),
            (282, 1264, 231),
            (-320, 1537, 96),
        ]:
            for j in [-1, 1]:
                add(
                    "SakuraExtra",
                    cherry,
                    x - 63 * (1 if x > 0 else -1),
                    y + 68 * j,
                    z,
                    0.71 if y < 850 else 0.54,
                    j,
                )


def movement(n, mat, t):
    from trajectories import animate

    m = animate(n, mat, t)
    x, y, _z = m[:3, 3]
    if "FlightBird" in n:
        m[:3, 3] += np.array([-129 + 45 * t, 32 * t, 18 * sin(t * 1.8 + y * 0.01)])
        m = m @ np.array(Matrix.Rotation(0.21 * sin(t * 2.0 + y), 4, "Y"), "f")
    if "SunKoi" in n:
        m[1, 3] += 37 * cos(x + t * 1.1)
        m[0, 3] += 74 * sin(t * 0.74 + y * 0.005)
        m[2, 3] += 29 * sin(t * 1.45 + x)
        m = m @ np.array(Matrix.Rotation(0.34 * cos(t * 1.45 + x), 4, "Y"), "f")
    return m
