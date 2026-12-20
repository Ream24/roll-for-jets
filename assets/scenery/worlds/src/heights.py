from itertools import pairwise

from landmarks import *


def shrine():
    m = Kit()
    for j in range(5):
        m.box(0, 0, j * 6, 211 - j * 10, 163 - j * 10, 6, white if j < 4 else gold)
    for x in range(-72, 73, 36):
        for y in [-50, 48]:
            m.tower(
                x,
                y,
                30,
                8,
                [(0, 14), (7, 13), (10, 9), (87, 8), (94, 14), (100, 14)],
                [white, gold, "fff0cd", gold, white],
            )
    for s in [-1, 1]:
        m.box(s * 65, 0, 33, 13, 91, 92, "be4c6a")
        m.box(s * 52, 0, 33, 7, 92, 92, gold)
    m.box(0, 0, 130, 189, 136, 9, gold)
    for j in range(3):
        z = 139 + j * 39
        w = 110 - j * 21
        for sign in [-1, 1]:
            m.beam((0, 0, z + 40), (sign * w, 0, z), 153 - j * 29, 12, "273369")
            m.beam(
                (sign * w, 0, z), (sign * (w + 15), 0, z + 10), 154 - j * 29, 10, gold
            )
            m.beam(
                (0, -78 + j * 14, z + 38), (sign * w, -78 + j * 14, z - 1), 5, 7, gold
            )
        m.box(0, 0, z, w, 85 - j * 18, 35, "942f58")
        m.box(0, 0, z + 7, w + 1, 89 - j * 18, 12, window)
    m.spiral(0, 0, 252, 11, 54, gold)
    return m


def crystal(m, x, y, z, h, r, dx, dy, i):
    colors = [
        ["1572c1", "20cbff", "bcffff"],
        ["56223d", "ff5127", "!ffbc33"],
        ["7c4ade", "ee6fff", "!fff5ce"],
    ][i]
    m.tower(
        x,
        y,
        z,
        6,
        [
            (-6, r * 0.77),
            (0.17 * h, r, r, 0.17 * dx, 0.17 * dy),
            (0.71 * h, 0.84 * r, 0.84 * r, 0.71 * dx, 0.71 * dy),
            (h, 1.3, 1.3, dx, dy),
        ],
        colors,
        0.1,
    )


def shard(i):
    m = Kit()
    for j in range(7):
        a = tau * j / 6
        r = 0 if j == 6 else 38
        crystal(
            m,
            cos(a) * r,
            sin(a) * r,
            0,
            209 if j == 6 else 78 + (j * 47 % 70),
            38 if j == 6 else 18,
            cos(a) * r * 1.17 - 9,
            sin(a) * r * 1.3,
            i,
        )
    return m


def summit(i, k):
    m = Kit(79 + k)
    colors = [
        ["345271", "577388", "96aab5", "f3ffff"],
        ["903737", "c7532d", "f07638", "ffb85b"],
        ["173766", "3060a0", "79c7e9", "eeffff"],
        ["145662", "287770", "278045", "81c52a"],
        ["2b223d", "473045", "894149", "fd6631"],
        ["593892", "8757af", "c067a6", "ff82ad"],
    ][i]
    if i == 1:
        m.tower(
            0,
            0,
            -12,
            10,
            [
                (0, 268),
                (72, 196),
                (104, 187),
                (122, 154),
                (235, 133),
                (261, 119),
                (276, 147),
                (293, 147),
                (382, 133),
                (409, 140),
                (418, 123),
            ],
            [colors[t] for t in (0, 1, 2, 1, 0, 2, 3, 2, 1, 3)],
            0.11,
            0.22,
        )
    elif i == 3:
        m.tower(
            0,
            0,
            -8,
            10,
            [(0, 179), (90, 157), (290, 130), (358, 91), (376, 81), (389, 45)],
            [colors[0], colors[1], "448960", colors[2], colors[3]],
            0.3,
            0.24,
        )
        for j in range(8):
            a = tau * j / 8
            m.stone(
                cos(a) * 45, sin(a) * 45, 376, 43, 42, 37, ["348b3e", "78bd32"][j % 2]
            )
    elif i == 5:
        m.tower(
            0,
            0,
            0,
            9,
            [
                (-336, 9, 10, 22),
                (-207, 79, 71, 22),
                (-66, 137),
                (-32, 145),
                (-27, 158),
                (-7, 151),
                (0, 142),
            ],
            [*colors[:3], gold, "4a9e85", "82d67e"],
            0.7,
            0.1,
        )
        for j in range(5):
            a = tau * j / 5
            m.stone(cos(a) * 93, sin(a) * 95, -111, 32, 39, 68, colors[0])
        for x in [-35, 36]:
            m.tower(
                x,
                -134,
                -3,
                7,
                [(-347, 9, 7, 0, -32), (-59, 14, 9, 0, -14), (-6, 21, 19), (5, 23, 20)],
                ["a092ff", "67deff", "b6fbff"],
            )
            m.stone(x, -156, -341, 41, 38, 27, "eddfff")
    else:
        lean = m.r.choice([1, -1]) * m.r.randint(36, 102)
        n = 9
        q = [m.r.uniform(0.73, 1.26) for _ in range(n)]
        rings = []
        for z, r, dx in [
            (-25, 350, 0),
            (129, 265, 14),
            (257, 155, lean * 0.48),
            (331, 121, lean * 0.63),
            (515, 10, lean),
        ]:
            rings.append(
                [
                    (
                        dx + cos(a * tau / n) * q[a] * r,
                        sin(a * tau / n) * q[a] * r * 0.87,
                        z + (a % 2 * 69 - 31 if z == 331 else 0),
                    )
                    for a in range(n)
                ]
            )
        m.shell(rings, colors)
    return m


