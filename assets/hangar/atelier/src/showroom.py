"""Set-dressed art review scene. Exported prop files stay free of cameras, labels and stand-ins."""

import sys
from math import pi, radians
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from build import ROOT, Mesh, models, start
from geometry import SIDES

opts = sys.argv[sys.argv.index("--") + 1 :]
jet = Path(opts[0]).resolve()
mats = start()
for n in ["PaintDark", "Black", "Paint"]:
    mat = mats[n].node_tree.nodes.get("Principled BSDF")
    mat.inputs["Metallic"].default_value = 0.21
    mat.inputs["Roughness"].default_value = 0.57
    mat.inputs["Specular IOR Level"].default_value = 0.21
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 6
sc.cycles.max_bounces = 4
sc.cycles.use_denoising = True
sc.render.resolution_x = 1344
sc.render.resolution_y = 840
sc.render.fps = 30
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"
sc.view_settings.exposure = -0.25
sc.world = bpy.data.worlds.new("Apron daylight")
sc.world.use_nodes = True
sc.world.node_tree.nodes.get("Background").inputs[0].default_value = (
    0.42,
    0.69,
    1.0,
    1,
)
for name in ["Light", "Glow", "Ring", "ConsoleScreen"]:
    mats[name].node_tree.nodes.get("Principled BSDF").inputs[
        "Emission Strength"
    ].default_value = 3.1 if name != "ConsoleScreen" else 1.07


def folder(n):
    c = bpy.data.collections.new(n)
    sc.collection.children.link(c)
    return c


sets = [
    folder(n)
    for n in [
        "01  Architecture",
        "02  Build bay",
        "03  Throttle and pad",
        "04  Workshop and stores",
        "05  Apron",
        "06  Lighting and cameras",
        "07  Preview lettering and ground",
        "08  Reference jet",
    ]
]


def move(o, k):
    for c in list(o.users_collection):
        c.objects.unlink(o)
    sets[k].objects.link(o)


def place(n, k, x, y, z=0, a=0, s=1):
    m = Mesh()
    models[n](m)
    before = set(sc.objects)
    m.finish(n, mats)
    bpy.context.view_layer.update()
    root = bpy.data.objects.new(n, None)
    root.empty_display_size = 0.54
    root.location = x, y, z
    root.rotation_euler.z = a
    root.scale = (s, s, s)
    sets[k].objects.link(root)
    for o in set(sc.objects) - before - {root}:
        move(o, k)
        o.parent = root
        if o.name == "Door_Panel":
            for frame, h in [(1, 31), (28, 31), (76, 1.6), (320, 1.6)]:
                o.scale.z = h / 31
                o.keyframe_insert(data_path="scale", frame=frame)
        if o.name.startswith(("Arm_", "Knob_")):
            for frame, angle in [(1, 0), (134, 0), (147, 100), (154, 100), (167, 0)]:
                o.rotation_euler.x = radians(angle)
                o.keyframe_insert(data_path="rotation_euler", frame=frame)


def text(value, x, y, z, size, c="Light", a=0, tilt=0):
    data = bpy.data.curves.new(value, "FONT")
    data.body = value
    data.align_x = "CENTER"
    data.align_y = "CENTER"
    data.size = size
    data.space_character = 1.09
    data.extrude = 0.016
    data.bevel_depth = 0.008
    data.materials.append(mats[c])
    ob = bpy.data.objects.new(value, data)
    sets[6].objects.link(ob)
    ob.location = x, y, z
    ob.rotation_euler = (pi / 2 + tilt, 0, a)


def light(loc, aim, power, w, col=(0.7, 0.87, 1.0), kind="AREA"):
    light = bpy.data.lights.new("Softbox", kind)
    light.energy = power
    light.color = col
    o = bpy.data.objects.new("Light", light)
    sets[5].objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(aim) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    if kind == "AREA":
        light.shape = "DISK"
        light.size = w
    if kind == "POINT":
        light.shadow_soft_size = w
    if kind == "SUN":
        light.angle = 0.16


