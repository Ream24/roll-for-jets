from math import cos, pi, sin, tau


def mesa(m, kind):
    # Terraced sandstone with faults and a sun-bleached, chipped cap.
    for j in range(3):
        x = (j - 1) * 3.1
        height = 10 + kind * 1.7 if j == 1 else 6.7 + 1.3 * sin(j + kind * 5)
        y = cos(kind * 2 + j * 4)
        width = 3.55 if j == 1 else 2.48
        for k, (lo, hi, r, mat) in enumerate(
            [
                (0, 0.35, 1.1, "Rust"),
                (0.35, 0.68, 1, "Clay"),
                (0.68, 0.75, 1.04, "Sand"),
                (0.75, 0.94, 0.91, "Clay"),
                (0.94, 1, 0.97, "Sand"),
            ]
        ):

            def rim(z, s, width=width, j=j, r=r, x=x, y=y, height=height):
                pts = []
                for i in range(14):
                    a = tau * i / 14
                    d = width * (1 + 0.125 * cos(i * 451 + kind * 71 + j)) * r * s
                    pts.append(
                        (
                            x + d * cos(a) + z * 0.34,
                            y + 1.17 * d * sin(a),
                            height * z * (1 + 0.04 * cos(i * 6 + j)),
                        )
                    )
                return pts

            m.loft(mat, [rim(lo, 1), rim(hi, 0.92)])
    for i in range(10):
        a = tau * i / 10
        m.ball(
            "Rust" if i % 2 else "Clay",
            (4.8 * cos(a), 3.7 * sin(a), 1.01 + i % 3 * 0.44),
            (1.2, 1.15, 0.85 + i % 3 * 0.45),
            1,
            i,
        )


def arch(m):
    # Separate buttresses keep the passage genuinely open.
    for side in (-1, 1):
        for j in range(5):
            x = side * (8.4 - 0.18 * j)
            m.post(
                ("Rust", "Clay", "Sand", "Clay", "Rust")[j],
                (x, 0, j * 2),
                (x, 0, j * 2 + 2.1),
                2.65 - 0.18 * j,
                12,
                2.4 - 0.16 * j,
            )
    for i in range(-6, 7):
        x = i * 1.25
        z = 10.4 - 0.032 * x * x
        m.box(
            "Clay" if i % 3 else "Rust", (x, 0, z), (1.68, 2.8 + 0.28 * cos(i), 2.2), (0, 0.065 * x, 0), 0.25
        )
        m.box("Sand", (x, 0, z + 1.24), (1.72, 3, 0.44), (0, 0.065 * x, 0), 0.24)


def roof(m, h, kind):
    for i in range(2):
        x = (i * 2 - 1) * 1.95
        m.box("Steel", (x, 1.64, h + 0.49), (2.65, 1.54, 0.98), bevel=0.16)
        m.box("Slate", (x, 1.64, h + 1), (2.2, 1.28, 0.08))
        for j in range(7):
            m.box("Steel", (x - 0.89 + j * 0.29, 1.64, h + 1.07), (0.11, 1.19, 0.1))
    if kind % 2:
        for i in range(3):
            m.post("Steel", (3.6, 2.4, h + i * 1.8), (3.6, 2.4, h + 1.8 + i * 1.8), 0.16 - 0.04 * i, 8)
        m.post("Light", (3.6, 2.4, h + 5.4), (3.6, 2.4, h + 5.75), 0.18, 8)
    else:
        m.post("Slate", (0, -1.47, h), (0, -1.47, h + 0.17), 2.32, 24)
        m.post("Light", (0, -1.47, h + 0.17), (0, -1.47, h + 0.2), 2.05, 24)
        m.post("Slate", (0, -1.47, h + 0.2), (0, -1.47, h + 0.24), 1.88, 24)
        for x in (-0.68, 0.68):
            m.box("Light", (x, -1.47, h + 0.27), (0.36, 2.45, 0.07))
        m.box("Light", (0, -1.47, h + 0.27), (1.2, 0.36, 0.07))


