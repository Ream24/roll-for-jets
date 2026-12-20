from geometry import SIDES
from parts import badge, fan, line, plate, slab


def aircraft(m, x, y, z, s, c):
    def p(i, j, k=0):
        return (x + i * s, y + j * s, z + k * s)

    m.post(c, p(0, -1.2), p(0, 1.04), s * 0.13, 8, s * 0.22)
    m.post("Black", p(0, 1.0), p(0, 1.26), s * 0.18, 8)
    m.post("Window", p(0, -0.8, 0.086), p(0, 0.15, 0.13), s * 0.07, 7, s * 0.17)
    for t in SIDES:
        m.loft(
            c,
            [
                [
                    p(0.06 * t, -0.55, k),
                    p(1.38 * t, 0.55, k),
                    p(1.31 * t, 0.72, k),
                    p(0.1 * t, 0.53, k),
                ]
                for k in (-0.055, 0.052)
            ],
        )
        m.plate(
            "Trim",
            [
                (x + t * s * 0.08, z),
                (x + t * s * 0.31, z + 0.64 * s),
                (x + t * s * 0.37, z + 0.61 * s),
                (x + t * s * 0.27, z),
            ],
            y + 0.83 * s,
            s * 0.35,
        )
        m.box("Trim", p(0.86 * t, 0.37, 0.075), (0.099 * s, 0.61 * s, 0.054 * s))


def shop(m):
    # A cantilevered parts counter with a suspended jet and lit display shelves.
    for z, w, d, h, c in [
        (0.22, 9, 6, 0.44, "Black"),
        (0.52, 8.76, 5.75, 0.17, "Trim"),
    ]:
        slab(m, c, 0, 0, z, w, d, h, 0.62)
    slab(m, "Paint", 0, -1.26, 1.76, 8.53, 3.04, 2.38, 0.49)
    slab(m, "Steel", 0, -1.32, 2.98, 9, 3.25, 0.25, 0.48)
    slab(m, "Glow", 0, -1.32, 3.15, 8.77, 3.27, 0.13, 0.48)
    slab(m, "Black", 0, -1.39, 3.34, 9, 3.19, 0.25, 0.48)
    plate(m, "PaintDark", 0, -2.83, 1.82, 5.71, 0.19, 1.92, 0.34)
    badge(m, 0, -2.99, 1.79, 2.1, "PaleGold", "Trim")
    plate(m, "Black", 0, 2.53, 4.52, 8.34, 0.4, 8.1, 0.56)
    for s in SIDES:
        for x in [s * 3.93, s * 3.55]:
            m.box(
                "Steel" if abs(x) > 3.8 else "Trim", (x, 2.17, 4.49), (0.31, 0.53, 8.24)
            )
        plate(m, "Trim", 3.31 * s, -2.82, 1.81, 0.51, 0.19, 1.91)
        m.box("Light", (3.31 * s, -2.94, 1.81), (0.17, 0.089, 1.52))
        line(m, "PaintDark", (s * 3.96, 2.2, 5.58), (s * 3.96, -1.6, 8.56), 0.48, 0.46)
        for z in [3.16, 5.51]:
            m.box("Steel", (s * 2.7, 1.66, z), (2.24, 1.55, 0.18))
            m.box("Glow", (s * 2.7, 0.85, z), (2.24, 0.12, 0.099))
            for j in range(2):
                x = s * (2.21 + j * 0.94)
                m.disc("Trim" if j == 0 else "Edge", x, 1.57, z + 0.78, 0.36, 1.36, 8)
                for k in [0.21, 1.38]:
                    m.disc("Black", x, 1.57, z + k, 0.395, 0.19, 8)
                m.disc("Steel", x, 1.57, z + 1.57, 0.14, 0.24, 7)
        m.box("Light", (s * 2.18, -0.34, 8.22), (3.19, 1.1, 0.14))
    slab(m, "PaintDark", 0, 0, 8.52, 9.95, 6.12, 0.52, 0.78)
    slab(m, "Trim", 0, 0, 8.97, 10.48, 6.37, 0.53, 0.88)
    slab(m, "Edge", 0, 0, 9.35, 10.27, 6.09, 0.24, 0.93)
    for x in [-3.6, -2.4, -1.2, 0, 1.2, 2.4, 3.6]:
        m.box(
            "Trim" if x % 2.4 == 0 else "Edge",
            (x, -3.04, 8.38),
            (1.17, 0.37, 0.86),
            rot=(-0.39, 0, 0),
        )
    m.box("Steel", (0, 0.82, 4.61), (0.17, 0.17, 2.5))
    aircraft(m, 0, 0.54, 5.84, 1.27, "Gold")
    plate(m, "PaintDark", 2.97, -1.21, 4.07, 1.75, 0.98, 1.06)
    plate(m, "Glow", 2.97, -1.73, 4.19, 1.36, 0.1, 0.51)
    for j in range(3):
        m.box("Trim", (2.55 + j * 0.42, -1.84, 3.68), (0.31, 0.48, 0.12))
    m.disc("Brass", -3, -1.63, 3.65, 0.43, 0.36, 10)
    m.disc("Gold", -3, -1.63, 3.94, 0.39, 0.31, 12, 0.16)
    m.disc("Light", -3, -1.63, 4.17, 0.115, 0.18, 8)

    # Keep the existing shop sign readable from the aisle at player eye height.
    for verts, _ in m.groups.values():
        for pt in verts:
            if pt.z > 3.5:
                pt.z = 3.5 + (pt.z - 3.5) * 0.8


