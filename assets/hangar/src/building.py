"""Hangar, facade and workshop dressing in studs, Blender Z up."""

from math import cos, pi, sin, sqrt, tau

from geometry import FRONT, SIDES


def shell(m):
    # The 46-stud arch is the outside datum. Ribs sit on the skin.
    for side in SIDES:
        m.box("Concrete", (45 * side, 0, 2), (2, 116, 4))
        m.box("Paint", (45 * side, 0, 3.55), (2.12, 116, 0.9))
        m.box("Trim", (45 * side, 0, 3), (2.14, 116, 0.18))

    def arc(material, r, w, y, depth, a=0, b=32):
        m.ring(material, (0, y, 4), r, w, depth, b - a, FRONT, a * pi / 32, (b - a) * pi / 32)

    for start, end in [(0, 15), (17, 32)]:
        arc("Steel", 46, 0.68, 0, 116, start, end)
    arc("Glass", 45.84, 0.22, 0, 116, 15, 17)
    for i in range(1, 32):
        t = i * pi / 32
        wide = i in (15, 16, 17)
        m.box(
            "PaintDark" if wide else "Slate",
            (45.68 * cos(t), 0, 4 + 45.68 * sin(t)),
            (1 if wide else 0.75, 116, 0.42 if wide else 0.12),
            rot=(0, -t, 0),
        )
    for y in range(-48, 49, 16):
        arc("SteelDark", 46.6, 0.68, y, 1.08)
        arc("Edge", 46.68, 0.11, y, 0.46)
        arc("PaintDark", 45.36, 1.24, y, 1.44)
        arc("Slate", 44.16, 0.22, y, 1.72)
        for side in SIDES:
            x = side * 43.85
            m.box("PaintDark", (x, y, 4.2), (1.24, 2.1, 8.4), 0.15)
            m.box("Trim", (x, y, 5.2), (1.34, 2.14, 0.6))
            m.post("SteelDark", (side * 43.75, y, 6), (side * 38.1, y, 26), 0.64, 6)
            for h in (9, 12, 15, 18, 21):
                u = 43.75 - (h - 6) * 0.2825
                q = sqrt(44.6**2 - (h - 1) ** 2)
                m.post("Slate", (side * u, y, h), (side * q, y, h + 3), 0.19, 6)
            m.box("Light", (side * 39.96, y, 18), (1, 1.82, 0.33))

    # Cut the front opening exactly, retaining the curve over each shoulder.
    def top(x):
        return 4 + sqrt(max(0, 46**2 - x * x))

    for y in (-57.55, 57.55):
        for side in SIDES:
            m.plate(
                "Paint" if y < 0 else "Steel",
                [(32 * side, 0), (46 * side, 0)] + [(side * x, top(x)) for x in range(46, 31, -1)],
                y,
                0.9,
            )
        low = 31 if y < 0 else 0
        m.plate(
            "Paint" if y < 0 else "Steel",
            [(-32, low), (32, low)] + [(x, top(x)) for x in range(32, -33, -2)],
            y,
            0.9,
        )
        for x in range(-44, 45, 4):
            h = top(x) - 0.85
            bottom = low if abs(x) <= 32 else 0
            m.box("PaintDark" if y < 0 else "Slate", (x, y, (h + bottom) / 2), (0.13, 1.07, h - bottom))
        arc("PaintDark", 46.98, 2.75, y, 2.02)
        arc("Trim", 46.2, 0.43, y, 2.13)
        for i in range(1, 32):
            a = pi * i / 32
            m.bolt(44.95 * cos(a), y - 1.01, 4 + 44.95 * sin(a), 0.21)
    for s in SIDES:
        m.box("PaintDark", (s * 38.4, -58.1, 7.3), (7.7, 0.32, 14.6), 0.14)
        m.vents(38 * s, -58.3, 9.3, 4.6, 4.3, 6)
        for z in (2, 2.52, 13.4):
            m.box("Trim", (38.4 * s, -58.31, z), (7.65, 0.14, 0.26))
        m.vents(36.8 * s, -58.07, 21.8, 4, 2.4, 4)
        m.box("SteelDark", (34 * s, 56.9, 13), (1, 1, 26))
        # Service conduits on the rear bulkhead.
        for h in (12, 13, 26):
            m.post("PaintDark", (0, 56.75, h), (s * 33.8, 56.75, h), 0.24)
        # Suspension rods meet the banner crossbars at the configured ceiling offset.
        for y in (-44, -22, 0):
            for d in (-1.78, 1.78):
                m.disc("SteelDark", s * 37, y + d, 29.24, 0.081, 3.04, 6)
        for y in (-34, -10, 14, 38):
            m.disc("SteelDark", s * 16, y, 46.55, 0.59, 0.78, 8)
        m.vents(26 * s, 56.83, 20, 10.6, 6.81, 8)
        m.box("PaintDark", (26 * s, 56.87, 15.77), (11.3, 0.38, 0.77))
        m.box("Light", (26 * s, 56.63, 15.77), (8.2, 0.18, 0.3))
        m.box("Paint", (18 * s, 56.94, 3.1), (35.95, 0.32, 5.3))
        m.box("Trim", (18 * s, 56.75, 5.53), (35.95, 0.12, 0.42))
    # Personnel access bay on the left of the rear wall.
    m.box("SteelDark", (-22, 56.61, 5.61), (10.2, 0.4, 10.42), 0.17)
    m.box("PaintDark", (-22, 56.35, 5.28), (9.44, 0.2, 9.78))
    for s in SIDES:
        x = -22 + s * 2.15
        m.box("Slate", (x, 56.23, 5.12), (4.18, 0.13, 9.34))
        m.box("Black", (x, 56.12, 6.76), (2.87, 0.14, 3.07))
        m.box("Window", (x, 56.03, 6.76), (2.49, 0.08, 2.7))
        m.box("Trim", (x, 56.04, 4.23), (3.45, 0.29, 0.28))
        m.stripes(x, 56.1, 1.36, 3.89, 0.8, 4)
        m.box("PaintDark", (-22 + s * 5.26, 56.32, 5.52), (0.47, 0.95, 10.36))
    m.box("SteelDark", (-22, 56.11, 10.89), (11.65, 1.7, 0.45), 0.16)
    m.box("Light", (-22, 55.55, 10.67), (7.7, 0.43, 0.21))
    m.box("PaintDark", (0, 56.94, 33), (46, 0.32, 8.6), 0.12)
    for z in (28.85, 37.15):
        m.box("Trim", (0, 56.74, z), (45.4, 0.15, 0.23))
    # Inset floor at PR 40's tile height, isolated from the structural skin by prefix.
    m.prefix = "Floor"
    m.box("Concrete", (0, 0, 0.175), (92, 116, 0.35))
    for x in range(-39, 40, 13):
        for k in range(10):
            m.box("FloorTile", (x, (k - 4.5) * 11.5, 0.4), (12.92, 11.42, 0.10))
    for s in SIDES:
        m.box("Line", (s * 32, 0, 0.46), (0.66, 112, 0.02))
        m.box("Line", (s * 30.96, 0, 0.46), (0.18, 112, 0.02))
        for y in range(-51, 52, 6):
            m.box("Line", (s * 32.85, y, 0.46), (1.05, 0.29, 0.02))
        for y in (-50, -47.5, -45):
            m.box("Line", (s * 2.35, y, 0.46), (5.4, 0.76, 0.02), rot=(0, 0, s * 0.44))
        m.box("Line", (19 * s, 14, 0.46), (0.7, 40, 0.02))
        m.box("Line", (0, 14 + s * 20, 0.46), (38.7, 0.7, 0.02))


