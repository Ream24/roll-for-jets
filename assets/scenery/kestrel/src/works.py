def ops(x, y, angle, title, w=60, d=32, h=15):
    g = Kit()
    rect(g, 0, 0, 0, w, d, h, olive)
    rect(g, 0, 0, 0, w + 1, d + 1, 2.1, slate)
    rect(g, 0, 0, h, w + 2, d + 2, 1.4, forest)
    rect(g, 0, 0, h + 1.4, w, d, 0.67, metal)
    for s in [-1, 1]:
        g.box(0, s * d / 2, h - 1.42, w - 2, 0.35, 1.2, khaki)
        g.box(0, s * d / 2, h - 6.2, w - 3, 0.6, 4.35, coal)
        for k in range(int((w - 3) / 5)):
            g.box(
                -w / 2 + 4.1 + 5 * k,
                s * (d / 2 + 0.38),
                h - 5.8,
                4.42,
                0.34,
                3.54,
                choice([glass, glass, "337990"]),
            )
            g.box(
                -w / 2 + 4.1 + 5 * k, s * (d / 2 + 0.6), h - 3.1, 4.3, 0.12, 0.36, aqua
            )
        for j in range(3):
            g.box(s * w / 2, j * 6 - 7, 1, 1.1, 1.3, h - 1, sage)
        for j in range(4):
            g.box(s * (w / 2 + 0.2), d * 0.27, 5 + j * 0.9, 0.4, 5, 0.54, coal)
    g.box(-w * 0.27, -d * 0.5 - 0.4, 0, 9, 0.9, 8, coal)
    g.box(-w * 0.27, -d * 0.5 - 1, 7.7, 12, 4, 0.63, orange)
    for i in [-1, 1]:
        g.box(-w * 0.27 + i * 1.95, -d * 0.5 - 1, 1, 3.64, 0.55, 6.45, metal)
    g.box(w * 0.12, -d * 0.5 - 0.36, 2, 27, 0.8, 5.25, forest)
    g.box(w * 0.12, -d * 0.5 - 0.8, 2, 0.81, 0.2, 5.25, orange)
    for i in [-1, 1]:
        rect(g, i * 10, 3, h + 1.6, 10, 8, 2.7, silver, 0.75)
        post(g, i * 10, 3, 0.6, 3.2, slate, h + 4.28)
        post(g, i * 10, 3, 0.3, 1.1, metal, h + 4.86)
    o = put(title, g, (x, y, 0.33), angle)
    label(title, (w * 0.12, -d * 0.5 - 0.86, 4.8), 3.7, ivory, 0, False, o)


def tank(x, y, s=1):
    g = Kit()
    g.tower(
        0,
        0,
        0,
        16,
        [
            (0, 10),
            (1.2, 10),
            (1.2, 9.5),
            (5, 9.5),
            (7, 9.5),
            (14, 9.5),
            (16, 9.5),
            (20, 9.5),
            (21, 10),
            (23, 3),
            (24, 3),
        ],
        [
            slate,
            forest,
            "aab0a0",
            orange,
            "d6dcc8",
            orange,
            "d6dcc8",
            metal,
            ivory,
            slate,
        ],
    )
    rail(g, 0, 0, 21, 9.6, 16, 1.9)
    for xx in (-1.1, 1.1):
        post(g, xx, -10, 21, 0.19, slate)
    for i in range(16):
        g.box(0, -10, i * 1.36, 2.6, 0.39, 0.2, metal)
    put("Jet fuel", g, (x, y, 0.3), 0, s)


def bunker(x, y, yaw, idx, s=1):
    # Buried concrete vaults with dark, recessed blast doors.
    g = Kit()
    for i in range(16):
        a, b = i * pi / 16, (i + 1) * pi / 16
        for y0, y1, r, c in [
            (-27, 29, 39, "666f5c"),
            (-26, 29, 42, choice([olive, "56694c", "6d7950"])),
            (-31, -26, 39, "aab19f"),
            (-32, -31.1, 35, coal),
            (-33, -32, 34, sage),
        ]:
            g.shell(
                [
                    [
                        (cos(k) * rad, t, 4 + sin(k) * rad * 0.73)
                        for k, rad in [(a, r - 5), (a, r), (b, r), (b, r - 5)]
                    ]
                    for t in (y0, y1)
                ],
                c,
            )
    for sign in (-1, 1):
        g.box(sign * 32, -1, 0, 13, 58, 8, slate)
        g.box(sign * 31, -31, 0, 5, 4, 9, sage)
        g.box(sign * 27, -32, 0, 2, 2, 11, orange)
        g.box(sign * 27, -33.16, 4, 2, 0.36, 3.8, ivory)
    # Separate bands of green and ochre armour around the concrete vault.
    for i in range(16):
        a, b = i * pi / 16, (i + 1) * pi / 16
        for j in range(5):
            t0 = -26 + 11 * j
            paint = [olive, forest, "849053", "7b825a", "4c624b"][
                (i * 3 + j * 2 + int(i / 2) + idx) % 5
            ]
            g.shell(
                [
                    [
                        (cos(k) * rad, t, 4 + sin(k) * rad * 0.73)
                        for k, rad in [(a, 41.83), (a, 42.23), (b, 42.23), (b, 41.83)]
                    ]
                    for t in (t0, t0 + 11)
                ],
                paint,
            )
    g.box(0, -17, 0.2, 55, 1.2, 20, coal)
    for j in range(-5, 6):
        g.box(4.85 * j, -17.8, 0.4, 4.7, 1, 18.3, forest)
        g.box(4.85 * j, -18.48, 4.5, 4.7, 0.3, 1.12, sage)
    g.box(0, -24, 18.6, 44, 12, 2, olive)
    g.box(0, -31, 21, 20, 1.45, 6.9, forest)
    for i in [-1, 1]:
        g.box(i * 11, -31.2, 21, 1.9, 1, 6.6, orange)
    for j in range(-2, 3):
        g.box(j * 9, -30, 18.5, 4, 0.5, 0.5, lamp)
    for s in [-1, 1]:
        g.box(19 * s, -18.54, 10, 0.54, 0.24, 16, olive)
        for i in range(3):
            g.beam(
                (3 * s, -18.75, 8 + i * 2.35),
                (s * (9 + 1.6 * i), -18.75, 10 + i * 2.35),
                0.27,
                1.28,
                khaki,
            )
    g.beam((-2, -18.74, 13.2), (0, -18.74, 8.5), 0.3, 1.53, orange)
    g.beam((2, -18.74, 13.2), (0, -18.74, 8.5), 0.3, 1.53, orange)
    post(g, 0, 0, 1.8, 0.6, red, 34)
    o = put("Vault " + str(idx), g, (x, y, 0.2), yaw, s)
    label("B - 0" + str(idx), (0, -31.83, 24.5), 5.24, ivory, 0, False, o)


