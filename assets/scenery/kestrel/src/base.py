import sys, math, random, json, re
from pathlib import Path
import bpy, bmesh
import numpy as np
from math import sin, cos, pi, tau, radians, sqrt, atan2
from mathutils import Vector, Matrix

ROOT = Path(__file__).parent.resolve()
ASSETS = ROOT.parents[2]
sys.path[:0] = [str(ROOT), str(ASSETS / "scenery/worlds/src")]
sys.dont_write_bytecode = True
from build import material, rgb
from solids import Kit
from sky import install

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.context.preferences.filepaths.save_version = 0
from references import reference

reference()
R = random.Random(920)
U = R.uniform
choice = R.choice
olive = "65734c"
sage = "8f9b68"
forest = "344e3d"
khaki = "b1af87"
ivory = "f6f1dc"
snow = "f1f8fb"
orange = "f17427"
vermilion = "d54928"
gold = "f9bd38"
coal = "1b2935"
slate = "374955"
metal = "72878d"
silver = "a9b8b8"
dark = "142533"
glass = "1c576f"
aqua = "3da1b3"
ice = "!acfbfc"
lamp = "!ffcf67"
red = "!ff4921"


def group(name):
    global C
    C = bpy.data.collections.new(name)
    sc.collection.children.link(C)


def obj(name, data, p=(0, 0, 0), yaw=0, s=1, parent=None):
    o = bpy.data.objects.new(name, data)
    C.objects.link(o)
    o.location = p
    o.rotation_euler.z = yaw
    o.scale = (s, s, s)
    if parent:
        o.parent = parent
    return o


def mesh(name, g):
    me = bpy.data.meshes.new(name)
    me.from_pydata(g.v, [], g.f)
    colors = list(dict.fromkeys(g.m))
    for c in colors:
        me.materials.append(material(c))
    ids = {c: i for i, c in enumerate(colors)}
    me.polygons.foreach_set("material_index", [ids[c] for c in g.m])
    me.update()
    if any(
        w in name
        for w in [
            "Control",
            "Tanker",
            "Rotor",
            "Air rescue",
            "Wind mast",
            "Fuel",
            "Ridge line",
            "Windsock",
            "Radar",
        ]
    ):
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        me.set_sharp_from_angle(angle=radians(37))
    return me


def put(name, g, *args, **kw):
    return obj(name, mesh(name, g), *args, **kw)


def post(g, x, y, h, r, c, z=0, n=12):
    g.tower(x, y, z, n, [(0, r), (h, r)], c)


def ring(g, x, y, z, r, w, h, c, n=48):
    for i in range(n):
        a = tau * i / n
        b = tau * (i + 1) / n
        g.beam(
            (x + r * cos(a), y + r * sin(a), z),
            (x + r * cos(b), y + r * sin(b), z),
            w,
            h,
            c,
        )


def line(g, xy, w, c, z=0.39, h=0.09):
    for a, b in zip(xy, xy[1:]):
        g.beam((*a, z), (*b, z), w, h, c)


def spin(o, rate, axis=2):
    a = o.rotation_euler[axis]
    rate = round(rate * 20) / 20
    for f in (1, 601):
        o.rotation_euler[axis] = a + rate * tau * (f - 1) / 30
        o.keyframe_insert("rotation_euler", index=axis, frame=f)
    return o


def path(o, keys):
    for f, pos in keys:
        o.location = pos
        o.keyframe_insert("location", frame=f)
    return o


def label(txt, p, size, col=ivory, yaw=0, ground=False, parent=None):
    d = bpy.data.curves.new(txt, "FONT")
    d.body = txt
    d.size = size
    d.align_x = "CENTER"
    d.align_y = "CENTER"
    d.extrude = 0.036
    d.materials.append(material(col))
    o = obj(txt, d, p, yaw, 1, parent)
    if not ground:
        o.rotation_euler.x = pi / 2
    return o


def rail(g, x, y, z, r, n=12, h=2.5):
    for i in range(n):
        a = tau * i / n + pi / n
        b = a + tau / n
        post(g, x + r * cos(a), y + r * sin(a), h, 0.16, silver, z, 6)
        for t in (h, 0.36 * h):
            g.beam(
                (x + r * cos(a), y + r * sin(a), z + t),
                (x + r * cos(b), y + r * sin(b), z + t),
                0.28,
                0.25,
                ivory,
            )