place("Shell", 0, 0, 0)
place("Door", 0, 0, -60.4)
place("Frame", 0, 0, -58)
place("Office", 4, 51, -40)
place("Windsock", 4, 50, -45, 11.76)
for s in SIDES:
    place("Floodlight", 4, 49 * s, -61)
    for y in [-34, -10, 14, 38]:
        place("HangingLamp", 0, 16 * s, y, 38.13)
        light((16 * s, y, 37.9), (s * 18, y, 0), 5900, 7, (1, 0.86, 0.69))
    for y in [-26, 16]:
        light((s * 34, y, 21), (0, y, 8), 2700, 12, (0.33, 0.75, 1.0))
place("Crate", 4, -51, -37)
place("Crate", 4, -51, -37, 4, 0, 0.75)
for j in range(3):
    place("Barrel", 4, -50, -48 + 2.8 * j)
for y in [52, 49.2]:
    place("Barrel", 3, -36, y, 0.45)
place("ToolCart", 3, 20, 50, 0.45)
place("ToolWall", 3, 22, 57.1, 2.5)
place("CableReel", 3, 36, 38, 0.45)
place("BuildStand", 1, 0, 14)
place("Gantry", 1, 0, 14, 0.45)
place("BuildConsole", 1, 0, -2, 0.45)
place("RollLever", 2, -37, -35, 0.45, pi / 2)
place("RollPad", 2, -25, -26)
place("ShopCounter", 3, 31, -32, 0.45, -pi / 2)
place("UpgradeBench", 3, 33, -10, 0.45, -pi / 2)
place("LeaderboardFrame", 3, 36, 34, 0.45, -pi / 2)


def decor(m):
    before = set(sc.objects)
    m.finish("Preview", mats)
    for o in set(sc.objects) - before:
        move(o, 6)


m = Mesh()
m.box("Slate", (0, 0, -0.565), (1800, 1800, 1.1))
for x in [-20.66, 20.66]:
    m.box("Edge", (x, -130, -0.002), (0.46, 144, 0.018))
    m.box("Trim", (x * 0.86, -130, -0.002), (0.22, 144, 0.018))
for j in range(13):
    m.box("Edge", (0, -68 - j * 11, -0.002), (1, 5.91, 0.02))
    for s in SIDES:
        m.box("Light", (s * 21.59, -68 - j * 11, 0.011), (0.5, 2, 0.084))
decor(m)
text("HANGAR   01", 0, -60.23, 39.51, 5.76)
text("ROLL   FOR   JETS", 0, 56.89, 33, 3.8, "Light")
text("BUILD", -6.68, -2.16, 4.52, 0.62, "Black", 0, radians(-25))
text("FLIGHT  RECORDS", 34.83, 34, 13.85, 1.22, "Glow", -pi / 2)
for j, value in enumerate(
    [
        "01     12 640 M",
        "02     10 900 M",
        "03       9 250 M",
        "04       8 400 M",
        "05       7 125 M",
    ]
):
    text(
        value,
        34.83,
        34,
        11.65 - j * 1.95,
        1.15,
        "PaleGold" if j == 0 else "Edge",
        -pi / 2,
    )
for title, c, x, y, z, w, a in [
    ("SHOP", "Light", 34.5, -32, 11, 7, -pi / 2),
    ("UPGRADES", "Glow", 35.5, -10, 11, 9, -pi / 2),
    ("ROLL", "Light", -38.4, -35, 14.5, 6, pi / 2),
    ("BUILD BAY", "Light", 0, -6.6, 1.6, 12, 0),
]:
    m = Mesh()
    m.box("Black", (x, y, z), (w, 0.18, 2.27), rot=(0, 0, a))
    m.box("Trim", (x, y, z - 1.11), (w, 0.27, 0.12), rot=(0, 0, a))
    decor(m)
    text(
        title,
        x + (0.15 if a > 0 else -0.15 if a < 0 else 0),
        y if a else y - 0.15,
        z,
        1.47,
        c,
        a,
    )