def volcano():
    m = Kit()
    m.tower(
        0,
        0,
        -13,
        15,
        [(0, 378), (102, 247), (221, 171), (330, 107), (361, 91), (367, 81)],
        ["36223b", "482640", "642a3a", "d94123", "!ffae16"],
        0.28,
        0.08,
    )
    for j in range(14):
        a = j * tau / 14
        points = [
            (r * cos(t), r * sin(t), z)
            for r, z, t in [
                (82, 350, a),
                (114, 313, a + 0.03),
                (156, 244, a - 0.07),
                (205, 176, a + 0.05),
                (266, 92, a),
                (372, 3, a + 0.18),
            ]
        ]
        for p, q in pairwise(points[: 3 + j % 4]):
            m.beam(p, q, 10 + j % 3 * 5, 13, "!ff6a13", 6)
    for j in range(10):
        h = 35 + j * 6
        m.stone(
            21 * j,
            0,
            365 + j * 46,
            h * 1.45,
            h,
            h,
            [
                "ff8036",
                "f44429",
                "a7353c",
                "712b44",
                "68314b",
                "643550",
                "643550",
                "703856",
                "773d5b",
                "8f4862",
            ][j],
        )
    for j in range(34):
        a = tau * j / 34
        r = m.r.uniform(50, 191)
        h = m.r.uniform(361, 527)
        m.stone(r * cos(a), r * sin(a), h, 5, 7, 11, "!ffb125", 5)
    return m


def foundry():
    m = Kit()
    for j in range(3):
        x = j * 92 - 92
        z = 156 + j * 38
        m.tower(
            x,
            0,
            0,
            8,
            [
                (-3, 50),
                (20, 46),
                (34, 46),
                (39, 40),
                (91, 38),
                (105, 35),
                (118, 35),
                (z, 27),
                (z + 6, 32),
                (z + 17, 30),
                (z + 21, 28),
            ],
            [
                "37314c",
                "b16542",
                "!ff8733",
                "503447",
                "c34431",
                "5e3a4b",
                "382b49",
                "ff6d28",
                "703449",
                "!ffaf23",
            ],
        )
        for a in range(8):
            m.box(
                x + cos(tau * a / 8) * 38,
                sin(tau * a / 8) * 38,
                41,
                6,
                6,
                41,
                "!ff9623",
            )
        for d in (-64, 64):
            m.beam((x, d, 0), (x, 0, 84), 17, 17, "ad5040", 6)
    for j in range(3):
        m.beam((-146, -56, 19 + j * 14), (146, -56, 19 + j * 14), 12, 12, "d7743a", 8)
    return m


def balloon(i):
    m = Kit()
    c = ["ef493c", "ffa942", "ed395e", "ff7540", "ff7617", "ff6199"][i]
    n = 14
    m.tower(0, 0, 27, n, [(0, 9), (32, 30), (54, 34), (75, 27), (88, 9), (90, 5)], c)
    for j in range(n // 2):
        a = tau * j * 2 / n

        def p(r, z, t):
            return (r * cos(t), r * sin(t), z)

        m.shell(
            [
                [
                    p(r - 2, z, a),
                    p(r + 1, z, a),
                    p(r + 1, z, a + tau / n),
                    p(r - 2, z, a + tau / n),
                ]
                for r, z in [(9, 27), (30, 59), (34, 81), (27, 102), (9, 115)]
            ],
            white if i != 5 else gold,
        )
    for x in [-6, 6]:
        for y in [-6, 6]:
            m.beam((x, y, 4), (1.2 * x, 1.2 * y, 30), 1, 1, wood)
    m.box(0, 0, 0, 16, 16, 11, wood)
    m.box(0, 0, 9, 18, 18, 3, gold)
    m.box(0, 0, 15, 5, 5, 9, window)
    return m
