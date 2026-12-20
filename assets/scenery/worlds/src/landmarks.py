"""Reusable landmark groups. All dimensions in studs."""

from math import cos, pi, sin, tau

from solids import Kit

wood = "784233"
dark = "342b43"
gold = "ffb538"
white = "fff4d6"
red = "df4033"
teal = "206077"
window = "!ffdc76"


def pine(m, x, y, h, snow=False):
    m.box(x, y, -4, h * 0.1, h * 0.11, h * 0.56, wood)
    colors = (
        ["10495c", "10495c", "10495c"]
        if snow
        else m.r.choice(
            [
                ["16464c", "13705a", "30a461"],
                ["124944", "187650", "78bf3f"],
                ["154459", "136663", "24947b"],
            ]
        )
    )
    for i, c in enumerate(colors):
        r = h * (0.26 - 0.043 * i)
        b = h * (0.14 + i * 0.207)
        m.tower(x, y, b, 7, [(0, r), (0.46 * h, 0.04 * r)], c, 0.43 * i, 0.09)
        if snow:
            m.tower(
                x,
                y,
                b,
                7,
                [(0.066 * h, r * 0.99), (0.47 * h, 0.035 * r)],
                "e1faff",
                0.43 * i,
                0.05,
            )


def palm(m, x, y, h):
    s = m.r.choice([-1, 1])
    dx = h * 0.2 * s
    m.tower(
        x,
        y,
        0,
        7,
        [
            (-4, 0.059 * h),
            (0.4 * h, 0.047 * h, 0.047 * h, dx * 0.32),
            (0.73 * h, 0.034 * h, 0.034 * h, dx * 0.84),
            (h, 0.032 * h, 0.032 * h, dx),
        ],
        ["733d32", "935331", "bb763f"],
    )
    for j in range(10):
        a = tau * j / 10 + 1
        u = cos(a)
        v = sin(a)
        l = h * m.r.uniform(0.39, 0.65)

        def p(t, w, z, l=l, u=u, v=v):
            return (x + dx + l * (u * t - v * w), y + l * (v * t + u * w), h + l * z)

        m.shell(
            [
                [p(t, -w, z), p(t, 0, z + 0.08), p(t, w, z), p(t, 0, z - 0.045)]
                for t, w, z in [
                    (0, 0.02, 0),
                    (0.45, 0.17, 0.22 + j % 2 * 0.16),
                    (0.78, 0.115, 0.15 + j % 2 * 0.21),
                    (1, 0.008, -0.1 + j % 2 * 0.27),
                ]
            ],
            ["5cbf32", "a0dc34", "14834b", "22b45a"][j % 4],
        )


def blossom(m, x, y, h):
    m.beam((x, y, -3), (x + 3, y, h * 0.66), h * 0.105, h * 0.12, "5f3154", 6)
    for i in range(5):
        a = tau * i / 5
        u = x + cos(a) * h * 0.24
        v = y + sin(a) * h * 0.23
        m.beam((x, y, h * 0.29), (u, v, h * 0.71), h * 0.05, h * 0.06, "5f3154")
        m.stone(
            u,
            v,
            h * 0.64,
            0.255 * h,
            0.25 * h,
            h * 0.25,
            ["de4699", "ff93bc", "ff6596", "ffb1b8", "f45691"][i],
        )
    m.stone(x, y, 0.81 * h, 0.34 * h, 0.32 * h, 0.28 * h, "ffacc4")


def cactus(m, x, y, h):
    m.tower(
        x, y, 0, 7, [(-3, 0.098 * h), (0.93 * h, 0.098 * h), (h, 0.038 * h)], "378e69"
    )
    for s in (-1, 1):
        a = x + s * h * 0.245
        b = h * (0.5 + s * 0.1)
        m.beam((x, y, b), (a, y, b), 0.126 * h, 0.13 * h, "2c7960", 6)
        m.beam(
            (a, y, b - 0.05 * h), (a, y, b + 0.3 * h), 0.14 * h, 0.13 * h, "69ae58", 6
        )
        m.stone(a, y, b + 0.3 * h, h * 0.06, h * 0.06, 0.097 * h, "ff5774", 5)


def grove(i, k):
    m = Kit(500 + i * 40 + k)
    r = m.r
    for j in range([13, 7, 8, 5, 11, 4][i]):
        x = r.uniform(-63, 63)
        y = r.uniform(-72, 72)
        h = r.uniform(39, 93)
        if i in (0, 2):
            pine(m, x, y, h, i == 2)
        elif i == 1:
            cactus(m, x, y, h * 0.5)
        elif i == 3:
            palm(m, x, y, h)
        elif i == 4:
            m.tower(
                x,
                y,
                -7,
                6,
                [(0, 13), (h, 12, 12, r.uniform(-17, 17)), (h + 3, 9, 9, 0)],
                ["483447", "dd5141" if j % 5 == 1 else "795268"],
                j,
                0.15,
            )
        else:
            blossom(m, x, y, h)
    return m


