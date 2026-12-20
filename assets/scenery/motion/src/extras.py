from airkits import cyan, glass, ice, ink, ivory, lamp, navy, orange, rect, red, slate
from solids import Kit


def radar():
    m = Kit()
    rect(m, 0, 0, -8, 44, 43, 11, 4, slate)
    rect(m, 0, 0, 3, 32, 31, 11, 3, ivory)
    rect(m, 0, 0, 14, 34, 33, 2, 4, red)
    for s in (-1, 1):
        m.box(0, s * 15.51, 6, 23, 1, 6, glass)
        m.box(16 * s, 0, 6, 1, 18, 6, navy)
        for t in (-1, 1):
            m.beam((s * 14, t * 14, 16), (s * 8, t * 8, 53), 2.72, 2.72, ivory)
            for k in range(3):
                w = 14 - 2 * k
                m.beam(
                    (s * w, t * w, 16 + k * 12),
                    (-s * (w - 2), t * (w - 2), 28 + k * 12),
                    1.25,
                    1.25,
                    red,
                )
                m.beam(
                    (s * w, t * w, 16 + k * 12),
                    (s * (w - 2), -t * (w - 2), 28 + k * 12),
                    1.25,
                    1.25,
                    red,
                )
                m.box(0, 0, 27 + k * 12, 2 * w - 1, 2 * w - 1, 1.41, navy)
    m.tower(0, 0, 51, 10, [(0, 13), (2, 13), (4, 7), (9, 6)], [red, ivory, navy])
    m.beam((0, -4, 57), (0, 4, 66), 4, 4, slate)
    for j in range(-10, 11):
        x = j * 2.7
        m.beam((x, -4, 61), (x, 4, 75), 2.48, 1.62, red if abs(j) > 7 else ivory)
    m.box(0, -4, 61, 57, 2, 1.46, navy)
    m.box(0, 4, 75, 57, 2, 1.46, navy)
    m.box(0, 0, 68, 57, 3, 1.46, red)
    return m


def loading():
    """Service side of a hangar. Faces positive game Z."""
    m = Kit()
    m.box(0, 0, 1.3, 59, 1.6, 22, navy)
    m.box(0, -0.8, 1, 71, 0.71, 2.4, slate)
    rect(m, 0, -3.6, 0, 36, 9, 1, 2, slate)
    m.box(0, -1.03, 1, 27, 1.3, 15, ink)
    for k in range(10):
        m.box(0, -1.82, 1.1 + k * 1.43, 24, 0.57, 1.34, ice)
    for s in [-1, 1]:
        m.box(s * 13.39, -1.79, 1, 1.72, 1.61, 14.4, orange)
        m.box(21 * s, -1, 6, 11, 0.83, 9, slate)
        for k in range(6):
            m.box(21 * s, -1.61, 6.79 + k * 1.28, 9.7, 0.76, 0.61, ink)
        m.box(21 * s, -1.82, 16, 8, 1, 0.77, lamp)
        m.box(31 * s, -0.6, 0, 2.18, 1.4, 25, navy)
        m.box(31 * s, -1.59, 6, 1.23, 0.7, 12, orange)
    m.box(0, -3.7, 16, 30, 7, 1.31, orange)
    m.box(0, -3.7, 17.29, 30.2, 7.23, 0.66, slate)
    m.box(0, -4, 15.78, 23, 1, 0.31, lamp)
    m.box(0, 0, 23, 56, 1.71, 7.8, navy)
    for j in range(10):
        m.box(-24.6 + j * 5.45, -1.27, 23.98, 4.81, 0.94, 5.67, glass)
    m.box(0, -1.2, 31, 54, 1.5, 0.91, orange)
    for s in [-1, 1]:
        for j in range(3):
            m.box(
                s * (6.5 - j * 0.69),
                -0.2,
                39 - j * 1.51,
                9.1 - j * 1.86,
                1.28,
                1.21,
                navy,
            )
    m.box(0, -0.51, 37.93, 4, 1.63, 4, orange)
    return m


