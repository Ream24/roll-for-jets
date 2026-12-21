"""Windmill Vale airfield. Local kit coordinates are right, forward and up."""

from math import cos, pi, sin, tau

from landmarks import pine
from solids import Kit

navy = "183457"
ink = "19273b"
azure = "397599"
glass = "3bc2e3"
red = "e94836"
ivory = "fff4d8"
orange = "ff902d"
lemon = "ffd240"
ice = "b3dae6"
lamp = "!fff2b0"
cyan = "!74f7ff"
slate = "56728a"
road = "627580"
wood = "844b35"


def rect(m, x, y, z, w, d, h, b, c):
    u = w / 2
    v = d / 2
    m.shell(
        [
            [
                (x + i, y + j, z + k)
                for i, j in [
                    (-u + b, -v),
                    (u - b, -v),
                    (u, -v + b),
                    (u, v - b),
                    (u - b, v),
                    (-u + b, v),
                    (-u, v - b),
                    (-u, -v + b),
                ]
            ]
            for k in (0, h)
        ],
        c,
    )


def tower():
    m = Kit()
    rect(m, 0, 0, -9, 88, 68, 12, 8, slate)
    rect(m, 0, 0, 3, 69, 55, 18, 6, ivory)
    for s in (-1, 1):
        m.box(0, s * 27.5, 9, 47, 1, 7, navy)
        m.box(s * 34.5, 0, 9, 1, 36, 7, navy)
        for k in range(-3, 4):
            m.box(k * 6.5, s * 28.3, 10, 5.6, 0.8, 5, glass)
            if abs(k) < 3:
                m.box(s * 35.2, k * 6.5, 10, 0.8, 5.6, 5, glass)
        m.box(0, s * 29, 3, 12, 3, 11, ink)
        m.box(0, s * 31, 12, 18, 6, 2, orange)
        m.box(0, s * 30.7, 3, 9, 0.6, 8, azure)
        m.box(0, s * 31.1, 3, 0.44, 0.2, 8, ivory)
    rect(m, 0, 0, 21, 74, 60, 3, 7, navy)
    rect(m, 0, 0, 24, 71, 58, 1.3, 7, orange)

    def shaft(rows, colors):
        m.tower(0, 0, 0, 12, rows, colors, pi / 12)

    shaft(
        [
            (25, 23),
            (33, 19),
            (36, 19),
            (39, 16),
            (86, 14),
            (91, 19),
            (94, 20),
            (98, 27),
            (102, 28),
            (104, 31),
            (106, 31),
        ],
        [navy, orange, slate, ivory, red, navy, ivory, orange, navy, ivory],
    )
    for j in range(6):
        a = tau * j / 6
        x = cos(a)
        y = sin(a)
        m.beam((15.6 * x, 15.6 * y, 37), (13.7 * x, 13.7 * y, 87), 4, 4, navy)
        for k in range(4):
            r = 17.3 - k * 0.42
            m.box(x * r, y * r, 42 + k * 11, 1.3, 1.5, 7, cyan, a)
    for j in range(24):
        a = tau * j / 24
        m.box(29 * cos(a), 29 * sin(a), 106, 0.76, 0.76, 5, orange)
        m.box(29 * cos(a), 29 * sin(a), 110, 0.86, 7.77, 0.75, ivory, a)
    shaft(
        [
            (106, 20),
            (108, 21),
            (122, 25),
            (124, 28),
            (126, 28),
            (128, 25),
            (130, 19),
            (132, 15),
        ],
        [navy, glass, navy, orange, ivory, navy, ivory],
    )
    for j in range(12):
        a = tau * j / 12 + pi / 12
        m.beam(
            (20 * cos(a), 20 * sin(a), 107),
            (25 * cos(a), 25 * sin(a), 123),
            1.85,
            1.96,
            navy,
        )
    shaft([(132, 9), (135, 9), (138, 6), (141, 6)], [red, ivory, navy])
    for j in (-1, 1):
        m.beam((j * 4, 0, 139), (j * 8, 0, 148), 1.4, 1.8, slate)
        m.beam((j * 9, 10, 128), (j * 9, 10, 152 + j * 4), 1.3, 1.3, navy, 7)
        m.stone(j * 9, 10, 152 + j * 4, 1.44, 1.44, 2, "!ff4133")
    # Tilted radar array, with actual slats and a braced rear spine.
    for j in range(-8, 9):
        x = j * 2
        m.beam((x, -2, 143), (x, 2, 153), 1.66, 1.12, ivory if abs(j) < 6 else red)
    for y, z in [(-2, 143), (2, 153)]:
        m.box(0, y, z, 35, 1.5, 1.6, navy)
    m.box(0, 1.3, 148, 34, 2, 1.1, slate)
    return m