def chalet(m, x, y, z, w, d, c, roof, snow):
    h = w * 0.69
    m.box(x, y, z, w, d, h, c)
    m.box(x, y, z - 2, w * 1.04, d + 2, 5, dark)
    m.shell(
        [
            [
                (x - w * 0.5, b, z + h - 1),
                (x + w * 0.5, b, z + h - 1),
                (x, b, z + h + w * 0.424),
            ]
            for b in (y - d * 0.5, y + d * 0.5)
        ],
        c,
    )
    for s in (-1, 1):
        m.beam(
            (x, y, z + h + w * 0.44),
            (x + s * w * 0.61, y, z + h - 0.08 * w),
            d + 10,
            5,
            roof,
        )
        if snow:
            m.beam(
                (x, y, z + h + w * 0.44 + 3),
                (x + s * w * 0.61, y, z + h - 0.08 * w + 3),
                d + 11,
                4,
                "edfaff",
            )
        m.box(
            x + s * w * 0.31,
            y - d * 0.5 - 1,
            z + 0.32 * h,
            w * 0.17,
            3,
            0.32 * h,
            window,
        )
        m.box(
            x + s * w * 0.31,
            y - d * 0.5 - 2.8,
            z + 0.3 * h,
            w * 0.025,
            1,
            0.37 * h,
            wood,
        )
        for t in [-0.31, 0, 0.31]:
            m.box(
                x + s * w * 0.5, y + d * t, z + 0.25 * h, 2, d * 0.16, 0.41 * h, window
            )
        m.box(x + s * w * 0.46, y - d * 0.5 - 1, z, 3, 3, h, white)
    m.box(x, y - d * 0.5 - 1, z, w * 0.28, 3, 0.64 * h, dark)
    m.box(x + w * 0.28, y + d * 0.19, z + h, w * 0.126, 9, 0.5 * w, wood)
    m.box(x + w * 0.28, y + d * 0.19, z + h + 0.45 * w, w * 0.18, 12, 4, white)
    m.box(x, y - d * 0.5 - 1, z + h, w * 0.16, 3, w * 0.14, window)


def farm(snow=False):
    m = Kit()
    chalet(m, 0, 0, 0, 91, 103, red, "344662", snow)
    chalet(m, 101, 39, 0, 57, 79, "ba5246" if snow else "f2b947", teal, snow)
    chalet(m, -84, 76, 0, 52, 61, "448596" if snow else white, "bd4c33", snow)
    m.tower(
        -76,
        0,
        0,
        12,
        [(-3, 19), (58, 19), (61, 21), (75, 6), (78, 3)],
        ["eccba6", wood, "be3644", gold],
    )
    for z in [8, 42, 55]:
        m.tower(-76, 0, z, 12, [(0, 19.5), (2, 19.5)], wood)
    for x in [-111, 68]:
        for j in range(7):
            m.box(x + j * 13, -77, 0, 2, 2, 13, wood)
        for j in [5, 10]:
            m.box(x + 39, -77, j, 83, 2, 1.8, white)
    if not snow:
        for j in range(7):
            m.box(99, -51 + j * 8, 0, 69, 6, 3, "ffbc30" if j % 2 else "ffdb44")
    return m


def mill():
    m = Kit()
    m.tower(
        0,
        0,
        0,
        12,
        [
            (-4, 39),
            (10, 39),
            (12, 36),
            (105, 24),
            (109, 32),
            (118, 32),
            (145, 5),
            (149, 2),
        ],
        ["a17c60", "a17c60", white, wood, red, red, gold],
    )
    for j in range(14):
        a = j * tau / 14
        m.box(cos(a) * 32, sin(a) * 32, 46, 3, 3, 14, wood)
        m.box(cos(a) * 31, sin(a) * 31, 57, 3, 16, 2, wood, a)
    m.tower(0, 0, 44, 14, [(0, 36), (4, 36)], wood)
    for s in (-1, 1):
        m.box(s * 29, 0, 23, 10, 12, 15, teal)
    m.box(0, -34, 0, 19, 6, 27, wood)
    for j in range(4):
        a = tau * j / 4 + 0.63

        def p(r, w, a=a):
            return (cos(a) * r - sin(a) * w, -39, 104 + sin(a) * r + cos(a) * w)

        m.beam(p(0, 0), p(76, 0), 4, 4, wood)
        m.beam(p(21, 8), p(73, 8), 3, 14, white)
        for t in range(20, 77, 11):
            m.beam(p(t, -2), p(t, 17), 4, 2, wood)
        m.beam(p(19, 16), p(76, 16), 4, 2, wood)
    m.beam((0, -48, 104), (0, -18, 104), 18, 18, gold, 10)
    return m