def frame(m):
    m.box("Trim", (0, -0.55, 32.15), (68, 2.35, 2.3), 0.29)
    m.box("SteelDark", (0, -0.95, 33.47), (69, 2.6, 0.46), 0.2)
    for s in SIDES:
        x = 33 * s
        m.box("Trim", (x, -0.55, 15.5), (2, 2.35, 31), 0.22)
        m.box("SteelDark", (x, -2.14, 15.5), (1.8, 1.19, 31), 0.16)
        m.box("Trim", (x, -2.8, 15.5), (1.64, 0.18, 30.9))
        m.box("Black", (x, -2.92, 7.65), (1.66, 0.08, 14.7))
        for i in range(5):
            z = 1.5 + 2.7 * i
            m.plate(
                "Line",
                [
                    (x - 0.82 * s, z),
                    (x + 0.82 * s, z + 1.24),
                    (x + 0.82 * s, z + 2.6),
                    (x - 0.82 * s, z + 1.36),
                ],
                -3,
                0.12,
            )
        m.box("SteelDark", (x, -2.6, 1), (2, 1.27, 2), 0.2)
        for z in (2.1, 15.4, 21, 28.5):
            for dx in (-0.53, 0.53):
                m.bolt(x + dx, -2.87, z, 0.145)
        m.box("Black", (x, -2.93, 24.7), (1.35, 0.2, 5.4), 0.09)
        for i in range(3):
            m.box("Light", (x, -3.08, 23 + i * 1.65), (0.83, 0.2, 1.28), 0.08)
        m.stripes(s * 28.5, -1.78, 32.15, 9.5, 1.6, 5)
    m.box("PaintDark", (0, -1.05, 39.5), (44, 1.5, 8.88), 0.61)
    m.box("Steel", (0, -1.86, 39.5), (43, 0.28, 7.94), 0.12)
    m.box("NameSign", (0, -2.06, 39.5), (42, 0.16, 7))
    for s in SIDES:
        for i in range(3):
            x = s * (24.9 - i * 0.64)
            z = 41.18 - 1.58 * i
            m.plate(
                "Trim" if i == 0 else "Edge",
                [
                    (x - s * 3, z + 0.54),
                    (x + s * (3 - i * 0.65), z + 0.54),
                    (x + s * (2 - i * 0.65), z - 0.54),
                    (x - s * 3, z - 0.54),
                ],
                -1.11,
                0.6,
            )
        for x in (4, 13, 20):
            m.box("SteelDark", (s * x, -2.01, 43.84), (3.1, 1.46, 0.51), 0.21)
            m.box("Light", (s * x, -2.52, 43.58), (2.7, 0.52, 0.2))
        m.box("Trim", (s * 21.59, -1.96, 39.5), (0.7, 0.47, 6.3), 0.2)


