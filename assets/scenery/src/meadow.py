from math import cos, pi, sin, tau


def pine(m, kind):
    # Alternating long and short boughs and a ragged two-tier skirt on every whorl.
    m.post("Bark", (0, 0, 0), (0, 0, 10), 0.46, 10, 0.12)
    if kind == 2:
        for i in range(13):
            a = i * 2.4
            x, y = cos(a), sin(a)
            h = 2 + i * 0.55
            r = 2.8 - i * 0.13
            joint = (r * 0.55 * x, r * 0.55 * y, h + 0.7)
            m.post("Bark", (0, 0, h), joint, 0.19, 6, 0.13)
            m.post("Bark", joint, (x * r, y * r, h + 1.9), 0.13, 6, 0.035)
            m.post(
                "Bark", joint, (x * r * 0.72 - y * 0.45, y * r * 0.72 + x * 0.45, h + 1.65), 0.09, 5, 0.018
            )
        return
    levels = 5 if kind == 0 else 6
    for j in range(levels):
        h = 2 + j * 6.6 / (levels - 1)
        w = (3.25 if kind == 0 else 2.45) * (1 - 0.115 * j)

        def ring(r, z, rough, j=j, h=h, w=w):
            points = []
            for i in range(16):
                a = tau * i / 16 + j * 1.17
                radius = w * r * (1 - 0.23 * (i % 2) + 0.052 * cos(i * 13 + j))
                points.append(
                    (cos(a) * radius, sin(a) * radius, h + z + rough * ((i % 2) * 0.49 + 0.12 * sin(5 * a)))
                )
            return points

        m.loft(
            "Fir" if j % 2 == 0 else "Spruce",
            [ring(0.54, -0.27, 0.35), ring(1, 0, 1), ring(0.68, 1, 0.28), ring(0.025, 3.35, 0)],
        )
        if kind == 1:
            m.loft("Snow", [ring(0.83, 0.88, 0.36), ring(0.035, 3.63, 0)])


def foliage(m, kind):
    if kind == "Oak":
        m.post("Bark", (0, 0, 0), (0, 0, 6), 0.5, 9, 0.29)
        for i in range(5):
            a = i * tau / 5
            p = (2.1 * cos(a), 2.1 * sin(a), 6 + sin(i))
            m.post("Bark", (0, 0, 3.3), p, 0.24, 7, 0.1)
            m.ball("Leaf" if i % 2 else "Lime", p, (2.3, 2.4, 2.15), 2, i)
        m.ball("Lime", (0, 0, 8), (3, 3, 2.8))
    elif kind.startswith("Bush"):
        for i in range(5):
            m.ball(
                "Leaf" if i % 2 else "Lime",
                (cos(i * 2.4), sin(i * 2.4) * 0.68, 0.7),
                (0.91, 1, 1.25 - i * 0.11),
                2,
                i,
            )
        if kind == "BushBloom":
            for i in range(10):
                a = i * tau / 10
                m.ball("Cream", (1.28 * cos(a), sin(a), 1.46 + 0.33 * sin(a * 3)), (0.18, 0.18, 0.18), 1)
    else:
        n = ["Boulder", "Granite", "Shale"].index(kind)
        m.ball("Stone" if n != 1 else "Slate", (0, 0, 0.7), (1.6, 1.28, 1 + n * 0.35), 3, n * 347)
        if n != 0:
            m.ball("Stone", (1.2, -0.55, 0.18), (0.95, 0.94, 0.85), 2, 17)
            m.ball("Slate", (-0.73, 0.79, 0.3), (0.91, 0.83, 1.1), 2, 9)


def fence(m):
    for x in [-4, 4]:
        m.box("Bark", (x, 0, 1.7), (0.6, 0.65, 3.4), bevel=0.12)
        m.box("Cream", (x, 0, 3.3), (0.66, 0.7, 0.5), bevel=0.12)
    for z in [1, 2.5]:
        m.box("Honey", (0, -0.31, z), (8, 0.31, 0.45))
        for x in [-4, 4]:
            m.post("Bark", (x, -0.4, z), (x, -0.54, z), 0.1)