def building(m, kind, city):
    levels = ([11, 14, 16, 19] if city else [2, 3, 4, 6])[kind]
    h = levels * 2.7
    wall = (["Blue", "Glass", "Slate", "Steel"] if city else ["Adobe", "Brick", "Cream", "Clay"])[kind]
    accent = (["Steel", "Blue", "Steel", "Blue"] if city else ["Turquoise", "Red", "Turquoise", "Red"])[kind]
    m.box(wall, (0, 0, h / 2), (10, 8, h), bevel=0.41)

    def facade(mat, u, v, z, w, d, height):
        pos = [(u, -v, z), (v, u, z), (-u, v, z), (-v, -u, z)][face]
        m.box(mat, pos, (w, d, height), (0, 0, face * pi / 2))

    for face in range(4):
        half = 4 if face % 2 == 0 else 5
        span = 14 - half * 2 + 4
        for k in range(levels):
            z = k * 2.7
            facade(
                accent if k % 4 == 0 else "Steel" if city else "Cream", 0, half, z + 0.12, span, 0.37, 0.24
            )
            for j in range(4):
                x = (j - 1.5) * (span - 1) / 4
                glow = (j * 31 + k * 17 + face * 13 + kind) % 11 < 2
                if city:
                    facade(
                        "Light" if glow else "Glass", x, half + 0.1, z + 1.35, (span - 1.7) / 4, 0.14, 1.86
                    )
                    if kind != 3 or k % 2 == 0:
                        facade("Slate", x, half + 0.18, z + 1.53, (span - 1.7) / 4, 0.06, 0.085)
                else:
                    facade("Cream", x, half + 0.09, z + 1.36, 1.38, 0.21, 1.58)
                    facade("Glass", x, half + 0.22, z + 1.36, 1.12, 0.16, 1.32)
                    facade(accent, x, half + 0.32, z + 0.64, 1.53, 0.39, 0.18)
                    facade("Bark", x, half + 0.32, z + 1.36, 0.1, 0.1, 1.31)
        for sign in (-1, 1):
            facade(accent, sign * (span / 2 - 0.38), half, h / 2, 0.32, 0.5, h)
        facade(accent, 0, half, h + 0.13, span, 0.42, 0.49)
    if city:
        for s in (-1, 1):
            for j in range(kind + 1):
                m.box("Steel", (s * 4.85, -3.87 + j * 0.66, h * 0.5), (0.48, 0.44, h + 0.74), bevel=0.08)
            m.box("Light", (s * 4.92, -4.14, h * 0.7), (0.17, 0.13, h * 0.54))
        m.box(accent, (0, -4.7, 2.67), (7, 2, 0.28), bevel=0.13)
        roof(m, h, kind)
    else:
        # Wooden vigas, striped sunshade, split entry and roof parapet.
        for j in range(13):
            m.box(
                "Cream" if j % 2 else accent, ((j - 6) * 0.68, -4.88, 2.28), (0.67, 1.78, 0.18), (0.23, 0, 0)
            )
            m.box("Cream" if j % 2 else accent, ((j - 6) * 0.68, -5.73, 1.93), (0.67, 0.14, 0.38))
            m.post("Bark", ((j - 6) * 0.67, -4, h - 0.26), ((j - 6) * 0.67, -4.61, h - 0.26), 0.113)
        for side in (-1, 1):
            m.box("Bark", (side * 0.56, -4.42, 1.1), (1.13, 0.14, 2.2))
            m.box("Glass", (side * 0.56, -4.51, 1.31), (0.91, 0.1, 1.28))
            m.box("Bark", (side * 4.18, -5.49, 1), (0.2, 0.2, 2))
        m.box(wall, (-2, 1, h + 0.71), (3, 3, 1.45), bevel=0.18)


def water(m):
    for i in range(6):
        a = tau * i / 6
        m.post("Steel", (3 * cos(a), 3 * sin(a), 0), (2 * cos(a), 2 * sin(a), 9), 0.18)
        for j in range(2):
            b = a + tau / 6
            m.post(
                "Steel",
                (2.75 * cos(a), 2.75 * sin(a), j * 4),
                (2.28 * cos(b), 2.28 * sin(b), j * 4 + 4),
                0.09,
                6,
            )
    m.post("Bark", (0, 0, 8), (0, 0, 13), 3, 24)
    for i in range(28):
        a = tau * i / 28
        m.box("Honey", (2.98 * cos(a), 2.98 * sin(a), 10.5), (0.18, 0.6, 4.81), (0, 0, a))
    for h in [8, 8.48, 10.43, 12.58]:
        m.post("Steel", (0, 0, h), (0, 0, h + 0.25), 3.21, 24)
    m.post("Red", (0, 0, 13), (0, 0, 14.8), 3.5, 24, 0.12)
    for x in (-0.53, 0.53):
        m.post("Steel", (x, -3.36, 0), (x, -3.36, 13), 0.082)
    for j in range(21):
        m.box("Steel", (0, -3.37, j * 0.61), (1.13, 0.12, 0.1))