def rect(g, x, y, z, w, d, h, c, b=1.5):
    a = w / 2
    l = d / 2
    pts = [
        (-a + b, -l),
        (a - b, -l),
        (a, -l + b),
        (a, l - b),
        (a - b, l),
        (-a + b, l),
        (-a, l - b),
        (-a, -l + b),
    ]
    g.shell([[(x + i, y + j, z + k) for i, j in pts] for k in [0, h]], c)


def windsock(x, y, z):
    g = Kit()
    post(g, 0, 0, 18, 0.28, ivory)
    for j in (0, 6, 12):
        post(g, 0, 0, 3, 0.31, orange, j)
    post(g, 0, 0, 1.3, 0.5, red, 18)
    put("Wind mast", g, (x, y, z))
    g = Kit()
    for i in range(7):
        g.beam(
            (i * 1.9, 0, -0.12 * i - 0.026 * i * i),
            ((i + 1) * 1.9, 0, -0.12 * (i + 1) - 0.026 * (i + 1) ** 2),
            3.7 - i * 0.38,
            3.7 - i * 0.38,
            orange if i % 2 == 0 else ivory,
            10,
        )
    o = put("Windsock", g, (x, y, z + 17), 0.47)
    for f in range(1, 602, 2):
        o.rotation_euler.z = 0.4 + 0.2 * sin((f - 1) * tau * 7 / 600)
        o.rotation_euler.y = 0.05 + 0.13 * sin((f - 1) * tau * 12 / 600)
        o.keyframe_insert("rotation_euler", frame=f)


def antenna(g, x, y, z, h):
    for i in range(6):
        w = h * (0.042 - 0.004 * i)
        g.tower(
            x,
            y,
            z + i * h / 6,
            6,
            [(0, w), (h / 6, w * 0.86)],
            ivory if i % 2 else vermilion,
        )
    post(g, x, y, 1.3, 0.61, red, z + h, 8)
    for s in (-1, 1):
        g.beam((x, y, z + h * 0.32), (x + s * 3, y, z + h * 0.38), 0.32, 0.42, metal)
        g.box(x + s * 3, y, z + h * 0.29, 0.8, 0.65, h * 0.31, ivory)


def tower():
    g = Kit()
    n = 12
    rings = [
        (0, 19),
        (4, 19),
        (6, 16),
        (12, 16),
        (14, 13),
        (48, 11),
        (50, 11),
        (54, 14),
        (56, 14),
        (58, 17),
        (60, 19),
        (62, 19),
        (63, 18),
        (65, 16),
        (74, 20),
        (75, 21),
        (76.5, 21),
        (77.5, 17),
        (79, 17),
        (80, 14),
    ]
    g.tower(
        0,
        0,
        0,
        n,
        rings,
        [
            slate,
            metal,
            "a4ab97",
            slate,
            "b0b9ad",
            olive,
            forest,
            sage,
            coal,
            orange,
            slate,
            ice,
            coal,
            glass,
            coal,
            ivory,
            orange,
            slate,
            metal,
        ],
        pi / n,
    )
    for i in range(n):
        a = tau * i / n + pi / n
        cx, sy = cos(a), sin(a)
        g.beam((cx * 16, sy * 16, 64), (cx * 20.25, sy * 20.25, 74.9), 0.77, 0.75, coal)
        g.beam(
            (cx * 16.88, sy * 16.88, 67),
            (cx * 16.88, sy * 16.88, 67.1),
            0.2,
            0.2,
            slate,
        )
        g.beam((cx * 13, sy * 13, 13), (cx * 11, sy * 11, 48), 1.6, 1.2, slate)
        g.beam((cx * 15.3, sy * 15.3, 8), (cx * 13, sy * 13, 20), 2.6, 2.4, forest)
        if i % 3 == 0:
            post(g, cx * 19, sy * 19, 1, 0.59, red, 76.4)
        b = tau * (i + 1) / n + pi / n
        for z, r, c, w in [
            (72.8, 19.65, aqua, 0.72),
            (65.5, 16.47, "358790", 0.55),
            (69, 17.92, "246580", 0.44),
            (57.1, 15.72, ivory, 0.34),
        ]:
            g.beam((r * cx, r * sy, z), (r * cos(b), r * sin(b), z), 0.16, w, c)
    for i in range(0, n, 2):
        a = tau * i / n
        g.box(12.5 * cos(a), 12.5 * sin(a), 18, 2, 4.7, 30, forest, a)
        for z in range(20, 46, 5):
            g.box(13.55 * cos(a), 13.55 * sin(a), z, 0.24, 2.45, 2, glass, a)
            g.box(
                13.69 * cos(a), 13.69 * sin(a), z + 0.21, 0.16, 2.1, 0.42, "!75e1e4", a
            )
    rail(g, 0, 0, 62, 18.8)
    rail(g, 0, 0, 80, 13, 12, 2)
    post(g, 0, 0, 3, 6, slate, 80)
    post(g, 0, 0, 2.6, 2.7, silver, 83)
    antenna(g, -10, 3, 80, 23)
    antenna(g, 9, 6, 80, 14)
    for a in [-pi / 2, pi / 2, 0, pi]:
        g.box(13.55 * cos(a), 13.55 * sin(a), 25, 2, 12, 18, forest, a)
        g.box(14.62 * cos(a), 14.62 * sin(a), 41, 0.34, 12, 2, orange, a)
    put("Control • glazed lantern and galleries", g, (-108, 45, 0.29))
    for a in [-pi / 2, pi / 2, 0, pi]:
        label(
            "07",
            (-108 + 14.68 * cos(a), 45 + 14.68 * sin(a), 34.2),
            10.8,
            ivory,
            a + pi / 2,
        )
    g = Kit()
    g.box(0, 0, -1.4, 4, 4, 6, metal)
    for i in range(-4, 5):
        a = i * 0.105
        y = 18 * (1 - cos(a))
        g.box(i * 2.35, y, 1, 2.36, 1.2, 5.1, orange if abs(i) > 2 else sage, a)
        g.box(i * 2.35, y - 0.63, 1.72, 2.02, 0.16, 2.9, ivory, a)
        g.box(i * 2.35, y + 0.65, 3, 2.36, 0.16, 0.66, coal, a)
        if i % 2 == 0:
            g.beam((0, 0, 0), (i * 2.35, y, 2), 0.42, 0.43, metal)
    spin(put("Turning approach radar", g, (-108, 45, 86)), 0.17)


