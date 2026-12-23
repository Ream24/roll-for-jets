"""Task 47. Every piece is an actual solid prototype. Staging uses only #70 curves."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from forge import (
    Kit,
    imported,
    ROOT,
    VFX,
    MODELS,
    TIERS,
    bpy,
    landmarks,
    plane,
    reference,
    save,
    vec,
    np,
    tau,
    sin,
    cos,
    tree,
)
from flame import piece
from fx_palette import ACCENTS
from mathutils import Vector

DEST = ROOT / "effects"
HANGAR = MODELS.parent / "hangar"
PAD = HANGAR / "Stations" / "RollPad"
WHITE = [255, 251, 222]
FIRE = [255, 105, 19]
BLUE = [76, 203, 255]
GOLD = [255, 185, 18]
DIM = [56, 61, 83]
FADE = [[0, 0], [0.64, 0], [1, 1]]
FAST = [[0, 0], [0.16, 0.06], [0.42, 1], [1, 1]]
SCENES = {}


def make(name, life, parts):
    SCENES[name] = {"lifetime": life, "pieces": parts}


def ball(m, key, r=1, center=(0, 0, 0)):
    m.tube(
        key,
        [np.array(center) + [0, r * y, 0] for y in (-0.98, -0.68, 0, 0.68, 0.98)],
        [r * x for x in (0.19, 0.74, 1, 0.74, 0.19)],
        9,
    )


def hoop(m, key, r=1, y=0, w=0.13, n=24):
    m.tube(key, [(r * cos(a), y, r * sin(a)) for a in [tau * j / n for j in range(n)]], w, 6, True)


def shifted_guide(path, p):
    data = reference(path)
    for obj in bpy.context.scene.objects:
        obj.location += Vector((p[0], -p[2], -p[1]))
    return data


def stage(key, color, spin=0, start=0, stop=0.34, scale=1):
    a = piece(key, 1, (color, color), spin=(spin, spin))
    a["scale"] = [[0, 0.035], [max(0.001, start), 0.035], [stop, scale], [0.86, scale], [1, scale * 1.04]]
    a["transparency"] = [[0, 1], [max(0.001, start), 1], [min(stop, start + 0.055), 0], [0.83, 0], [1, 1]]
    if key.startswith(("Veil", "Crystal")):
        a["transparency"][2][1] = a["transparency"][3][1] = 0.48
    return a


def hardware(t):
    data = reference(plane(t))
    refs = landmarks(data)
    gun = data["Weapon_Glow"][0] if t != "Legendary" else data["Weapon_Signal"][0]
    weapon = tree({k: v for k, v in data.items() if k.startswith("Weapon_")})
    for s, side in [(-1, "Left"), (1, "Right")]:
        barrel = gun[s * gun[:, 0] > 0.8]
        rim = barrel[barrel[:, 2] < barrel[:, 2].min() + 0.016]
        p = rim.mean(0)
        if t == "Uncommon":
            p[0] = s * 1.51
        if t == "Exotic":
            p[:2] = s * 1.93, -0.78
        if t == "Ethereal":
            p[:2] = s * 2.64, -0.78
        refs["Muzzle" + side] = vec(weapon.find_nearest(p)[0])
    refs["Muzzle"] = refs["MuzzleLeft"]
    # The rest geometry is in the left weapon frame, instanced at both mouths.
    m = Kit("Fx", refs)
    x, y, z = refs["Muzzle"]
    m.disk("FloatLight51", x, y, z - 0.99, 0.109, 2.1, 9, 0.48)
    for j in range(7):
        a = tau * j / 7
        m.gem(
            "Ray51",
            (x, y, z - 0.13),
            (x + 0.91 * cos(a), y + 0.91 * sin(a), z - 1.42 + 0.4 * (j % 2)),
            0.219,
        )
    m.torus("Sun51", (x, y, z - 0.56), 0.81, 0.123)
    p = refs["WingtipLeft"]
    m.tube(
        "Ice51",
        [np.array(p) + [0, 0.21 * sin(j * 0.7), j * 1.56] for j in range(6)],
        [0.15, 0.22, 0.21, 0.17, 0.13, 0.084],
    )
    m.export(DEST / ("Weapon_" + t))
    return {
        "Ref_" + k: refs[k]
        for k in (
            "Muzzle",
            "MuzzleLeft",
            "MuzzleRight",
            "WingtipLeft",
            "WingtipRight",
            "EngineNozzle",
            "Nose",
            "FuelTank",
        )
    }


def enemy_sockets():
    """Find wing fracture points, the rear exhaust and the keel on actual FBX vertices."""
    result = {}
    for kind in ("Scout", "Interceptor", "Gunship", "Bomber"):
        kit = imported(MODELS / kind)
        verts = np.vstack([v[0] for v in kit.values()])
        width = verts[:, 0].max()
        rear = kit[kind + "_Ember"][0]
        anchor = rear[rear[:, 2].argmax()]
        refs = {"Ref_EngineNozzle": vec(anchor)}
        for side, sign in [("Left", -1), ("Right", 1)]:
            target = np.array([sign * width * 0.67, 0, width * 0.08])
            point = verts[np.linalg.norm(verts - target, axis=1).argmin()]
            assert sign * point[0] > width * 0.4
            refs["Ref_Wing" + side] = vec(point)
        centerline = verts[(abs(verts[:, 0]) < 1.0) & (abs(verts[:, 2]) < 2.5)]
        refs["Ref_FuelTank"] = vec(centerline[centerline[:, 1].argmin()])
        result[kind] = refs
    return result


def blasts():
    """Flight.fbx solids. JetBlast supplies wing/engine positions and ballistic orientation."""
    hot = [255, 242, 145]
    blue = [49, 201, 255]
    orange = [255, 87, 5]
    red = [211, 13, 53]
    parts = []

    def layer(mesh, n, speed, shape, gravity, drag, sizes, fades, colors, spin=(-95, 95)):
        p = piece(mesh + "52", n, (WHITE, FIRE), speed, shape, 0.24, 68,
                  gravity, drag, spin)
        p.update(scale=sizes, transparency=fades, color=colors)
        parts.append(p)

    # A short welding flash opens into a luminous fuel core. No persisting white sphere.
    layer("FloatLight", 1, (0, 0), "point", -2, 0,
          [[0, 0.5], [0.045, 4.7], [0.14, 3.3], [0.31, 1.8], [1, 0.1]],
          [[0, 0.1], [0.1, 0], [0.34, 1], [1, 1]],
          [[0, blue], [0.045, WHITE], [0.16, hot], [1, orange]])
    layer("VeilLegendary", 1, (0, 0), "point", -3, 0,
          [[0, 0.6], [0.09, 6.1], [0.26, 7.5], [1, 8]],
          [[0, 0.35], [0.07, 0.56], [0.25, 1], [1, 1]],
          [[0, blue], [0.09, GOLD], [1, red]])
    # Stagger the outer flames and the hot inner lobes. Slate is a cluster of
    # closed overlapping volumes, also used later for the cooling smoke.
    layer("Slate", 8, (10, 15), "sphere", -4, 2.4,
          [[0, 0.22], [0.10, 2.45], [0.22, 2.74], [0.4, 1.22], [1, 0.15]],
          [[0, 0.16], [0.17, 0.19], [0.35, 0.44], [0.52, 1], [1, 1]],
          [[0, GOLD], [0.085, orange], [0.21, [254, 51, 6]], [0.35, red], [1, DIM]])
    layer("Ember", 9, (6, 12), "sphere", -5, 2.8,
          [[0, 0.2], [0.08, 1.98], [0.19, 2.39], [0.32, 1.35], [1, 0.15]],
          [[0, 0], [0.19, 0.03], [0.43, 1], [1, 1]],
          [[0, WHITE], [0.075, hot], [0.18, [255, 161, 6]], [0.3, orange], [1, red]])
    layer("Slate", 7, (6, 11), "cone", -5.2, 1.8,
          [[0, 0.2], [0.24, 1.52], [0.49, 2.32], [1, 3.33]],
          [[0, 1], [0.15, 1], [0.33, 0.36], [0.57, 0.5], [1, 1]],
          [[0, orange], [0.27, [134, 54, 59]], [0.46, [52, 42, 66]], [1, [117, 114, 139]]])
    # Tapered shards of light travel lengthwise. Gravity bends their paths.
    for n, shade, end in [(8, hot, orange), (5, blue, [117, 76, 255])]:
        layer("Ice", n, (26, 43), "sphere", 15, 1.55,
              [[0, 0.28], [0.102, 1.28], [0.21, 0.8], [0.48, 0.18], [1, 0.1]],
              [[0, 0], [0.21, 0.04], [0.52, 1], [1, 1]],
              [[0, WHITE], [0.06, shade], [0.31, end], [1, red]], (0, 0))
    layer("Ray", 11, (13, 30), "sphere", 19, 1.2,
          [[0, 0.3], [0.08, 1.05], [0.43, 0.58], [1, 0.15]],
          [[0, 0], [0.39, 0.05], [0.75, 1], [1, 1]],
          [[0, WHITE], [0.25, GOLD], [0.57, orange], [1, red]], (-510, 520))
    make("Explosion", 1.92, parts)
    # Ground impacts have a low, short pressure front and no aircraft wreckage.
    make("BombBlast", 1.92, parts + [
        piece("Sun52", 1, (GOLD, FIRE), size=(0.45, 28),
              alpha=[[0, 0.42], [0.14, 0.86], [0.22, 1], [1, 1]]),
        piece("Steel52", 4, (FIRE, DIM), (7, 15), "cone", 0.3, 59, 22, 1,
              (-510, 490), (0.49, 0.16), FAST),
    ])


def combat():
    refs = landmarks(reference(plane("Rare")))
    m = Kit("Fx", refs)
    ball(m, "FloatLight52")
    ball(m, "Ember52")
    ball(m, "VeilLegendary52")
    m.gem("Ray52", (0, -0.34, 0), (0.11, 0.76, 0.14), 0.185)
    m.gem("Steel52", (-0.24, -0.3, 0), (0.32, 0.44, 0.31), 0.35)
    hoop(m, "Sun52", 1, 0.02, 0.1)
    ball(m, "Slate52", 0.8)
    for j in range(3):
        ball(m, "Slate52", 0.55, (0.58 * cos(tau * j / 3), 0.12, 0.58 * sin(tau * j / 3)))
    m.disk("Gold52", 0, 0, 0, 0.48, 0.21, 14)
    m.torus("Gold52", (0, 0, 0.115), 0.374, 0.092, 14)
    m.disk("Gold52", 0, 0, 0.146, 0.23, 0.17, 4)
    m.tube("Ice52", [(0, 0, z) for z in (-2.4, -1.6, 1.3, 3.8)], [0.09, 0.16, 0.135, 0.04], 6)
    m.export(DEST / "Flight")
    make(
        "MuzzleFlash",
        0.155,
        [
            piece(k, 1, (WHITE, FIRE), size=(0.38, 1.44), alpha=FADE)
            for k in ("FloatLight51", "Sun51", "Ray51")
        ],
    )
    make(
        "WingtipStream",
        0.24,
        [piece("Ice51", 1, (WHITE, BLUE), size=(0.75, 1.35), alpha=[[0, 0.36], [0.73, 0.46], [1, 1]])],
    )
    make(
        "HitSpark",
        0.49,
        [
            piece("FloatLight52", 1, (WHITE, GOLD), size=(0.9, 0.05), alpha=FAST),
            piece(
                "Ray52",
                19,
                (WHITE, FIRE),
                (7, 19),
                "sphere",
                0.13,
                180,
                12,
                2,
                (-640, 640),
                (1.2, 0.18),
                FADE,
            ),
        ],
    )
    blasts()
    make(
        "CrashSmoke",
        1.85,
        [
            piece(
                "Slate52",
                14,
                (DIM, [178, 188, 198]),
                (2.6, 8.5),
                "cone",
                0.8,
                16,
                -2,
                0.44,
                (-85, 95),
                (0.45, 2.1),
                FADE,
            ),
            piece(
                "Ray52",
                20,
                (GOLD, FIRE),
                (3, 12),
                "cone",
                0.38,
                37,
                2,
                0.81,
                (-410, 425),
                (0.74, 0.04),
                FADE,
            ),
        ],
    )
    make(
        "CoinBurst",
        1.2,
        [
            piece(
                "Gold52",
                18,
                (WHITE, GOLD),
                (9, 17),
                "cone",
                0.73,
                23,
                2,
                1.23,
                (340, 690),
                (0.86, 0.64),
                FADE,
            )
        ],
    )
    make(
        "SpeedStreaks",
        0.51,
        [
            piece(
                "Ice52",
                22,
                ([168, 220, 254], WHITE),
                (51, 82),
                "ring",
                11,
                0,
                0,
                0,
                (0, 0),
                (0.61, 1.6),
                [[0, 0.95], [0.29, 0.17], [0.78, 0.42], [1, 1]],
            )
        ],
    )


def stations():
    shifted_guide(HANGAR / "Building" / "Door", (0, 0, 1.92))
    m = Kit("Fx", {"DoorSeam": [0, 0, 0]})
    ball(m, "Cloud53")
    for j in range(4):
        ball(m, "Cloud53", 0.69, (0.72 * cos(tau * j / 4), 0.45, 0.72 * sin(tau * j / 4)))
    m.export(DEST / "Steam")
    make(
        "DoorSteam",
        1.49,
        [
            piece(
                "Cloud53",
                7,
                (WHITE, [158, 193, 225]),
                (1.7, 6),
                "cone",
                0.71,
                26,
                -1.53,
                0.61,
                (-100, 112),
                (0.28, 1.58),
                [[0, 0.47], [0.42, 0.24], [1, 1]],
            )
        ],
    )
    for gold in (False, True):
        path = HANGAR / "Stations" / ("LuckyLever" if gold else "RollLever")
        data = reference(path)
        knob = np.concatenate([p for k, (p, f) in data.items() if k.startswith("Knob_")])
        origin = (knob.max(0) + knob.min(0)) / 2
        for o in bpy.context.scene.objects:
            o.location += Vector((origin[0], -origin[2], -origin[1]))
        m = Kit("Fx", {"Knob": [0, 0, 0]})
        key = "Sun54" if gold else "Ice54"
        m.gem(key, (0, -0.2, 0), (0.12, 0.64, 0.26), 0.176)
        parts = [
            piece(
                key,
                24,
                (WHITE, GOLD if gold else BLUE),
                (4, 10),
                "sphere",
                0.57,
                180,
                6,
                1.2,
                (-480, 525),
                (0.88, 0.16),
                FADE,
            )
        ]
        if gold:
            m.disk("Gold54", 0, 0, 0, 0.32, 0.184, 12)
            m.torus("Gold54", (0, 0, 0.096), 0.26, 0.092, 12)
            parts.append(
                piece(
                    "Gold54",
                    8,
                    (WHITE, GOLD),
                    (4.5, 9),
                    "cone",
                    0.64,
                    51,
                    13,
                    0.83,
                    (327, 680),
                    (0.96, 0.55),
                    FADE,
                )
            )
        name = "GoldLeverSparks" if gold else "LeverSparks"
        make(name, 0.77, parts)
        m.export(DEST / name)


def pad(t=None):
    data = reference(PAD)
    height = max(p[:, 1].max() for p, f in data.values())
    for o in bpy.context.scene.objects:
        o.location.z -= height
    if t:
        with bpy.data.libraries.load(str(plane(t).with_suffix(".blend"))) as (src, dst):
            dst.objects = [n for n in src.objects if n == "Hull" or n.startswith("Hull_")]
        for o in dst.objects:
            if o.type != "MESH":
                continue
            o.name = "Guide." + o.name
            o.location.z += 4.4
            o.hide_render = True
            o.hide_select = True
            for mat in o.data.materials:
                if not mat.name.startswith("Guide."):
                    mat.name = "Guide." + mat.name
            bpy.context.scene.collection.objects.link(o)
    return Kit("Fx", dict(Pad=[0, 0, 0], Rise=[0, 4.4, 0]))


def reveal():
    m = pad()
    for j in range(3):
        hoop(m, "Ice5" + str(5 + j), 5.86 - j * 0.79, 0.12 + j * 0.38, 0.148)
    m.gem("FloatLight55", (0, 0, 0), (0, 1.36, 0), 0.19)
    m.tube("VeilRare55", [(0, 0, 0), (0, 6, 0), (0, 17, 0)], [1.6, 1.12, 2.8], 12)
    m.tube("FloatLight56", [(0, 0, 0), (0, 16.9, 0)], [0.48, 0.24], 8)
    for j in range(8):
        a = tau * j / 8
        m.tube(
            "Ice58",
            [(1.25 * cos(a + k * 0.38), 2.1 * k, 1.25 * sin(a + k * 0.38)) for k in range(9)],
            0.115,
            5,
        )
    m.export(DEST / "Pad")
    make(
        "PadCharge",
        1.6,
        [
            piece(
                "Ice5" + str(5 + j),
                1,
                (BLUE, WHITE),
                (j + 0.4, j + 0.4),
                spin=(22, 22),
                size=(1, 0.79),
                alpha=FADE,
            )
            for j in range(3)
        ]
        + [
            piece(
                "FloatLight55",
                19,
                (BLUE, WHITE),
                (2, 6),
                "ring",
                4.25,
                0,
                -1,
                0.37,
                (0, 18),
                (0.33, 1.13),
                FADE,
            )
        ],
    )
    make(
        "RollBeam",
        1.32,
        [stage("VeilRare55", BLUE), stage("FloatLight56", WHITE), stage("Ice58", BLUE, 124)],
    )
    for t, color in TIERS.items():
        hue = list(bytes.fromhex(color))
        make(
            "LandBurst" + t,
            0.92,
            [
                piece("Ice55", 1, (WHITE, hue), size=(0.11, 1.46), alpha=FADE),
                piece(
                    "FloatLight55",
                    29,
                    (hue, WHITE),
                    (5, 13),
                    "cone",
                    1.9,
                    65,
                    9,
                    0.89,
                    (-330, 330),
                    (1.13, 0.14),
                    FADE,
                ),
            ],
        )
    SCENES["LandBurst"] = SCENES["LandBurstCommon"]


def cinematic(t):
    m = pad(t)
    hue, light = [list(bytes.fromhex(c)) for c in ACCENTS[t]]
    parts = []

    def add(key, color, start=0, spin=0, duration=0.19):
        parts.append(stage(key, color, spin, start, start + duration))

    def radial(a, r, y):
        return (r * cos(a), y, r * sin(a))

    core = "Flux" + t + "60"
    rim = "Spark" + t + "60"
    hoop(m, core, 5.55, 0.18, 0.19, 32)
    for j in range(10):
        a = tau * j / 10
        m.gem(core, radial(a, 5.49, 0.19), radial(a + 0.24, 5.96, 2.1), 0.213)
    add(core, hue, 0, 27)
    if t == "Mythic":
        for j in range(7):
            a = tau * j / 7
            key = "SparkMythic" + str(61 + j)
            m.tube(
                key,
                [radial(a + k * 0.2, 5.39 - 0.46 * k, 0.23 + k * 1.41) for k in range(7)],
                [0.18, 0.26, 0.42, 0.49, 0.35, 0.21, 0.08],
            )
            m.gem(key, radial(a + 0.5, 4, 3.8), radial(a + 0.73, 5.3, 7.3), 0.54)
            add(key, light, j * 0.052, 72)
    elif t == "Exotic":
        for j in range(9):
            a = tau * j / 9
            for prefix, color, w in [("VeilExotic", hue, 1.22), ("SparkExotic", light, 0.31)]:
                key = prefix + str(61 + j)
                m.tube(
                    key,
                    [
                        radial(a, 0.8, 0.2),
                        radial(a, 3.32, 1.5),
                        radial(a + 0.22, 5.92, 4.6),
                        radial(a + 0.46, 7, 7.45),
                    ],
                    [0.19, w * 0.71, w, 0.12],
                    6,
                )
                add(key, color, j * 0.037, 16, 0.33)
    elif t == "Chromatic":
        for j, c in enumerate(("ff1b42", "ff8618", "ffd317", "16fa75", "21c3ff", "742bff", "f322ce")):
            key = "SparkChromatic" + str(61 + j)
            a = tau * j / 7
            m.gem(key, radial(a, 5.5, 0.23), radial(a + 0.51, 6.6, 8.7), 1.04, 4)
            m.gem(key, radial(a + 0.32, 6.38, 1.3), radial(a + 0.58, 7.1, 5.1), 0.51, 4)
            add(key, list(bytes.fromhex(c)), j * 0.046, 59)
    elif t == "DarkMatter":
        ball(m, "Void61", 1.72, (0, 8.1, 0))
        add("Void61", [12, 1, 29], 0.11)
        for j in range(4):
            a = tau * j / 4
            key = "SparkDarkMatter" + str(61 + j)
            m.tube(
                key,
                [
                    radial(a + k * 0.43, 5.8 - 0.22 * k + (-1) ** k * 0.72, 0.19 + k * 0.45)
                    for k in range(18)
                ],
                0.188,
                6,
            )
            add(key, light, j * 0.055, -114)
            m.tube(rim, [radial(a + k * 0.28, 5.6 - 0.137 * k, 0.2 + k * 0.32) for k in range(25)], 0.245)
        add(rim, hue, 0.02, 91)
    elif t == "Godly":
        m.torus("Gold61", (0, 5.14, -1.96), 5.03, 0.49, 40, 8)
        m.torus(rim, (0, 5.14, -1.62), 4.95, 0.19, 40)
        add("Gold61", GOLD, 0.05)
        add(rim, light, 0.12)
        for j in range(12):
            a = tau * j / 12
            key = "Sun" + str(61 + j)

            def sun(r, b):
                return (r * cos(b), 5.14 + r * sin(b), -1.65)

            m.gem(key, sun(4.96, a), sun(7.81 if sin(a) > -0.6 else 5.3, a + 0.18), 0.58, 5)
            add(key, light, j * 0.03)
    elif t == "Astral":
        points = [
            (-6, 1, 1),
            (-7, 6, 0),
            (-3.6, 8.7, -2),
            (-0.8, 7.62, 1),
            (3.1, 10.4, -1),
            (7.13, 7.3, 1.7),
            (5.5, 4.8, 1),
            (3.4, 1.1, 4.4),
        ]
        for j, p in enumerate(points):
            key = "SparkAstral" + str(61 + j)
            for k in range(6):
                a = tau * k / 6
                m.gem(key, p, np.array(p) + [cos(a) * 1.13, sin(a) * 1.13, 0.37], 0.26)
            if j:
                m.tube(key, [points[j - 1], p], 0.116)
            add(key, light, j * 0.076, 0, 0.112)
    elif t == "Ethereal":
        for j in range(9):
            for name, color, w in [("VeilEthereal", hue, 0.92), ("SparkEthereal", light, 0.17)]:
                key = name + str(61 + j)
                for s in (-1, 1):
                    m.tube(
                        key,
                        [
                            (s * 0.86, 3.4, -1.83),
                            (s * 3.13, 4.16 - 0.22 * j, -1.4),
                            (s * (6.61 - 0.36 * j), 6.2 - j * 0.45, -1.92),
                            (s * (10.5 - j * 0.62), 10.7 - j * 1.03, -0.39),
                        ],
                        [0.16, w * 0.49, w, 0.094],
                        6,
                    )
                add(key, color, 0.045 * j, 0, 0.28)
    else:

        def path(a):
            return (8.4 * sin(a), 5.18 + 3.99 * sin(2 * a), 2.52 * cos(a))

        for j in range(26):
            key = f"SparkInfinite{j + 61:02}"
            p = [path(tau * (j + k / 4) / 26) for k in range(5)]
            m.tube(key, p, 0.31, 8)
            add(key, [45 + int(205 * j / 25), 157 + int(95 * j / 25), 255], j * 0.023, 0, 0.082)
            parts[-1]["scale"] = [[0, 1], [1, 1]]
        # Crystalline standing supports join the loop to the platform.
        for s in (-1, 1):
            m.gem("VeilInfinite61", (s * 5.31, 0.1, 1.62), (s * 5.97, 1.3, 1.82), 0.43)
        add("VeilInfinite61", hue, 0)
    name = "Cinematic" + t
    make(name, 3, parts)
    m.export(DEST / name)


if __name__ == "__main__":
    save(VFX / "enemyBlast.json", enemy_sockets())
    sockets = {t: hardware(t) for t in TIERS}
    save(VFX / "muzzles.json", sockets)
    combat()
    stations()
    reveal()
    for t in list(TIERS)[5:]:
        cinematic(t)
    save(VFX / "effects3d.json", SCENES)