def door(m):
    # Only the single Panel mesh collapses. Its upper edge is the resize anchor.
    m.prefix = "Door"
    m.origins["Door"] = (0, 0, 31)
    for i in range(20):
        z = (i + 0.5) * 31 / 20
        m.box("Panel", (0, 0, z), (64, 0.87, 1.55), 0.14)
        for s in SIDES:
            m.box("Panel", (0, s * 0.462, z - 0.42), (63.9, 0.13, 0.22), 0.05)
        for x in (-31.45, 31.45):
            m.bolt(x, -0.45, z + 0.16, 0.135, "Panel")
    m.post("Drum", (-32.8, 0, 32.56), (32.8, 0, 32.56), 1.48, 20)
    m.prefix = "Hood"
    m.box("Paint", (0, -0.88, 32.56), (65, 1.55, 2.87), 0.46)
    m.box("Trim", (0, -1.655, 31.3), (64.8, 0.12, 0.33))
    m.box("Light", (0, -1.69, 33.42), (44, 0.1, 0.14))
    for s in SIDES:
        m.box("SteelDark", (s * 32.68, 0, 32.76), (1.53, 3.63, 3.41), 0.42)
        m.stripes(s * 27.3, -1.69, 32.36, 8.6, 1.48, 6)
        for z in (31.86, 33.66):
            m.bolt(s * 32.68, -1.83, z, 0.22)