def orchard():
    m = Kit(71)
    for i, (x, y) in enumerate([(0, 2), (-9, -5), (7, -6)]):
        h = [27, 18, 15][i]
        m.tower(x, y, -1, 6, [(0, 1.63), (h * 0.63, 1.28), (h * 0.8, 0.8)], wood)
        for j in range(4):
            a = tau * j / 4 + i
            u = x + h * 0.2 * cos(a)
            v = y + h * 0.2 * sin(a)
            m.beam((x, y, h * 0.36), (u, v, h * 0.63), 1.6, 1.6, wood, 6)
            m.stone(
                u,
                v,
                h * 0.58,
                0.24 * h,
                0.26 * h,
                0.29 * h,
                ["329357", "64bf3c", "3caa51", "88c935"][j],
            )
        m.stone(x, y, 0.76 * h, 0.33 * h, 0.31 * h, 0.33 * h, "a2d834")
    return m


def garden():
    m = Kit(65)
    rect(m, 0, 0, 0, 16, 42, 1.39, 3, navy)
    rect(m, 0, 0, 1.35, 16.3, 42.4, 0.78, 3, ivory)
    rect(m, 0, 0, 2.1, 14.4, 40.5, 0.51, 3, "77b941")
    pine(m, 0, 4, 27)
    for j in range(10):
        y = j * 3.69 - 16.6
        for s in (-1, 1):
            x = s * 4.77
            m.stone(x, y, 2.94, 2.4, 2.9, 2.71, ["17845a", "399a38"][j % 2], 6)
            if j % 2 == 0:
                for k in [-1, 1]:
                    m.stone(
                        x + k,
                        y,
                        5.11,
                        0.79,
                        0.78,
                        0.87,
                        red if (k + j) % 3 else lemon,
                        5,
                    )
    for s in [-1, 1]:
        m.box(0, s * 18.5, 2.65, 7, 1.91, 1, wood)
        m.box(0, s * 16.91, 3.54, 7, 0.6, 1.63, wood)
        for x in [-2.7, 2.7]:
            m.box(x, s * 17.82, 2.31, 0.45, 2.31, 1.84, navy)
    return m


def fence():
    m = Kit()
    for x in range(-36, 37, 12):
        m.box(x, 0, -0.52, 1.3, 1.3, 6, wood)
        m.box(x, 0, 5.26, 1.48, 1.48, 0.65, ivory)
    for z in [1.73, 3.83]:
        m.box(0, -0.65, z, 73, 0.79, 0.95, ivory)
    return m


def petals(m, x, y, z, s, c):
    m.tower(x, y, z, 5, [(-s, 0.37 * s), (0, 1.14 * s), (0.8 * s, 0.29 * s)], c)


def strip():
    m = Kit(24)
    for j in range(16):
        x = -30 + j * 4
        m.tower(
            x,
            m.r.uniform(-1.3, 1.3),
            0,
            5,
            [(-0.3, 2.9), (1.4, 3.59), (m.r.uniform(2, 4), 1.69)],
            ["44883c", "1e8e4a", "5fae32"][j % 3],
        )
        for k in [-1, 1]:
            petals(m, x + k, 1.87 * k, 2.64, 1.12, [red, lemon, ivory][j % 3])
    return m