def gas(m):
    m.box("Cream", (0, 3, 1.74), (13, 4, 3.48), bevel=0.15)
    for j in range(8):
        m.box("Glass", ((j - 3.5) * 1.5, 0.94, 1.92), (1.35, 0.17, 2))
    m.box("Red", (0, 3, 3.55), (13.7, 4.74, 0.44), bevel=0.24)
    for z, mat in [(4.35, "Turquoise"), (4.66, "Cream"), (4.97, "Red")]:
        m.box(mat, (0, -2.62, z), (16, 5.1, 0.34), bevel=0.44)
    for x in (-5, 0, 5):
        m.post("Steel", (x, -2.62, 0), (x, -2.62, 4.4), 0.27, 10)
        m.box("Steel", (x, -2.62, 0.12), (3.15, 1.34, 0.24), bevel=0.36)
        for side in (-1, 1):
            p = x + side * 0.96
            m.box("Red", (p, -2.7, 0.98), (0.94, 0.78, 1.84), bevel=0.14)
            m.box("Cream", (p, -2.72, 1.47), (1, 0.87, 0.96), bevel=0.16)
            m.box("Glass", (p, -3.18, 1.58), (0.68, 0.09, 0.43))
            for j in range(5):
                m.box("Turquoise", (p + (j - 2) * 0.12, -3.26, 1.5), (0.067, 0.08, 0.14))
            m.post("Steel", (p, -3.18, 1), (p + side * 0.53, -3.17, 0.54), 0.069)
            m.post("Steel", (p + side * 0.53, -3.17, 0.54), (p + side * 0.57, -2.85, 1.41), 0.069)


def palm(m):
    for j in range(8):
        m.post("Bark", (0.12 * j, 0, j), (0.12 * (j + 1), 0, j + 1), 0.42 - j * 0.023, 7, 0.33 - j * 0.021)
    for i in range(12):
        a = i * tau / 12
        h = 2 if i % 2 else 0.8
        m.loft(
            "Lime" if i % 3 else "Leaf",
            [
                [
                    (1 + d * cos(a) - u * sin(a), d * sin(a) + u * cos(a), 8 + z + w)
                    for u, w in [(0, 0.18), (-r, 0), (0, -0.14), (r, 0)]
                ]
                for d, z, r in [(0, 0, 0.1), (1.9, h, 0.93), (3.5, h - 0.53, 0.7), (4.5, h - 2.33, 0.07)]
            ],
        )


def car(m):
    m.box("Turquoise", (0, 0, 0.85), (2.35, 4.85, 0.99), bevel=0.3)
    m.box("Glass", (0, 0.22, 1.54), (2.11, 2.53, 0.91), bevel=0.26)
    m.box("Turquoise", (0, 0.22, 2.01), (2.15, 2.6, 0.18), bevel=0.32)
    for s in (-1, 1):
        m.box("Steel", (0, s * 2.41, 0.63), (2.2, 0.2, 0.24))
        for j in (-1, 1):
            m.post("Slate", (s, 0.0 + j * 1.55, 0.47), (s * 1.27, j * 1.55, 0.47), 0.47, 12)
            m.post("Steel", (s * 1.22, j * 1.55, 0.47), (s * 1.3, j * 1.55, 0.47), 0.24, 10)
            m.box("Cream", (s * 0.81, j * 2.424, 1.09), (0.45, 0.1, 0.23))


def billboard(m):
    for x in (-4, 4):
        m.post("Steel", (x, 0, 0), (x, 0, 9), 0.3, 10)
        m.box("Slate", (x, 0, 0.28), (1.4, 1.4, 0.56))
    m.box("Orange", (0, 0, 8), (15, 0.65, 5), bevel=0.12)
    m.box("Blue", (0, -0.38, 8), (14.6, 0.18, 4.56))
    for i in range(-2, 3):
        m.box("Steel", (i * 3, -0.74, 10.54), (0.16, 1.86, 0.19))
        m.box("Light", (i * 3, -1.43, 10.4), (1.25, 0.56, 0.27))
