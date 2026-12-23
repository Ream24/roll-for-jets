group("05 • Ground crews")


def vehicle(tanker):
    g = Kit()
    col = olive if not tanker else "b48c49"
    g.box(0, 0, 1.3, 17, 6.1, 1.9, coal)
    rect(g, 5.1, 0, 2.1, 6.4, 6.51, 2.2, col, 0.67)
    rect(g, 4.24, 0, 4.3, 4.81, 6.3, 2.7, col, 0.58)
    rect(g, 4.27, 0, 7, 5.3, 6.7, 0.45, sage, 0.47)
    g.box(6.7, 0, 4.7, 0.14, 5.5, 2.1, glass)
    g.box(6.82, 0, 4.67, 0.22, 0.21, 2.2, coal)
    g.box(8.35, 0, 2.8, 0.34, 4, 1.22, coal)
    g.box(8.65, 0, 2, 0.56, 6.95, 0.58, metal)
    for s in [-1, 1]:
        g.box(4.64, s * 3.16, 4.73, 3.3, 0.16, 1.92, glass)
        g.box(8.33, s * 2.39, 3.2, 0.39, 1, 0.75, lamp)
        g.box(-8.57, s * 2, 2.6, 0.33, 1, 0.49, red)
        for t in (5, -3.15, -6.59):
            g.beam((t, s * 2, 1.63), (t, s * 3.6, 1.63), 3.24, 3.24, "17222a", 12)
            g.beam((t, s * 3.61, 1.63), (t, s * 3.72, 1.63), 1.69, 1.69, metal, 10)
            g.beam((t, s * 3.72, 1.63), (t, s * 3.82, 1.63), 0.75, 0.75, coal, 8)
    post(g, 4, 0, 0.7, 0.53, lamp, 7.44)
    if tanker:
        g.beam((-8.6, 0, 5), (1.6, 0, 5), 6.2, 5.1, "d7d9bb", 12)
        for x in [-7, -0.2]:
            g.beam((x - 0.51, 0, 5), (x + 0.51, 0, 5), 6.41, 5.27, orange, 12)
        for y in [-3.11, 3.11]:
            g.box(-3.52, y, 5, 10, 0.23, 0.6, orange)
        post(g, -4, 0, 0.67, 1.13, coal, 7.52)
    else:
        rect(g, -3.55, 0, 3.15, 10.5, 6.58, 2, olive, 0.3)
        rect(g, -3.55, 0, 5, 10.5, 6.27, 2.74, sage, 0.6)
        for x in [-8, -5, -2, 1]:
            g.box(x, 0, 4.95, 0.4, 6.38, 2.98, forest)
    return mesh("Tanker" if tanker else "Field truck", g)


truck = vehicle(False)
tanker = vehicle(True)
for i, (x, y) in enumerate(
    [
        (-171, 8),
        (-140, 7),
        (278, 12),
        (-326, 78),
        (178, -35),
        (-269, -230),
        (310, -180),
        (-414, 153),
        (411, 145),
        (-412, -47),
        (199, -387),
    ]
):
    obj(
        "Staged",
        truck if i % 3 else tanker,
        (x, y, 0.45),
        0.23 if i % 3 == 0 else 0,
        1.17,
    )
for s in [-1, 1]:
    patrol = obj("Patrol", truck, s=1.1)
    for f in range(1, 602):
        a = tau * (f - 1) / 600
        patrol.location = (s * (236 + 8 * cos(a)), -199 + s * 120 * sin(a), 0.42)
        patrol.rotation_euler.z = (
            pi / 2
            + (pi if s < 0 else 0)
            + atan2(8 * sin(a), 120 * cos(a))
            + (tau if a > pi else 0)
        )
        patrol.keyframe_insert("location", frame=f)
        patrol.keyframe_insert("rotation_euler", frame=f)
obj("Refuel", tanker, (-410, 362, 0.46), s=1.04)


def boxkit(c):
    g = Kit()
    g.box(0, 0, 0, 21, 9, 8, c)
    for y in (-4.65, 4.65):
        for j in range(13):
            g.box(-9.85 + j * 1.63, y, 0.28, 0.42, 0.45, 7.4, c)
    for x in [-10.64, 10.64]:
        for y in [-3, 3]:
            g.box(x, y, 0, 0.34, 0.44, 8, slate)
    for h in [0, 7.8]:
        g.box(0, 0, h, 21.72, 9.81, 0.38, slate)
    return mesh("Equipment", g)


boxes = [boxkit(c) for c in [olive, orange, "596e74", khaki, "526c71"]]
for x, y in [
    (-394, 31),
    (269, -34),
    (291, 86),
    (-269, -51),
    (-410, -60),
    (407, 4),
    (398, 73),
    (163, 87),
    (-213, -385),
    (266, -409),
]:
    for i in range(2):
        for j in range(2):
            for h in range(choice([1, 1, 2])):
                obj("Stores", choice(boxes), (x + i * 23, y + j * 11, 0.38 + 8.23 * h))
