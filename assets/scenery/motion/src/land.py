"""Cross sections at Z=0 share Windmill Vale's exact water and bank coordinates."""

from math import cos, pi, sin

from airkits import glass, ink, ivory, lamp, navy, orange, rect, red, slate, wood
from routes import THEMES, shore
from solids import Kit


def strips(m, rows, colors, bottom=-12):
    for j, c in enumerate(colors):
        chains = []
        for row in rows:
            x, y, z = row[j]
            u, v, w = row[j + 1]
            chains.append([(x, -y, bottom), (u, -v, bottom), (u, -v, w), (x, -y, z)])
        m.shell(chains, c)


def banks():
    water, shoal, grass, field, sand, slope = THEMES[0][:6]
    # The inlet opens underneath the airstrip, then bends around its east end.
    stations = [
        (shore(0, 0, -1), 0, shore(0, 0, 1), 0, 35, 8),
        (-89, 13, 64, 10, 26, 2.8),
        (-73, 26, 61, 19, 21, 0.29),
        (-39, 44, 74, 28, 15, 0.29),
        (16, 65, 112, 35, 13, 0.29),
        (96, 78, 226, 39, 13, 0.29),
        (213, 86, 403, 43, 14, 0.29),
        (366, 89, 532, 54, 14, 0.29),
        (475, 95, 604, 80, 14, 0.29),
        (518, 109, 631, 117, 15, 0.29),
        (534, 146, 637, 171, 15, 0.27),
        (533, 211, 631, 236, 16, 0.27),
        (543, 282, 659, 286, 16, 0.27),
        (550, 330, 681, 324, 18, 0.27),
        (545, 359, 708, 364, 18, 0.27),
        (510, 407, 741, 405, 21, 8),
        (471, 463, 763, 471, 21, 8),
        (468, 551, 747, 548, 22, 8),
        (493, 623, 717, 617, 23, 8),
        (538, 688, 687, 687, 22, 8),
        (556, 770, 662, 765, 15, 8),
        (545, 889, 693, 887, 17, 8),
        (505, 1000, 641, 1000, 17, 8),
        (552, 1111, 662, 1111, 17, 8),
        (581, 1200, 667, 1200, 17, 8),
    ]
    left = []
    right = []
    channel = []
    for j, (l, z, r, q, w, h) in enumerate(stations):
        hh = 0.44 if j == 0 else 0.282
        surface = 0 if j == 0 else 0.244
        left.append(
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
        right.append(
            [
                (r - w, q, hh),
                (r, q, hh),
                (r + 14, q, 8),
                (r + 68 + w * 0.53, q, 8),
                (max(621, r + 175), q, 8),
                (1200, q, 43),
            ]
        )
        channel.append([(l, z, surface), (r, q, surface)])
    # Keep wet edges entirely below the runway once they cross the center line.
    land = Kit()
    strips(land, left, [slope, field, field, grass, sand, shoal])
    strips(land, right, [shoal, sand, grass, field, slope])
    strips(land, channel, [water])
    return land


def pond():
    m = Kit(213)
    for j in range(73):
        x = m.r.uniform(564, 646)
        z = m.r.uniform(400, 638)
        m.box(x, -z, 0.255, m.r.uniform(4, 23), 1.37, 0.12, "98eeeb")
    for s in [-1, 1]:
        for j in range(17):
            z = m.r.uniform(463, 550)
            m.stone(
                (470 if s == -1 else 747) + m.r.uniform(-12, 10),
                -z,
                3.8,
                6,
                6,
                m.r.uniform(3, 8),
                ["879889", "697c80", "ced1a5"][j % 3],
            )
    return m


def jetty():
    m = Kit()
    for j in range(17):
        m.box(j * 4, 0, 0, 3.77, 14, 1.1, "d7924f")
        for s in [-1, 1]:
            if j % 4 == 0:
                m.tower(
                    j * 4,
                    s * 6,
                    -12,
                    7,
                    [(0, 1.12), (16, 1.12), (16.47, 1.16)],
                    [wood, ivory],
                )
    for s in [-1, 1]:
        m.box(31, s * 4.86, -1, 67, 1.48, 1.28, wood)
        m.box(63, s * 6.14, 4.51, 2, 2, 2, lamp)
    return m


def boat():
    m = Kit()
    m.tower(
        0,
        0,
        -1,
        8,
        [(0, 6, 12), (4.5, 9, 21), (5.4, 9, 21), (5.7, 7, 19)],
        [red, ivory, wood],
    )
    m.box(0, 0, 5.7, 0.74, 0.77, 34, navy)
    for s in [-1, 1]:
        m.shell(
            [
                [(x, 0, 8), (x, 0, 38 if s == 1 else 30), (x + s * 14, 4, 8)]
                for x in [-0.42, 0.42]
            ],
            ivory if s == 1 else orange,
        )
    return m


def arch():
    m = Kit()
    # Open spans between piers. Each voussoir is its own closed wedge.
    for j in range(13):
        t = j * pi / 13
        u = (j + 1) * pi / 13

        def arc(a, r, y):
            return (r * cos(a), y, 28 + r * sin(a))

        m.shell(
            [
                [arc(a, 38, -12), arc(a, 46, -12), arc(a, 46, 12), arc(a, 38, 12)]
                for a in (t, u)
            ],
            ["788693", "92a4ad", "bdc7be"][j % 3],
        )
        x = 46 * cos((t + u) * 0.5)
        height = 28 + 43 * sin((t + u) * 0.5)
        m.box(
            x, 0, height, abs(46 * (cos(t) - cos(u))) + 0.75, 20, 76 - height, "758595"
        )
    for s in [-1, 1]:
        m.box(s * 45, 0, -23, 10, 26, 52, "697987")
        m.box(s * 45, 0, 26, 10, 28, 4, "aabac4")
    m.box(0, 0, 74, 100, 27, 4, "cbbfa5")
    m.box(0, 0, 78, 100, 23, 2, slate)
    for s in [-1, 1]:
        m.box(0, s * 5, 80, 100, 1.38, 1.18, ink)
        m.box(0, s * 12, 79, 100, 1, 1.1, navy)
        m.box(0, s * 12, 83, 100, 0.66, 0.72, ivory)
        for j in range(8):
            m.box(-44 + j * 12.5, s * 12, 79, 0.62, 0.62, 4, ivory)
    return m


def carriage():
    m = Kit()
    rect(m, 0, 0, 2.5, 75, 16, 5.1, 2.72, red)
    rect(m, 0, 0, 7.6, 75, 16, 8.6, 2.72, ivory)
    rect(m, 0, 0, 16.2, 75, 16.6, 2.2, 3.32, red)
    m.box(0, 0, 1.9, 78, 12, 2, ink)
    for s in [-1, 1]:
        for k in range(9):
            m.box(-24 + 6 * k, s * 8, 9.33, 4.86, 0.42, 5.4, navy)
        for t in [-1, 1]:
            m.box(31 * t, s * 8, 5, 4.92, 0.56, 10.7, red)
            m.box(31 * t, s * 8.46, 10, 3.64, 0.52, 4.43, glass)
            for x in [20, 27]:
                m.beam((t * x, s * 3, 2.5), (t * x, s * 6, 2.5), 5, 5, ink, 9)
    m.box(0, 0, 18.3, 25, 10, 1.5, slate)
    return m


def road():
    m = Kit()
    path = [
        (-620, 295, 0.29),
        (-574, 328, 0.3),
        (-524, 359, 0.29),
        (-470, 376, 2.95),
        (-365, 402, 7.33),
        (-230, 446, 8.09),
        (-120, 454, 8.09),
        (28, 473, 8.09),
        (167, 485, 8.09),
        (316, 466, 8.09),
        (422, 510, 8.09),
        (470, 518, 8.09),
    ]
    rows = []
    for x, z, h in path:
        rows.append(
            [(x, z + d, h + q) for d, q in [(-11, 0), (-8, 0.8), (8, 0.8), (11, 0)]]
        )
    strips(m, rows, ["c69e54", "f5cb73", "c69e54"], -2)
    return m