def town(city):
    m = Kit(12)
    for j in range(7):
        x, y = [
            (-106, 85),
            (2, 89),
            (115, 114),
            (-48, 0),
            (60, 0),
            (136, -57),
            (-135, -54),
        ][j]
        w = m.r.randint(52, 85)
        h = (
            [188, 293, 231, 96, 152, 70, 100] if city else [72, 113, 58, 43, 76, 34, 41]
        )[j]
        color = (
            ["355178", "207e9a", "334469"][j % 3]
            if city
            else ["ffb565", "ffd699", "d47748"][j % 3]
        )
        m.box(x, y, 0, w, 66, h, color)
        for k in range(11, h - 4, 17):
            m.box(x, y, k, w + 2, 68, 6, "84dfec" if city else wood)
            for u in [-0.35, -0.12, 0.12, 0.35]:
                m.box(x + u * w, y - 34, k, 7, 2, 8, window if (j + k) % 3 else dark)
        m.box(x, y, h, w + 8, 74, 6, white)
        m.box(x, y, h + 6, w * 0.6, 44, 11, teal if city else "bc5a39")
        m.box(x, y - 42, 14, w * 0.9, 22, 4, "ff6241" if j % 2 else teal)
        if city:
            m.spiral(x, y, h + 16, 4, 48, gold)
    if not city:
        for x in (-19, 19):
            for y in (-19, 19):
                m.box(x, y - 102, 0, 6, 6, 82, wood)
            m.beam((x, -121, 5), (-x, -121, 75), 3, 4, wood)
        m.tower(
            0,
            -102,
            74,
            12,
            [(0, 28), (6, 28), (8, 25), (43, 25), (45, 30), (61, 4)],
            [wood, white, "ce4431", white, teal],
        )
    else:
        m.box(52, 102, 157, 92, 28, 21, teal)
        m.box(52, 102, 172, 92, 31, 4, window)
    return m


def arch():
    m = Kit()
    for j in range(13):
        a = (j + 0.5) * pi / 13

        def p(t, r, y):
            return (cos(t) * r, y, sin(t) * r * 1.17 - 7)

        thick = 174 + m.r.randrange(0, 23)
        m.shell(
            [
                [p(t, 113, -32), p(t, thick, -44), p(t, thick, 44), p(t, 113, 32)]
                for t in (a - 0.124, a + 0.124)
            ],
            ["cd572e", "eb7934", "ff9c45"][j % 3],
        )
    for s in [-1, 1]:
        m.tower(
            s * 156,
            0,
            -6,
            9,
            [(0, 84), (66, 67), (80, 54), (92, 59), (113, 40)],
            ["a23c28", "db5930", "ffad57", "f48331"],
            0.45,
            0.16,
        )
    return m


def beacon(polar=False):
    m = Kit()
    m.tower(
        0,
        0,
        0,
        12,
        [
            (-7, 44),
            (15, 39),
            (18, 34),
            (55, 29),
            (91, 25),
            (128, 22),
            (155, 21),
            (162, 33),
            (167, 33),
            (170, 19),
            (195, 19),
            (199, 27),
            (218, 4),
            (228, 2),
        ],
        [
            "716271",
            wood,
            white,
            red,
            white,
            red,
            teal,
            dark,
            white,
            "!fff589",
            teal,
            red,
            gold,
        ],
    )
    for j in range(12):
        a = tau * j / 12
        x = cos(a)
        y = sin(a)
        m.box(x * 30, y * 30, 167, 2, 2, 14, white)
        m.box(x * 30, y * 30, 179, 2, 17, 2, white, a)
        m.box(x * 19, y * 19, 168, 2, 2, 30, teal)
    for z in [33, 69, 104, 144]:
        m.box(0, -(36 - z * 0.103), z, 9, 6, 13, teal)
    chalet(m, 69, -4, 0, 64, 69, red, teal, polar)
    if polar:
        for j in range(3):
            m.box(-60 - j * 22, 20, 0, 18, 53, 23, "eb6334")
            m.box(-60 - j * 22, 20, 23, 21, 57, 5, white)
        m.stone(-85, 20, 49, 33, 34, 39, "b5e3fc", 11)
    return m


def sail():
    m = Kit()
    m.tower(
        0,
        0,
        -3,
        8,
        [(0, 9, 25), (12, 16, 43), (16, 16, 43), (17, 14, 40), (19, 14, 40)],
        [teal, white, red, wood],
        0.1,
    )
    m.box(0, 0, 10, 2, 2, 81, wood)
    for j in range(2):
        m.shell(
            [
                [(x, 0, 24), (x, 0, 88 - j * 15), (x + (-1 if j else 1) * 26, -19, 24)]
                for x in [-1.0, 1.0]
            ],
            white if j else "ff8240",
        )
    return m