def tow():
    m = Kit()

    def tire(x, y, r):
        s = 1 if y > 0 else -1
        for d, w, a, c in [
            (0, 1.26, r, ink),
            (0.68, 0.3, r * 0.59, slate),
            (0.87, 0.24, r * 0.32, ivory),
        ]:
            m.beam(
                (x, y + s * (d - w / 2), r),
                (x, y + s * (d + w / 2), r),
                a * 2,
                a * 2,
                c,
                10,
            )

    rect(m, -6, 0, 1.13, 13.3, 6.6, 2.5, 0.75, orange)
    rect(m, -6, 0, 3.57, 12.7, 6.36, 0.41, 0.62, ivory)
    rect(m, -4.41, 0, 3.95, 6.1, 5.99, 3.76, 0.36, navy)
    for s in [-1, 1]:
        for x in [-10.2, -2.36]:
            tire(x, s * 3.29, 1.62)
        m.box(-4.37, s * 3.01, 4.67, 4.97, 0.14, 2.56, glass)
        m.box(-7.52, 0, 4.68, 0.22, 4.95, 2.55, glass)
        m.box(-10, s * 3.26, 2.31, 3.68, 0.15, 0.61, navy)
        m.box(-12.72, s * 2.15, 2.8, 0.46, 1.39, 0.76, lamp)
    rect(m, -4.42, 0, 7.71, 6.64, 6.46, 0.71, 0.37, ivory)
    m.tower(-4.5, 0, 8.41, 8, [(0, 0.73), (0.32, 0.68), (1.2, 0.54)], [ink, "!ff9824"])
    m.box(2.12, 0, 1.53, 5.77, 0.83, 0.68, ink)
    rect(m, 10, 0, 1.62, 13, 7.1, 1, 0.67, navy)
    for s in [-1, 1]:
        for x in [5.91, 14.09]:
            tire(x, s * 3.26, 1.4)
    for j in range(3):
        x = 6 + j * 4
        rect(m, x, 0, 2.62, 3.75, 6, 3.32, 0.29, ["d98336", red, "31789b"][j])
        for a in [-1, 1]:
            m.box(x + a * 1.03, 0, 2.65, 0.45, 6.13, 3.44, ivory)
    return m


def depot():
    m = Kit()
    rect(m, 0, 0, -6, 87, 46, 7, 4, slate)
    for j in range(3):
        x = (j - 1) * 27
        m.tower(
            x,
            1,
            1,
            14,
            [
                (0, 12),
                (3, 12),
                (4, 11),
                (13, 11),
                (19, 11),
                (29, 11),
                (31, 12),
                (36, 4),
                (36.6, 4),
            ],
            [navy, red, ivory, red, ivory, navy, ice, red],
        )
        for z in [3.7, 29.8]:
            m.tower(x, 1, z, 14, [(0, 11.57), (1.24, 11.57)], slate)
        m.beam((x, 1, 32), (x, -15, 32), 1.41, 1.41, orange, 8)
        m.beam((x, -15, 32), (x, -15, 3), 1.41, 1.41, orange, 8)
        for i in [-1, 1]:
            m.box(x + i * 1.64, 12, 1, 0.53, 0.62, 33, navy)
        for k in range(12):
            m.box(x, 12.5, 2 + k * 2.64, 3.57, 0.6, 0.51, navy)
    m.beam((-35, -15, 4), (35, -15, 4), 2.42, 2.42, orange, 8)
    return m


def light():
    m = Kit()
    m.tower(
        0,
        0,
        0,
        8,
        [(0, 1.4), (0.75, 1.33), (1, 0.89), (2, 0.78), (2.55, 0.49)],
        [navy, orange, navy, cyan],
    )
    return m


def roadlight():
    m = Kit()
    m.tower(
        0,
        0,
        0,
        8,
        [(0, 1.46), (1, 1.4), (1.5, 0.99), (3.8, 0.87), (4, 0.55), (18, 0.39)],
        [navy, orange, ivory, orange, navy],
    )
    for s in [-1, 1]:
        m.beam((0, 0, 17), (s * 4, 0, 20), 0.81, 0.81, navy)
        rect(m, s * 4, 0, 19.37, 4.31, 2, 0.81, 0.54, navy)
        m.box(s * 4, 0, 19.17, 3.71, 1.75, 0.26, lamp)
    return m