def office(m):
    m.box("Concrete", (0, 0, 5.5), (10, 24, 11), 0.26)
    m.box("PaintDark", (0, 0, 11.38), (10.95, 24.95, 0.76), 0.28)
    m.box("Trim", (0, 0, 11.16), (11, 25, 0.2))
    m.box("Paint", (0, 0, 0.79), (10.16, 24.15, 1.58), 0.12)
    m.box("SteelDark", (0, -12.1, 3.8), (4.76, 0.36, 7.6), 0.15)
    m.box("Trim", (0, -12.34, 3.65), (4.05, 0.14, 7.22), 0.06)
    m.box("Black", (0, -12.43, 5.22), (3.36, 0.1, 2.78))
    m.box("Window", (0, -12.51, 5.22), (3.04, 0.08, 2.48))
    m.box("Steel", (-1.3, -12.58, 3.13), (0.65, 0.21, 0.18), 0.07)
    m.vents(0, -12.43, 1.5, 2.64, 1, 4)
    m.box("Paint", (0, -12.48, 8.35), (6.1, 1.6, 0.47), 0.21)
    m.box("Light", (0, -13.04, 8.1), (3, 0.34, 0.11))
    for y in (-7.35, 0, 7.35):
        m.box("Paint", (5.12, y, 6.45), (0.38, 6, 4.52), 0.17)
        m.box("Window", (5.34, y, 6.45), (0.12, 5.57, 4.12))
        for d in (-1.47, 1.47):
            m.box("PaintDark", (5.45, y + d, 6.45), (0.15, 0.16, 4.12))
        m.box("Edge", (5.46, y, 7.4), (0.18, 5.65, 0.12))
        m.box("PaintDark", (5.39, y, 4.24), (0.89, 6.28, 0.25), 0.11)
        m.box("Trim", (5.49, y, 8.92), (1.6, 6.4, 0.22), rot=(0, 0.14, 0))
    for y in (-11.55, -3.69, 3.69, 11.55):
        m.box("Steel", (5.1, y, 5.5), (0.25, 0.36, 10.94))
    for x in (-1.65, 1.65):
        m.box("SteelDark", (x, 6, 12), (0.42, 3.8, 0.65))
    m.box("Edge", (0, 6, 13.27), (4.82, 3.5, 2.46), 0.2)
    m.vents(0, 4.24, 13.3, 4.1, 1.69, 7)
    for x in (-1.16, 1.16):
        m.disc("Black", x, 6, 14.54, 1, 0.13)
        m.ring("Slate", (x, 6, 14.65), 1, 0.11, 0.14, 18)
        for i in range(6):
            a = i * pi / 3
            m.box(
                "Steel",
                (x + 0.47 * cos(a), 6 + 0.47 * sin(a), 14.65),
                (0.82, 0.22, 0.11),
                rot=(0, 0, a + 0.28),
            )
        m.disc("SteelDark", x, 6, 14.7, 0.21, 0.22, 10)
    m.post("SteelDark", (0, 7.89, 12.58), (0, 10.5, 12.58), 0.24)
    m.post("SteelDark", (0, 10.5, 12.58), (0, 10.5, 11.6), 0.24)


def floodlight(m):
    m.box("Concrete", (0, 0, 0.79), (2.55, 2.55, 1.58), 0.24)
    m.box("PaintDark", (0, 0, 1.72), (2.2, 2.2, 0.4), 0.15)
    m.disc("SteelDark", 0, 0, 11.42, 0.61, 19.5, 12, 0.38)
    for z in (2, 4.1, 4.72, 16.3, 19.66):
        m.disc("Trim", 0, 0, z, 0.69 if z < 5 else 0.52, 0.32, 12)
    m.box("Paint", (0, -0.52, 3.08), (1.26, 0.8, 1.71), 0.12)
    m.vents(0, -0.96, 3, 0.94, 0.87, 3)
    m.box("SteelDark", (0, 0, 20.78), (4.62, 0.65, 0.52), 0.15)
    for s in SIDES:
        m.post("SteelDark", (2.07 * s, 0, 20.65), (2.07 * s, -0.6, 22.69), 0.23)
        m.post("Trim", (1.76 * s, -0.63, 22.37), (2.39 * s, -0.63, 22.37), 0.42, 12)

    def plate(mat, dy, dz, size, b):
        m.box(
            mat,
            (0, -0.63 + dy * cos(0.56) - dz * sin(0.56), 22.37 + dy * sin(0.56) + dz * cos(0.56)),
            size,
            b,
            (0.56, 0, 0),
        )

    plate("Paint", 0, 0, (3.89, 1.48, 2.4), 0.29)
    plate("Black", -0.72, 0, (3.64, 0.18, 2.21), 0.08)
    for z in (-0.475, 0.475):
        plate("Light", -0.84, z, (3.33, 0.16, 0.79), 0.07)
    for i in range(7):
        plate("Slate", 0.75, (i - 3) * 0.26, (3.4, 0.3, 0.1), 0)
    plate("PaintDark", -0.44, 1.2, (4.04, 2.17, 0.17), 0.07)


