"""Small clusters for the middle distance and features visible while banking."""

from landmarks import *


def field():
    m = Kit(60)
    for j in range(8):
        x = j * 10 - 35
        m.box(x, 0, 0, 8, 109, 3, "f1a625" if j % 2 else "ffcd23")
        for k in range(7):
            m.box(
                x,
                m.r.uniform(-53, 53),
                3,
                m.r.uniform(3, 8),
                5,
                m.r.uniform(2, 7),
                "ffeb61",
            )
    for s in [-1, 1]:
        for j in range(6):
            m.box(s * 47, j * 22 - 55, 0, 2, 2, 13, white)
        for z in [4, 9]:
            m.box(s * 47, 0, z, 2, 112, 2, white)
    return m


def blooms():
    m = Kit(120)
    for j in range(23):
        x = m.r.uniform(-49, 49)
        y = m.r.uniform(-21, 21)
        m.stone(x, y, 0.5, 6, 6, 5, "53a52c", 5)
        m.stone(
            x, y, 5, 3.8, 3.8, m.r.uniform(3, 6), [white, "ff5043", "ffcb16"][j % 3], 5
        )
    return m


def dish():
    m = Kit(3)
    m.tower(
        0,
        0,
        0,
        10,
        [(-6, 56), (19, 49), (25, 42), (57, 41), (62, 48), (67, 49)],
        ["31426b", "ff6d36", "bb413c", window, white],
    )
    m.box(0, 0, 67, 46, 47, 45, "405689")
    for s in (-1, 1):
        m.beam((0, -20, 74), (s * 48, -20, 126), 9, 12, "eb5137")
        m.beam((s * 48, -20, 126), (s * 48, 27, 126), 11, 11, "365177")
    # Tilted parabolic reflector with thickness at the lip
    n = 18

    def p(a, r, h):
        return (
            r * cos(a),
            r * sin(a) * 0.59 - h * 0.807,
            119 + r * sin(a) * 0.807 + h * 0.59,
        )

    for j in range(n):
        a = tau * j / n
        b = tau * (j + 1) / n
        for r, q, h, u in [(1, 38, 0, 8), (38, 84, 8, 37)]:
            m.shell(
                [
                    [p(t, r, h - 5), p(t, q, u - 5), p(t, q, u), p(t, r, h)]
                    for t in (a, b)
                ],
                "b3d5fc" if j % 3 else white,
            )
        if j % 3 == 0:
            m.beam(p(a, 79, 33), p(0, 0, 89), 2, 2, "304771")
    m.beam(p(0, 0, 80), p(0, 0, 98), 19, 19, "fd482f", 8)
    m.stone(*p(0, 0, 100), 6, 6, 5, window)
    for s in (-1, 1):
        chalet(m, s * 96, 35, 0, 55, 89, "c73a43", teal, True)
        m.tower(
            s * 94,
            124,
            0,
            6,
            [(0, 7), (70, 5), (132, 4), (172, 2), (179, 2)],
            ["cf3c2b", white, "ce4433", window],
        )
    return m


def curtain():
    m = Kit()
    for j, c in enumerate(["!47ffcb", "!21d4cc", "27a3c6", "4361b9"]):
        rows = []
        for k in range(57):
            u = k / 56
            x = -1176 + u * 2352
            y = 110 * sin(u * tau * 2.7) + 24 * sin(u * tau * 8) + u * 495
            h = 512 + 58 * sin(2 * tau * u) + 23 * sin(5 * tau * u)
            q = 32 + 24 * cos(3 * u * tau + 0.4)
            z = h + q * j
            rows.append([(x, y, z), (x, y + 11, z), (x, y + 11, z + q), (x, y, z + q)])
        m.shell(rows, c)
    return m


def floes(i, k):
    from routes import L, shore

    m = Kit(42 + k)
    for j in range(57 if i == 2 else 32):
        y = m.r.uniform(45, L - 45)
        s = m.r.choice([1, -1])
        x = shore(i, y, s) - s * m.r.uniform(12, 89)
        w = m.r.uniform(13, 48)
        m.tower(
            x,
            y,
            0,
            6,
            [
                (-6, w, w * 0.82),
                (m.r.uniform(1, 4), w * 0.95, w * 0.84),
                (6, w * 0.83, w * 0.73),
            ],
            ["74d6fd", m.r.choice(["aee9ff", "d1f6ff", "edfcff"])]
            if i == 2
            else ["90262c", "3c2438"],
            j,
            0.23,
        )
    return m


def cay():
    m = Kit(86)
    m.tower(
        0,
        0,
        -6,
        11,
        [(0, 127, 81), (7, 105, 73), (15, 88, 56), (19, 72, 48), (22, 49, 34)],
        ["72f6e8", "f8de97", "fff0b0", "80cb3e"],
        0.2,
        0.1,
    )
    palm(m, 0, 0, 92)
    m.v = [(x, y, z + 20) if j >= 55 else (x, y, z) for j, (x, y, z) in enumerate(m.v)]
    for s in (-1, 1):
        t = Kit(59 + s)
        palm(t, 0, 0, 65 + s * 10)
        add = len(m.v)
        m.v.extend([(x + s * 44, y + 8, z + 16) for x, y, z in t.v])
        m.f.extend([tuple(a + add for a in f) for f in t.f])
        m.m.extend(t.m)
        m.stone(65 * s, 0, 13, 19, 21, 18, "297966")
    return m


def lanterne():
    m = Kit()
    m.tower(
        0,
        0,
        0,
        8,
        [
            (0, 8),
            (12, 4),
            (16, 14),
            (20, 19),
            (31, 26),
            (62, 26),
            (76, 17),
            (80, 20),
            (90, 4),
            (95, 1),
        ],
        [
            "fa605b",
            gold,
            "691a56",
            "fc3b45",
            "!ffab46",
            "ff6747",
            "731b52",
            gold,
            window,
        ],
    )
    for j in range(8):
        a = tau * j / 8
        m.beam(
            (26 * cos(a), 26 * sin(a), 30),
            (26 * cos(a), 26 * sin(a), 64),
            3,
            3,
            "ba3b42",
        )
    return m