# Utility helicopter, with separate rotor shafts.
group("06 • Rescue flight")


def helicopter(p, a, s, lift=False):
    g = Kit()
    g.tower(
        0,
        0,
        2.3,
        10,
        [
            (0, 7, 3),
            (0.9, 10.7, 4.52),
            (4, 11.44, 5.09, 0.61),
            (6.33, 9.24, 4.85, -0.44),
            (8.64, 6.57, 3.33, -1.7),
        ],
        [forest, olive, "687950", sage],
        pi / 10,
    )
    g.tower(
        5.5,
        0,
        4,
        10,
        [
            (0, 5, 4.18),
            (0.77, 6.89, 4.77),
            (2.43, 6.68, 4.95),
            (4.57, 4.34, 4.35),
            (6, 2.4, 3.4, -1.7),
        ],
        [forest, "173d4d", glass, aqua],
        pi / 10,
    )
    g.beam((12.3, 0, 4.9), (5.38, 0, 10.64), 0.33, 0.5, coal)
    for side in (-1, 1):
        for j in range(2):
            g.box(-5 + j * 3.61, side * 4.79, 6, 3.13, 0.53, 2.78, glass)
        g.box(-2.44, side * 5, 4.4, 8.52, 0.46, 0.91, orange)
        g.beam((3.2, side * 4.9, 4.7), (1.5, side * 4.34, 9.2), 0.5, 0.4, coal)
        g.beam((-8, 4 * side, 1), (7.7, 4 * side, 1), 0.7, 0.71, coal, 8)
        g.beam((7.7, 4 * side, 1), (9.42, side * 4, 2.33), 0.7, 0.71, coal, 8)
        for x in (-5, 5):
            g.beam((x, side * 4, 1), (x, side * 2.54, 4), 0.52, 0.51, slate)
        g.beam((-7, side * 2.2, 10.3), (2, side * 2.2, 10.3), 3.29, 3.3, forest, 10)
        g.beam((-8.5, side * 2.2, 10.3), (-7, side * 2.2, 10.3), 2.1, 2.12, coal, 10)
    g.beam((-6, 0, 6), (-25, 0, 9), 2.8, 2.8, olive, 8)
    g.beam((-22, 0, 8.55), (-25.5, 0, 16.3), 1.1, 3.1, sage)
    g.beam((-25.5, 0, 16.3), (-26.26, 0, 17.92), 1.13, 3.13, orange)
    g.box(-20.67, 0, 8.9, 3, 11, 0.48, forest)
    g.box(-20.7, -5.7, 8.91, 2.9, 0.6, 0.51, red)
    for i in range(3):
        g.beam(
            (-15 - i * 2.5, 0, 7.42 + i * 0.4),
            (-16.1 - i * 2.5, 0, 7.6 + i * 0.4),
            3,
            3,
            orange,
            8,
        )
    post(g, 0, 0, 4, 1.03, coal, 10)
    post(g, 0, 0, 1.42, 2.05, metal, 13.2)
    post(g, 0, 0, 0.82, 0.59, red, 14.61)
    root = put("Air rescue • H07", g, p, a, s)
    g = Kit()
    for i in range(4):
        t = i * pi / 2
        for x, w, c in [(10.5, 19, coal), (21, 2, orange), (22.5, 1, ivory)]:
            g.box(x * cos(t), x * sin(t), 0, w, 1.07, 0.23, c, t)
    spin(put("Rotor", g, (0, 0, 14), parent=root), 1.6)
    g = Kit()
    for t in [0, pi / 2]:
        g.box(0, 0, 0, 8, 0.5, 0.38, ivory, t)
    rotor = put("Tail rotor", g, (-25, -1.13, 14.6), parent=root)
    rotor.rotation_euler.x = pi / 2
    spin(rotor, 2.45, 1)
    if lift:
        path(
            root,
            [
                (
                    i + 1,
                    (
                        p[0] + 4 * (1 - cos(tau * i / 600)),
                        p[1] - 2 * (1 - cos(tau * i / 600)),
                        p[2] + 10 * (1 - cos(tau * i / 600)),
                    ),
                )
                for i in range(601)
            ],
        )


helicopter((122, 48, 0.03), -0.54, 1.27, True)
helicopter((-141, -385, 0.03), 0.36, 1.14)
group("07 • Flight line")