group("02 • Control and signals")
tower()
for file in ["works", "pavement", "vehicles", "rail", "landscape", "flying", "cameras"]:
    p = ROOT / (file + ".py")
    exec(compile(p.read_text(encoding="utf8"), str(p), "exec"))
for action in bpy.data.actions:
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    for k in fc.keyframe_points:
                        k.interpolation = "LINEAR"
sc.render.engine = "CYCLES"
sc.render.resolution_x = 1728
sc.render.resolution_y = 972
sc.render.resolution_percentage = 100
sc.cycles.samples = 6
sc.cycles.use_denoising = True
sc.cycles.max_bounces = 2
sc.render.fps = 30
sc.frame_start = 1
sc.frame_end = 600
sc.world = bpy.data.worlds.new("Clear highland afternoon")
sc.world.use_nodes = True
group("10 • Light")
sun = obj("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.angle = 0.058
install(sc, 0, [""] * 6 + ["348cdb", "d1edf9", "ffefd0"], rgb)
sun.data.energy = 4.4
sun.data.color = (1, 0.915, 0.79)
sun.rotation_euler = Vector((0.46, 0.51, -1.13)).to_track_quat("-Z", "Y").to_euler()
sc.view_settings.exposure = -0.14
sc.view_settings.view_transform = "Khronos PBR Neutral"
sc.view_settings.look = "None"
for o in sc.objects:
    if o.name.startswith("Cloudbank"):
        o.visible_shadow = False
for node in sc.world.node_tree.nodes:
    if node.type == "MIX_RGB" and node.location[0] > -90:
        node.inputs[1].default_value = (0.51, 0.64, 0.84, 1)
for m in bpy.data.materials:
    if m.node_tree:
        for a in m.node_tree.nodes:
            if a.type == "MAP_RANGE":
                a.inputs[2].default_value = 4870
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            v = area.spaces.active
            v.clip_end = 9800
            v.clip_start = 0.12
            v.overlay.show_overlays = False
            v.shading.color_type = "MATERIAL"
            v.region_3d.view_perspective = "CAMERA"
            v.region_3d.view_camera_zoom = 8
sc.frame_set(1)
bpy.context.view_layer.update()
print(
    len(sc.objects),
    "objects",
    sum(len(o.data.polygons) for o in sc.objects if o.type == "MESH"),
    "faces",
    flush=True,
)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT.parent / "Kestrel.blend"), compress=True)