def barn(m):
    m.box("Red", (0, 0, 3), (10, 15, 6), bevel=0.1)
    m.loft("Red", [[(-5, y, 5.9), (5, y, 5.9), (0, y, 10.06)] for y in (-7.47, 7.47)])
    for side in (-1, 1):
        m.box("Slate", (side * 2.7, 0, 8), (7.22, 16, 0.47), (0, side * 0.67, 0))
        for i in range(16):
            m.box("Bark", (side * 2.7, i - 7.5, 8.31), (7.1, 0.07, 0.07), (0, side * 0.67, 0))
            m.box("Red", (side * 5, i - 7.5, 3), (0.15, 0.16, 5.9))
        for z in [0.26, 5.73]:
            m.box("Cream", (side * 5.1, 0, z), (0.22, 15.2, 0.32))
        for i in range(4):
            y = (i - 1.5) * 3.65
            m.box("Cream", (side * 5.11, y, 3.4), (0.2, 2.2, 2.1))
            for u in (-0.5, 0.5):
                for v in (-0.46, 0.46):
                    m.box("Glass", (side * 5.22, y + u, 3.4 + v), (0.15, 0.84, 0.78))
        y = 7.51 * side
        m.box("Bark", (0, y, 2.5), (5.5, 0.28, 5))
        for j in range(12):
            m.box("Red", ((j - 5.5) * 0.443, y * 1.02, 2.45), (0.4, 0.13, 4.7))
        for x in (-4.88, -2.75, 0, 2.75, 4.88):
            m.box("Cream", (x, y * 1.04, 2.77), (0.24, 0.25, 5.54))
        for z in [0.19, 5.12, 5.89]:
            m.box("Cream", (0, y * 1.043, z), (10, 0.25, 0.25))
        for a in [-1, 1]:
            m.box("Cream", (a * 2.6, y * 1.065, 8), (7.1, 0.24, 0.31), (0, a * 0.67, 0))
            for sign in (-1, 1):
                m.box(
                    "Cream",
                    (a * 1.36, y * (1.045 + sign * 0.004), 2.63),
                    (0.2, 0.19, 5.25),
                    (0, sign * 0.46, 0),
                )
        m.box("Cream", (0, y, 7.63), (2, 0.5, 2))
        m.box("Glass", (0, y * 1.04, 7.63), (1.69, 0.2, 1.69))
        for i in range(5):
            m.box("Cream", (0, y * 1.06, 7 + i * 0.29), (1.6, 0.15, 0.1))
    m.box("Cream", (0, 0, 10.08), (0.44, 16, 0.22))
    m.post("Slate", (0, 0, 9.95), (0, 0, 11.3), 0.87, 12)
    m.post("Red", (0, 0, 11.3), (0, 0, 12.2), 1.2, 12, 0.06)


def windmill(m):
    m.post("Cream", (0, 0, 0), (0, 0, 11), 3.1, 16, 1.83)
    for z, r, h in [(0, 3.24, 0.6), (6, 2.65, 0.3), (10.7, 2.2, 0.42)]:
        m.post("Bark", (0, 0, z), (0, 0, z + h), r, 16)
    m.post("Red", (0, 0, 11), (0, 0, 14), 2.68, 16, 0.12)
    m.box("Bark", (0, -2.99, 1.47), (1.8, 0.34, 2.94))
    for i in range(16):
        a = tau * i / 16
        x, y = 3.35 * cos(a), 3.35 * sin(a)
        m.post("Honey", (x, y, 5.95), (x, y, 7.35), 0.086, 6)
        m.post("Bark", (x, y, 7.35), (3.35 * cos(a + tau / 16), 3.35 * sin(a + tau / 16), 7.35), 0.09, 6)
        if i % 4 == 0:
            m.box("Glass", (2.22 * cos(a), 2.22 * sin(a), 8.36), (0.24, 1, 1.42), (0, 0, a))
    m.post("Honey", (0, 0, 6), (0, 0, 6.19), 3.65, 16)
    m.post("Bark", (0, 0, 10), (0, -3.3, 10), 0.28)
    m.prefix = "Blades"
    for i in range(4):
        a = pi * 0.14 + i * pi / 2

        def rail(d, u, w, h, mat, y, a=a):
            m.box(mat, (d * cos(a) - u * sin(a), y, 10 + d * sin(a) + u * cos(a)), (w, 0.13, h), (0, -a, 0))

        rail(3.9, 0, 7.8, 0.21, "Bark", -3.42)
        rail(4.8, 0.75, 5.8, 1.36, "Cream", -3.29)
        for j in range(9):
            rail(2 + j * 0.7, 0.74, 0.1, 1.5, "Honey", -3.48)
        rail(4.8, 1.44, 5.8, 0.12, "Bark", -3.45)
    m.post("Red", (0, -3.1, 10), (0, -3.9, 10), 0.73, 12, 0.49)


def bridge(m, sky):
    steel, deck, trim = ("Steel", "Blue", "Light") if sky else ("Bark", "Honey", "Cream")
    levels = [0.93] if not sky else [0.06, 0.94]
    for h in levels:
        z = h * 4
        m.box(deck, (0, 0, z), (30, 2.4, 0.33))
        for i in range(48):
            m.box(deck, ((i - 23.5) * 0.61, 0, z + 0.19), (0.57, 2.54, 0.08))
        for side in (-1, 1):
            m.box(steel, (0, 1.17 * side, z + 0.84), (30, 0.14, 0.12))
            for j in range(21):
                x = (j - 10) * 1.46
                m.box(steel, (x, 1.17 * side, z + 0.48), (0.13, 0.15, 0.97))
                if j < 20:
                    if sky:
                        m.box("Glass", (x + 0.73, side * 1.17, z + 0.52), (1.32, 0.11, 0.45))
                    else:
                        m.box(
                            steel,
                            (x + 0.73, 1.17 * side, z + 0.54),
                            (1.58, 0.1, 0.11),
                            (0, (-1) ** j * 0.39, 0),
                        )
            m.box(trim, (0, side * 1.28, z + 0.91), (30, 0.07, 0.075))
    if not sky:
        for x in [-13, 13]:
            for y in [-0.93, 0.93]:
                m.post("Bark", (x, y, 0), (x, y, 3.8), 0.29, 10)
                m.box("Honey", (x * 0.91, y, 2.9), (3.5, 0.27, 0.25), (0, (1 if x > 0 else -1) * 0.52, 0))
    else:
        for x in (-14, 14):
            m.box(steel, (x, 0, 2.2), (0.85, 2.25, 4.4))