before = set(sc.objects)
bpy.ops.wm.fbx_import(filepath=str(jet))
bpy.context.view_layer.update()
for ob in set(sc.objects) - before:
    move(ob, 7)
    if not ob.parent:
        ob.matrix_world = (
            Matrix.Translation((0, 14, 6.5)) @ Matrix.Scale(1.6, 4) @ ob.matrix_world
        )
light((-43, -90, 81), (0, 12, 12), 2.52, 10, (1, 0.87, 0.7), "SUN")
light((0, -57, 19), (0, 15, 4), 10580, 34)
light((-7, -3, 24), (0, 15, 5), 8200, 12, (1, 0.89, 0.73))
light((0, 35, 18), (0, 0, 6), 4300, 9, (0.46, 0.75, 1.0))
for x, y in [(22, -28), (26, -8), (-25, -26), (-30, -36), (23, 39)]:
    light((x, y, 12), (x * 1.31, y, 3.36), 910, 7, (0.78, 0.9, 1))
light((22, 44, 10), (22, 56, 4.44), 850, 6, (1, 0.81, 0.65))
light((0, 17, 14), (0, 20, 4), 1700, 10, (0.63, 0.8, 1), "POINT")
light((0, -22, 13), (0, -31, 2), 1880, 10, (0.62, 0.76, 1), "POINT")
shots = [
    ("Apron", 1, (65, -180, 36), (2, -34, 19), 38),
    ("Arrival", 48, (-39, -149, 11.5), (1, -45, 17.6), 35),
    ("Workshop", 81, (-3, -55, 7), (0, 10, 12.9), 20.5),
    ("BuildBay", 106, (-18.5, -26, 11.5), (0, 13, 12.77), 21.25),
    ("Throttle", 128, (-22.8, -42.7, 6.6), (-36.9, -34.9, 5.08), 32),
    ("Pulled", 149, (-23, -46, 7.3), (-35, -35, 5), 35),
    ("Parts", 168, (-5, -19, 8.7), (-28, -28, 3.42), 28),
    ("Shop", 191, (13.45, -39, 6.83), (31, -32.12, 6.23), 28.3),
    ("Service", 216, (20.2, -4.4, 6.45), (33.5, -10, 5.42), 28),
    ("Hangar", 232, (0, -43, 18.1), (0, 7, 10.79), 17.84),
    ("Tools", 254, (9.32, 34.97, 6.37), (22.33, 55, 5.77), 36),
    ("Records", 278, (12.4, 25.22, 8.13), (36, 34, 8.64), 30),
    ("Deck", 300, (18, -11, 11), (0, 11, 5.12), 31),
]
sc.frame_start = 1
sc.frame_end = 320
for name, frame, eye, aim, zoom in shots:
    d = bpy.data.cameras.new(name)
    d.lens = zoom
    d.clip_end = 1600
    o = bpy.data.objects.new(name, d)
    sets[5].objects.link(o)
    o.location = eye
    o.rotation_euler = (Vector(aim) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    marker = sc.timeline_markers.new(name, frame=frame)
    marker.camera = o
    if name == "Workshop":
        sc.camera = o
sc.frame_set(81)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.overlay.show_overlays = False
            space.shading.color_type = "MATERIAL"
            space.shading.show_cavity = True
            space.shading.show_shadows = True
            space.region_3d.view_perspective = "CAMERA"
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "Hangar.blend"), compress=True)
for name, frame, *_ in shots:
    if "all" not in opts and name not in opts:
        continue
    sc.frame_set(frame)
    if "test" in opts:
        sc.render.resolution_percentage = 60
        sc.cycles.samples = 4
    sc.render.filepath = str(ROOT / "previews" / (name + ".png"))
    print("SHOT", name, sc.camera.name, flush=True)
    bpy.ops.render.render(write_still=True)