def jetbreak():
    m = Kit(173)
    # The original shallow-water lip reaches .44. Cap the unused seaward
    # runway end above it, without touching the actual takeoff path at Z >= 0.
    m.box(0, 60, -0.41, 50, 120, 0.97, "2c2e32")
    for s in [-1, 1]:
        m.box(s * 23, 60, 0.55, 1, 120, 0.067, "ebebeb")
    for i in range(4):
        m.box(0, 16.75 + 24 * i, 0.55, 2, 12, 0.066, "ebebeb")
    m.box(0, 2.625, 0.55, 2, 5.25, 0.066, "ebebeb")
    for s in [-1, 1]:
        m.box(s * 27, 40, -2, 4, 165, 2.52, slate)
        m.box(s * 29.31, 40, -2, 1.03, 165, 2.55, ivory)
        for j in range(27):
            m.stone(
                s * m.r.uniform(31, 33),
                -40 + j * 6.13,
                -0.52,
                m.r.uniform(2, 5.44),
                m.r.uniform(4.21, 7.22),
                m.r.uniform(1.05, 2.3),
                [slate, "98a59e", "6e8d92"][j % 3],
                6,
            )
        for j in range(7):
            y = 6 + j * 18
            m.tower(
                s * 27.4, y, 0.28, 8, [(0, 1.1), (1, 0.81), (1.72, 0.71)], [ink, cyan]
            )
            m.box(s * 26, y, 0.544, 0.54, 9, 0.089, orange)
        for j in range(4):
            m.box(s * (5 + j * 4.44), 106, 0.632, 2.69, 16, 0.049, ivory)
        m.box(s * 15, 120, -1.9, 30, 3, 2.47, slate)
        for k in range(6):
            m.box(
                s * (2.45 + k * 4.91),
                120,
                0.583,
                3.8,
                1.8,
                0.22,
                orange if k % 2 else ivory,
            )
    return m


def engine():
    m = Kit()
    rect(m, 0, 0, 2, 72, 16, 5.68, 2, red)
    rect(m, 0, 0, 7.68, 69, 16, 8.94, 3.67, ivory)
    rect(m, 0, 0, 16.62, 68, 16.34, 2, 3.98, red)
    m.box(0, 0, 2, 78, 11, 2, ink)
    for s in [-1, 1]:
        for x in [-26, -15, -4, 7, 26]:
            m.box(x, 8.11 * s, 9, 7, 0.54, 6.49, navy)
        for x in [18, 25, -25, -18]:
            m.beam((x, 3 * s, 2.49), (x, 6 * s, 2.49), 5, 5, ink, 10)
        m.box(34.56, 3.39 * s, 9.31, 0.45, 6.31, 5.91, navy)
        m.box(36.26, 4.19 * s, 5.29, 0.71, 2.7, 2.17, lamp)
    m.box(36.56, 0, 3.1, 1.6, 14, 1.52, ink)
    for x in [-15, 8]:
        m.box(x, 0, 18.65, 11, 12, 1.23, slate)
    return m


def sign():
    m = Kit()
    for x in [-4, 4]:
        m.box(x, 0, 0, 0.62, 0.7, 3.19, slate)
    rect(m, 0, 0, 1.3, 12, 1.33, 4.9, 0.27, ink)
    m.box(0, -0.7, 1.63, 11.3, 0.16, 4.23, "ffca31")
    m.box(0, 0.7, 1.63, 11.3, 0.16, 4.23, "ffca31")
    for x in [-2.4, 1.52]:
        for z in [2.29, 5.11]:
            m.beam((x - 1.6, 0.87, z), (x + 1.6, 0.87, 3.7), 0.24, 0.79, ink)
            m.beam((x - 1.6, -0.87, z), (x + 1.6, -0.87, 3.7), 0.24, 0.79, ink)
    return m