def windsock(m):
    m.box("PaintDark", (0, 0, 0.21), (2.45, 2.45, 0.42), 0.2)
    m.disc("SteelDark", 0, 0, 1.1, 0.56, 1.8)
    m.disc("Edge", 0, 0, 9, 0.21, 16)
    for h in (2, 5, 8, 11, 14, 16.8):
        m.disc("Signal", 0, 0, h, 0.226, 1.27)
    m.disc("SteelDark", 0, 0, 17.66, 0.35, 0.64)
    m.disc("Light", 0, 0, 18.16, 0.26, 0.41)
    for i in range(4):
        t = i * pi / 2
        m.post("SteelDark", (0, 0, 15), (2, 1.48 * cos(t), 15 + 1.48 * sin(t)), 0.058, 6)
    # A hollow tapered sleeve with an actual open mouth and outlet.
    for i in range(7):

        def section(t):
            r = 1.5 - t * 0.145
            return [
                (2 + 1.6 * t, (r - j) * cos(a * tau / 16), 15 - 0.063 * t * t + (r - j) * sin(a * tau / 16))
                for j in (0, 0.055)
                for a in range(16)
            ]

        pts = section(i) + section(i + 1)
        faces = []
        for k in range(16):
            j = (k + 1) % 16
            for u, v in [(0, 16), (16, 48), (48, 32), (32, 0)]:
                faces.append((u + k, u + j, v + j, v + k))
        m.add("Signal" if i % 2 == 0 else "Cloud", pts, faces)


def crate(m):
    m.box("Wood", (0, 0, 2), (3.74, 3.74, 3.74), 0.17)
    for s in SIDES:
        for t in SIDES:
            m.box("Oak", (s * 1.79, t * 1.79, 2), (0.42, 0.42, 4), 0.06)
            m.box("Oak", (0, 1.79 * s, 2 + t * 1.79), (3.33, 0.4, 0.42))
            m.box("Oak", (1.79 * s, 0, 2 + t * 1.79), (0.4, 3.33, 0.42))
            for z in (0.22, 3.78):
                m.box("SteelDark", (s * 1.79, t * 1.79, z), (0.46, 0.46, 0.31))
        for i in range(-2, 3):
            m.box("Black", (i * 0.64, s * 1.87, 2), (0.021, 0.015, 3.1))
            m.box("Black", (s * 1.87, i * 0.64, 2), (0.015, 0.021, 3.1))
        m.box("Oak", (0, 1.91 * s, 2), (4.14, 0.15, 0.41), rot=(0, s * 0.785, 0))
        m.box("Oak", (1.91 * s, 0, 2), (0.15, 4.14, 0.41), rot=(s * 0.785, 0, 0))
        m.box("SteelDark", (s * 1.04, 0, 3.92), (0.21, 3.5, 0.1))
    m.box("Edge", (0.85, -1.92, 1.02), (0.9, 0.034, 0.76))
    m.wings(0.85, -1.944, 1.02, 0.37, "Paint")


