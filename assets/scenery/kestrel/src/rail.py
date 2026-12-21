"""Two continuous open bores. The cut is part of the rock cross section."""


def reserve_rail(g):
    # Each Kit shell has its own connected set of vertices. Pull only the
    # encroaching flanks back behind the lining, leaving the summit intact.
    roots = list(range(len(g.v)))

    def root(i):
        while roots[i] != i:
            roots[i] = roots[roots[i]]
            i = roots[i]
        return i

    for a, b, c in g.f:
        roots[root(b)] = roots[root(a)]
        roots[root(c)] = roots[root(a)]
    blocks = {}
    for i in range(len(g.v)):
        blocks.setdefault(root(i), []).append(i)
    for ids in blocks.values():
        lo, hi = np.min([g.v[i] for i in ids], 0), np.max([g.v[i] for i in ids], 0)
        if lo[0] > 649 or hi[0] < -649 or lo[1] > 482 or hi[1] < 446 or hi[2] < 52:
            continue
        for i in ids:
            x, y, z = g.v[i]
            g.v[i] = (x, max(482, y) if hi[1] + lo[1] > 928 else min(y, 446), z)


def bore(s):
    g = Kit()

    # Angular wedges are closed solids all the way from lining to hillside.
    def arch(start, end, inner, ry, rz, colors, count=20):
        for i in range(count):
            a = i * pi / count
            b = (i + 1) * pi / count

            def span(x):
                return [
                    (s * x, 464 + w * cos(t), 67 + h * sin(t))
                    for t, w, h in [
                        (a, inner, inner),
                        (a, ry, rz),
                        (b, ry, rz),
                        (b, inner, inner),
                    ]
                ]

            g.shell([span(start), span(end)], colors[i % len(colors)])

    for a, b, w, h in [(331, 403, 48, 53), (403, 519, 68, 61), (519, 652, 61, 51)]:
        arch(a, b, 13, w, h, ["526462", "475c5f", "53676b", "4a605d"], 14)
        for k in (-1, 1):
            g.box(
                s * (a + b) / 2, 464 + k * (w + 13) / 2, -4, b - a, w - 13, 71, "4d615d"
            )
        g.box(s * (a + b) / 2, 464, -4, b - a, 26, 62, slate)
    arch(317, 652, 11, 13, 13, ["293843"])
    arch(316, 333, 12.8, 24, 24, ["687979"])
    arch(314, 317, 11, 17, 17, ["d4d7c6", "b8c2b9", "a7b3ae"])
    arch(313, 315, 11, 12, 12, [orange])
    for k in (-1, 1):
        g.box(s * 484.5, 464 + k * 12, 56, 335, 2, 11, "293843")
        g.box(s * 324.5, 464 + k * 18.5, -2, 17, 11, 69, "687979")
        g.box(s * 315.5, 464 + k * 14, 49, 3, 6, 18, "b8c2b9")
        g.box(s * 314, 464 + k * 11.5, 55, 2, 1, 12, orange)
        g.box(s * 313, 464 + k * 15, 60, 1.4, 2.4, 6, coal)
        for z in [61, 64]:
            g.beam(
                (s * 311.9, 464 + k * 15, z),
                (s * 312.6, 464 + k * 15, z),
                1.5,
                1.5,
                lamp if z == 61 else aqua,
                12,
            )
        for j in range(3):
            g.box(
                s * (325 + j * 5),
                464 + k * (28 + 9 * j),
                -4,
                14,
                9,
                83 - 7 * j,
                slate if j % 2 else metal,
            )
    for x in range(326, 643, 26):
        g.box(s * x, 464, 77.1, 3.8, 3.4, 0.72, lamp)
        for k in [-1, 1]:
            g.box(s * x, 464 + k * 10.86, 64, 5, 0.31, 0.52, lamp)
    g.box(s * 315, 464, 83.5, 3, 13, 5, coal)
    for i in [-1, 0, 1]:
        g.box(s * 313.3, 464 + 3.4 * i, 84.8, 1, 2.4, 2.3, lamp)
    for j in range(8):
        x = 352 + j * 39
        g.stone(
            s * x,
            463,
            107 + 8 * sin(j * 0.6),
            43,
            37,
            16 + 5 * sin(j * 0.7),
            choice(["52784a", "698855", "60834f"]),
        )
    for k in (-1, 1):
        for j in range(8):
            g.stone(
                s * (338 + j * 40),
                464 + k * 57,
                36,
                32,
                31,
                53 + 14 * sin(j * 2.7),
                ["526657", "53724c", "536666"][j % 3],
            )
    # Blind end is beyond the entire consist even on the last frame.
    g.box(s * 650, 464, 57, 3, 25, 24, "14242c")
    put("Pass portal", g)


for s in [-1, 1]:
    bore(s)
g = Kit()
g.box(0, 464, 56, 1296, 15, 2, slate)
for y in (460.5, 467.5):
    g.box(0, y, 58.17, 1296, 0.52, 0.33, silver)
for x in range(-646, 647, 4):
    g.box(x, 464, 58, 1.35, 10, 0.21, "564939")
put("Sleeper bed", g)