def jet(t):
    path = ASSETS / "premium/models" / ("Plane_" + t + ".fbx")
    if not path.exists():
        path = ASSETS / "models" / path.name
    bpy.ops.wm.fbx_import(filepath=str(path))
    bpy.context.view_layer.update()
    palette = json.loads((ASSETS / "models/materials.json").read_text())
    g = Kit()
    for o in list(bpy.context.selected_objects):
        if o.type == "MESH":
            key = o.name.split("_")[-1].split(".")[0]
            m = palette.get(key, palette.get(re.sub(r"\d+$", "", key), {}))
            color = bytes(m.get("color", [86, 103, 112])).hex()
            c = {
                "Paint": "6a7f75",
                "Glow": "!70d9ff",
                "Signal": "ef5e21",
                "White": "c5d3d1",
            }.get(key, color)
            if m.get("material") == "Neon" and not c.startswith("!"):
                c = "!" + c
            k = len(g.v)
            g.v.extend([tuple(o.matrix_world @ v.co) for v in o.data.vertices])
            for f in o.data.polygons:
                g.face([i + k for i in f.vertices], c)
        bpy.data.objects.remove(o, do_unlink=True)
    return mesh(t + " • flight line", g)


jets = [jet(t) for t in ["Rare", "Common", "Legendary"]]
for s in (-1, 1):
    for j in range(4):
        ob = jets[(j + (s == 1)) % 3]
        scale = 1.7
        height = 1.49 - scale * min(v.co.z for v in ob.vertices)
        park = obj("Ready", ob, (s * 155, -124 - 51 * j, height), -s * 1.84, scale)
        g = Kit()
        for xx, yy in ((0, -5), (-3.2, 3.1), (3.2, 3.1)):
            post(g, xx, yy, height - 1, 0.21, metal, 1.1, 8)
            g.beam((xx - 0.5, yy, 1.27), (xx + 0.5, yy, 1.27), 1.97, 1.97, coal, 10)
            g.beam((xx - 0.55, yy, 1.27), (xx + 0.55, yy, 1.27), 0.87, 0.87, silver, 10)
        put("Gear", g, (s * 155, -124 - 51 * j, 0), -s * 1.84)
        label(
            "0" + str(j + 1),
            (s * 109, -124 - 51 * j, 0.428),
            9.2,
            ivory,
            -s * pi / 2,
            True,
        )
for i, x in enumerate([-225, 75, 225]):
    ob = jets[i]
    obj("Standby", ob, (x, 192, 1.1 - 1.6 * min(v.co.z for v in ob.vertices)), 0, 1.6)

# Raised service islands between aircraft
for sign in [-1, 1]:
    for j in range(3):
        y = -149 - j * 51
        g = Kit()
        g.box(0, 0, 0.37, 11, 6, 1.8, slate)
        g.box(0, 0, 2.15, 11.1, 6.1, 0.64, orange)
        rect(g, 0, 0, 2.76, 10.9, 6.04, 3.32, olive, 0.66)
        for k in range(7):
            g.box(-3.8 + k * 0.7, -3.08, 3.41, 0.4, 0.18, 2, coal)
        for dx in [-3.9, 3.9]:
            g.beam((dx, -3.34, 1.57), (dx, 3.34, 1.57), 2.3, 2.3, coal, 10)
        for dx in [-9, 9]:
            g.tower(
                dx,
                0,
                0.3,
                6,
                [(0, 0.89), (1, 0.57), (1.6, 0.45), (2.5, 0.19)],
                [orange, ivory, orange],
            )
        put("Ground power", g, (sign * 172, y, 0))
for s in [-1, 1]:
    for x, y in [
        (202, -147),
        (202, -249),
        (278, -46),
        (282, -270),
        (191, 74),
        (57, 76),
    ]:
        g = Kit()
        post(g, 0, 0, 3.4, 1.35, olive)
        post(g, 0, 0, 24, 0.44, metal)
        g.box(0, 0, 23, 9, 1, 1, slate)
        for dx in (-3, 0, 3):
            g.box(dx, 0, 24, 2.86, 1.5, 2.86, forest)
            g.box(dx, -0.86, 24.26, 2.45, 0.31, 2.37, "!ffedad")
        put("Apron lighting", g, (s * x, y, 0.42), 0.2 * s)
# Cockpit braces, sill, door handles and a winch light.
for o in list(sc.objects):
    if not o.name.startswith("Air rescue"):
        continue
    g = Kit()
    for s in [-1, 1]:
        g.beam((11.66, s * 2.35, 5.33), (6.96, s * 3.13, 9.79), 0.32, 0.42, coal)
        g.beam((7.1, s * 3.31, 9.76), (2.25, s * 3.31, 9.68), 0.34, 0.32, coal)
        g.box(-1.54, s * 5.1, 5.3, 1.06, 0.21, 0.23, ivory)
        g.box(-3.19, s * 5.11, 6.38, 0.22, 0.29, 2.78, forest)
        g.box(-4, s * 5.08, 4.9, 4, 0.28, 0.21, gold)
    g.beam((9.75, 0, 3.96), (10.56, 0, 3.52), 1.77, 1.54, coal, 10)
    g.beam((10.56, 0, 3.52), (10.83, 0, 3.39), 1.53, 1.32, lamp, 10)
    put("Glazing", g, parent=o)