def bench(m):
    slab(m, "Black", 0, 0, 0.24, 7.88, 4.11, 0.48, 0.37)
    for s in SIDES:
        slab(m, "Paint", s * 2.23, 0, 1.74, 2.91, 3.34, 2.58, 0.22)
        for z in [0.89, 1.64, 2.39]:
            plate(m, "Slate", s * 2.23, -1.69, z, 2.52, 0.17, 0.68, 0.1)
            m.box("Steel", (s * 2.23, -1.81, z + 0.091), (1.33, 0.16, 0.13))
        m.box("Trim", (s * 3.44, 1.52, 5.5), (0.36, 0.44, 5.54))
        line(m, "Steel", (s * 3.44, 1.52, 6.96), (s * 3.44, -0.38, 8.06), 0.25, 0.27)
    for z, w, d, h, c in [
        (3.1, 8.1, 4.27, 0.22, "Trim"),
        (3.41, 8.16, 4.29, 0.41, "SteelDark"),
    ]:
        slab(m, c, 0, 0, z, w, d, h, 0.43)
    plate(m, "PaintDark", 0, 1.81, 5.85, 7.19, 0.34, 4.47, 0.38)
    m.box("Black", (0, 0.21, 8.15), (7.7, 2.46, 0.32))
    m.box("Light", (0, -0.65, 7.97), (6.66, 0.47, 0.12))
    m.stripes(0, -1.052, 8.15, 7.44, 0.32, 19, "Trim")
    for j in range(4):
        x = -1.52 + j * 0.75
        m.post("Steel", (x, 1.41, 6.23), (x, 1.41, 7.39), 0.093, 6)
        m.box("Edge", (x, 1.42, 7.43), (0.44, 0.16, 0.28))
        m.post("Trim", (x, 1.41, 6.0), (x, 1.41, 6.44), 0.155, 7)
    for x in [-2.7, 2.61]:
        plate(m, "Black", x, 1.49, 6.51, 1.13, 0.22, 2.19)
        for j in range(6):
            m.box(
                "Glow" if j < 4 else "SteelDark",
                (x, 1.32, 5.86 + 0.25 * j),
                (0.75, 0.1, 0.134),
            )
    # Cutaway turbine in the service vise.
    for s in SIDES:
        plate(m, "Trim", s * 1.08, -0.52, 4.1, 0.86, 1.84, 1.1, 0.22)
    m.post("Steel", (0, -1.21, 5.02), (0, 1.31, 5.02), 1.36, 16, 1.01)
    fan(m, 0, -1.29, 5.02, 1.38, 12)
    for j in range(3):
        m.post(
            "Black" if j % 2 == 0 else "Glow",
            (0, -1.13 + j * 0.29, 5.02),
            (0, -0.97 + j * 0.29, 5.02),
            1.39 - j * 0.025,
            16,
        )
    for s in SIDES:
        for j in range(2):
            x = s * (2.22 + j * 0.77)
            m.disc("Red" if j else "Trim", x, -0.16, 4.18, 0.295, 1.11, 9)
            m.disc("Steel", x, -0.16, 4.79, 0.24, 0.18, 8)
            m.disc("Black", x, -0.16, 4.94, 0.16, 0.15, 8)


def board(m):
    for s in SIDES:
        slab(m, "SteelDark", s * 5.86, 0, 0.36, 4.58, 3.3, 0.72, 0.44)
        slab(m, "Trim", s * 5.86, 0, 0.81, 4.26, 3, 0.18, 0.38)
    plate(m, "Black", 0, 0, 8.36, 16.33, 1.64, 15.46, 0.91)
    plate(m, "Paint", 0, -0.83, 8.36, 15.67, 0.31, 14.83, 0.42)
    m.box("LeaderboardScreen", (0, -1.063, 8.18), (14.18, 0.08, 13.71))
    for s in SIDES:
        plate(m, "Steel", s * 7.82, -0.79, 8.33, 1.06, 1.1, 14.37, 0.32)
        plate(m, "Glow", s * 7.82, -1.36, 8.33, 0.26, 0.12, 10.97, 0.11)
        for z in [2.4, 14.28]:
            plate(m, "PaintDark", s * 7.82, -1.31, z, 1.31, 0.25, 1.62)
            m.bolt(s * 7.82, -1.48, z, 0.26, "Gold")
        for k in range(3):
            m.plate(
                "Gold",
                [
                    (s * (8 + u), 14.6 + v - k * 0.69)
                    for u, v in [
                        (0, 0.46),
                        (2.32 - 0.46 * k, 1.76),
                        (2.01 - 0.46 * k, 0.84),
                        (0, -0.2),
                    ]
                ],
                0.14,
                0.42,
            )
    plate(m, "SteelDark", 0, -0.46, 15.76, 14.55, 0.99, 1.26)
    plate(m, "PaintDark", 0, -1.13, 16.03, 7.2, 0.72, 1.93, 0.77)
    badge(m, 0, -1.57, 15.91, 2.28, "Gold", "Light")
    m.box("Trim", (0, -1.01, 1.037), (11.9, 0.26, 0.18))