def mast(x, y, z, h=60):
    g = Kit()
    for i in range(8):
        w = 6 - i * 0.55
        r = w - 0.55
        col = ivory if i % 2 else vermilion
        a = h / 8
        for j in range(4):
            t = pi / 4 + j * pi / 2
            v = (cos(t) * w, sin(t) * w, i * a)
            q = (cos(t) * r, sin(t) * r, (i + 1) * a)
            g.beam(v, q, 0.75, 0.75, col)
            g.beam(v, (-q[1], q[0], q[2]), 0.4, 0.4, col)
            g.beam(v, (-v[1], v[0], v[2]), 0.5, 0.5, col)
    g.box(0, 0, h, 6, 6, 1, slate)
    antenna(g, 0, 0, h, 16)
    for dx in [-1, 1]:
        g.beam((dx * 2, 0, h - 11), (dx * 5, 0, h - 11), 7, 7, ivory, 12)
        g.beam((dx * 5, 0, h - 11), (dx * 5.5, 0, h - 11), 5, 5, silver, 12)
    put("Communications relay", g, (x, y, z))


def dome(x, y, z, r):
    g = Kit()
    g.tower(
        0,
        0,
        0,
        12,
        [
            (0, 1.06 * r),
            (6, 1.06 * r),
            (8, 0.81 * r),
            (14, 0.81 * r),
            (16, 0.97 * r),
            (19, 0.97 * r),
        ],
        [forest, sage, olive, ivory, orange],
    )
    rail(g, 0, 0, 19, r, 12, 2.4)
    put("Radar plinth", g, (x, y, z))
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=3, radius=r, location=(x, y, z + 19 + 0.41 * r)
    )
    o = bpy.context.object
    o.name = "Geodesic radome"
    for mat in [ivory, "dbe4d9", "c4d2ce", snow]:
        o.data.materials.append(material(mat))
    for f in o.data.polygons:
        f.material_index = choice([0, 0, 1, 1, 1, 2, 3])
    for cc in list(o.users_collection):
        cc.objects.unlink(o)
    C.objects.link(o)


def watch(x, y, heading=0):
    g = Kit()
    for i in [-1, 1]:
        for j in [-1, 1]:
            g.beam((i * 5.8, j * 5.8, 0), (i * 4.4, j * 4.4, 18), 1, 1, forest)
            g.beam((i * 5.8, j * 5.8, 0), (-i * 4.4, j * 4.4, 18), 0.56, 0.54, olive)
    for w, z, h, c in [
        (15, 17, 1.1, slate),
        (11, 18, 3.6, sage),
        (11, 21.6, 3.2, glass),
        (13, 24.8, 1, olive),
        (11, 25.8, 0.6, forest),
    ]:
        g.box(0, 0, z, w, w, h, c)
    for a in range(4):
        t = a * pi / 2
        g.box(5.4 * cos(t), 5.4 * sin(t), 21.1, 0.7, 0.5, 4, khaki, t)
        g.box(7.2 * cos(t), 7.2 * sin(t), 20.1, 0.24, 14.4, 0.28, silver, t)
        for s in [-1, 1]:
            g.box(7.2 * s, 7.2, 18, 0.3, 0.3, 2.2, silver, t)
    antenna(g, 3, -3, 26, 8)
    put("Lookout", g, (x, y, 0), heading)


group("03 • Base operations")
ops(-153, 41, 0, "FLIGHT OPS", 57, 38, 16)
ops(-221, 47, 0, "RESCUE", 52, 28, 12)
ops(256, 48, 0, "LOGISTICS", 64, 40, 17)
ops(320, 53, 0, "DEPOT", 48, 31, 11)
for i in range(3):
    for j in range(2):
        tank(-298 - 27 * i, 15 + 27 * j, 1.13)
for i in range(3):
    bunker(355, -96 - 112 * i, -pi / 2, i + 1)
    bunker(-340, -136 - 112 * i, pi / 2, i + 4, 0.91)
for x, y in [
    (-455, 98),
    (458, -84),
    (308, -421),
    (-217, -463),
    (-62, -381),
    (62, -381),
    (-470, 372),
    (470, 372),
]:
    watch(x, y)
mast(371, 56, 0.2, 68)
mast(-213, 70, 0, 49)
windsock(50, -113, 0.3)
windsock(-50, -323, 0.3)