def barrel(m):
    m.disc("Paint", 0, 0, 1.7, 1.13, 3.32, 24)
    for z in (0.09, 0.94, 2.46, 3.31):
        m.disc("SteelDark", 0, 0, z, 1.2, 0.18)
        m.disc("Steel", 0, 0, z + 0.025, 1.21, 0.074)
    m.disc("Trim", 0, 0, 1.68, 1.15, 0.42)
    m.disc("Edge", 0, 0, 1.98, 1.148, 0.09)
    m.ring("Slate", (0, 0, 3.38), 1.2, 0.14, 0.08, 24)
    m.disc("Black", 0, 0, 3.36, 1.03, 0.04)
    m.disc("Steel", 0, 0, 3.386, 0.97, 0.035)
    for s in SIDES:
        m.disc("SteelDark", s * 0.66, 0, 3.41, 0.2, 0.08, 8)
        m.disc("Edge", s * 0.66, 0, 3.47, 0.14, 0.06, 6)


def cart(m):
    for x in (-1.81, 1.81):
        for y in (-0.87, 0.87):
            m.post("Rubber", (x, y - 0.17, 0.36), (x, y + 0.17, 0.36), 0.36, 12)
            m.post("Steel", (x, y - 0.21, 0.36), (x, y + 0.21, 0.36), 0.17)
            m.box("SteelDark", (x, y, 0.61), (0.47, 0.27, 0.54))
    m.box("Red", (0, 0, 2), (4.69, 2.44, 2.6), 0.19)
    m.box("SteelDark", (0, 0, 3.36), (4.92, 2.58, 0.26), 0.11)
    for i in range(4):
        z = 1.17 + 0.55 * i
        m.box("Black", (0, -1.24, z), (4.28, 0.08, 0.51))
        m.box("Red", (0, -1.31, z), (4.15, 0.14, 0.45), 0.06)
        m.box("Steel", (0, -1.4, z + 0.08), (3.81, 0.14, 0.09))
    m.post("Steel", (2.68, -1, 3.13), (2.68, 1, 3.13), 0.089)
    for y in (-0.96, 0.96):
        m.post("Steel", (2.29, y, 3.13), (2.69, y, 3.13), 0.089)
    m.box("Rubber", (0, 0, 3.51), (4.5, 2.12, 0.1))
    for i in range(6):
        x = -1.64 + i * 0.49
        m.disc("Steel", x, 0.68, 3.68, 0.22 - 0.016 * i, 0.28, 8)
        m.disc("Black", x, 0.68, 3.83, 0.14 - 0.013 * i, 0.04, 6)
    m.post("Steel", (-1.3, -0.56, 3.67), (1.46, -0.26, 3.67), 0.097)
    m.post("Trim", (-1.3, -0.56, 3.67), (-0.28, -0.45, 3.67), 0.16)
    m.disc("Steel", 1.46, -0.26, 3.67, 0.29, 0.19, 10)


def toolwall(m):
    m.box("PaintDark", (0, 0, 3.5), (16, 0.36, 7), 0.15)
    m.box("Steel", (0, -0.19, 3.5), (15.58, 0.11, 6.52))
    for k in range(10):
        for j in range(5):
            m.box("Slate", ((k - 4.5) * 1.5, -0.26, 1.1 + j * 1.16), (0.12, 0.03, 0.12))
    m.box("Trim", (0, -0.28, 6.47), (15.7, 0.24, 0.28))
    m.box("SteelDark", (0, -0.32, 0.42), (15.81, 0.82, 0.39))
    # Graduated combination spanners with cut jaws and ring ends.
    for i in range(4):
        x = -6.66 + i * 1.48
        low = 1.38 + i * 0.45
        m.ring("SteelDark", (x, -0.44, 5.51), 0.52, 0.23, 0.21, 10, FRONT)
        m.post("Black", (x, -0.25, 5.53), (x, -0.62, 5.53), 0.14, 6)
        m.box("SteelDark", (x, -0.43, (5.2 + low) / 2), (0.35, 0.18, 5.2 - low))
        m.box("Slate", (x, -0.53, (5.2 + low) / 2), (0.145, 0.065, 4.2 - low))
        m.ring("SteelDark", (x, -0.44, low), 0.5, 0.27, 0.25, 9, FRONT, -0.8, pi + 1.6)
    for i in range(5):
        x = -0.77 + i * 0.82
        m.post("SteelDark", (x, -0.48, 2), (x, -0.48, 5.1), 0.108, 6)
        m.disc("Trim" if i % 2 else "Paint", x, -0.48, 4.76, 0.29, 1.66, 8)
        m.disc("Black", x, -0.48, 5.52, 0.3, 0.16, 8)
        m.disc("Black", x, -0.48, 4.25, 0.31, 0.16, 8)
    m.box("PaintDark", (0.87, -0.47, 3.61), (4.5, 0.56, 0.27))
    for i in range(2):
        x = 4.25 + 2.35 * i
        m.box("Oak", (x, -0.5, 3.45), (0.4, 0.25, 4))
        m.box("Rubber", (x, -0.54, 2.1), (0.48, 0.33, 1.4))
        m.box("SteelDark", (x, -0.51, 5.32), (2.14, 0.55, 0.79), 0.14)
        m.box("Black", (x + 0.68, -0.52, 5.32), (0.28, 0.62, 0.9))


def reel(m):
    for s in SIDES:
        x = 0.64 * s
        m.post("Wood", (x - 0.11, 0, 2), (x + 0.11, 0, 2), 2, 24)
        m.post("Oak", (x - 0.14, 0, 2), (x + 0.14, 0, 2), 1.81, 24)
        m.post("SteelDark", (x - 0.17, 0, 2), (x + 0.17, 0, 2), 0.62, 12)
        m.post("Black", (x - 0.19, 0, 2), (x + 0.19, 0, 2), 0.31, 12)
        for i in range(6):
            a = i * pi / 3
            y, z = 1.45 * cos(a), 2 + 1.45 * sin(a)
            m.post("SteelDark", (x, y, z), (x + 0.185 * s, y, z), 0.11, 6)
    for i in range(6):
        x = (i - 3) * 0.17
        m.post("Rubber", (x, 0, 2), (x + 0.165, 0, 2), 1.6, 20)
    m.post("Rubber", (0.12, -1.49, 2.44), (0.12, -1.71, 0.56), 0.11)
    m.post("Trim", (0.12, -1.71, 0.56), (0.12, -1.85, 0.21), 0.19)


def lamp(m):
    m.disc("PaintDark", 0, 0, 0.68, 2, 1.06, 22, 0.86)
    m.disc("Trim", 0, 0, 0.21, 2.04, 0.18, 24)
    m.disc("Light", 0, 0, 0.093, 1.85, 0.186, 24)
    m.disc("SteelDark", 0, 0, 1.47, 0.65, 0.6, 12)
    m.disc("Steel", 0, 0, 1.85, 0.46, 0.24, 12)
    for i in range(12):
        m.ring("SteelDark", (0, 0, 2.14 + i * 0.575), 0.4, 0.108, 0.13, 8, (pi / 2, 0, i * pi / 2))
    m.disc("Slate", 0, 0, 8.85, 0.5, 0.3)
    m.disc("SteelDark", 0, 0, 8.64, 0.27, 0.45)


def banner(m):
    m.post("SteelDark", (-2.87, 0, 8.97), (2.87, 0, 8.97), 0.12)
    for s in SIDES:
        m.post("Trim", (s * 2.7, 0, 8.97), (s * 2.92, 0, 8.97), 0.185)
        for x in (1, 2.09):
            m.box("Fabric", (x * s, 0, 8.72), (0.39, 0.27, 0.62), 0.09)
    m.plate("Fabric", [(-2.5, 8.59), (2.5, 8.59), (2.5, 0.03), (0, 0.93), (-2.5, 0.03)], 0, 0.115)


BUILDING = {
    "Shell": shell,
    "Frame": frame,
    "Door": door,
    "Office": office,
    "Floodlight": floodlight,
    "Windsock": windsock,
    "Crate": crate,
    "Barrel": barrel,
    "ToolCart": cart,
    "ToolWall": toolwall,
    "CableReel": reel,
    "HangingLamp": lamp,
    "Banner": banner,
}
