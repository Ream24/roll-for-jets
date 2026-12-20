"""Blender 5.3 asset build and reference scene. Only the extension goes into the FBX."""

import sys
from math import pi, radians
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT.parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT.parent / "worlds/src")]
sys.dont_write_bytecode = True
from arrange import route
from build import make, rgb
from routes import THEMES
from sky import install
from solids import Kit


def coll(label):
    c = bpy.data.collections.new(label)
    sc.collection.children.link(c)
    return c


def put(mesh, c, x=0, y=0, z=0, s=1, yaw=0):
    o = bpy.data.objects.new(mesh.name, mesh)
    c.objects.link(o)
    o.location = (-x, z, y)
    o.rotation_euler.z = yaw
    o.scale = (s, s, s)
    return o


def runway():
    m = Kit()

    def box(x, z, height, w, d, h, c, a=0):
        m.box(x, -z, height - h, w, d, h, c, a)

    box(0, 230, 0.32, 980, 236, 1, "34363a")
    box(0, 172, 0.44, 920, 1.5, 0.12, "fac81e")
    for j in range(6):
        x = -375 + j * 150
        box(x, 192, 0.44, 1.5, 40, 0.12, "fac81e")
    for z, col, k in [(175.25, "46e1fa", 1), (168.75, "ffaa28", -1)]:
        box(0, z, 0.37, 920, 5, 0.3, "424856")
        for s in [-1, 1]:
            box(0, z + s * 2.35, 0.43, 920, 0.25, 0.06, col)
            for x in range(-440, 441, 20):
                box(x, z + 0.7 * s, 0.43, 0.3, 2, 0.06, col, -k * s * radians(40))
    box(0, 21.625, 0.38, 50, 283.25, 1, "2c2e32")
    for x in [-23, 23]:
        box(x, 21.625, 0.46, 1, 283.25, 0.12, "ebebeb")
    for j in range(11):
        box(0, 151.25 - 24 * j, 0.46, 2, 12, 0.12, "ebebeb")
    box(40, 52, 16, 0.8, 0.8, 16, "c7cbd4")
    for k in range(5):
        box(
            41.4 + 2 * k,
            52,
            16.3 - 0.25 * k,
            2,
            2.4 - k * 0.35,
            2.4 - k * 0.35,
            "ff6822" if k % 2 == 0 else "ffffff",
        )
    return m


def add_text(c, x, z, h, content, size):
    data = bpy.data.curves.new(content, "FONT")
    data.body = content
    data.size = size
    data.align_x = "CENTER"
    data.align_y = "CENTER"
    data.extrude = 0.023
    data.materials.append(bpy.data.materials["Light"])
    o = bpy.data.objects.new(content, data)
    c.objects.link(o)
    o.location = (-x, z, h)
    o.rotation_euler.x = pi / 2


def reference():
    c = coll("Reference • runway and speed rails")
    put(make("Airfield pavement", runway()), c)
    d = coll("Reference • six hangars")
    canonical = {}

    def kit(n, positions):
        path = ASSETS / "hangar/atelier/Building" / (n + ".blend")
        with bpy.data.libraries.load(str(path)) as (data, result):
            result.objects = list(data.objects)
        for obj in result.objects:
            if obj.type != "MESH":
                continue
            for j, m in enumerate(obj.data.materials):
                label = m.name.split(".")[0]
                canonical.setdefault(label, m)
                obj.data.materials[j] = canonical[label]
            for x, z, h, s in positions:
                for k in range(6):
                    base = -375 + k * 150
                    copy = obj.copy()
                    d.objects.link(copy)
                    copy.location += Vector((-base - x, z + 270, h))
                    copy.scale *= s
                    if k == 2 and obj.name.startswith("Door_Panel"):
                        copy.scale.z = 1.6 / 31
            bpy.data.objects.remove(obj, do_unlink=True)

    kit("Shell", [(0, 0, 0, 1)])
    kit("Frame", [(0, -58, 0, 1)])
    kit("Door", [(0, -60.4, 0, 1)])
    kit("Office", [(51, -40, 0, 1)])
    kit("Windsock", [(50, -45, 11.76, 1)])
    kit("Floodlight", [(-49, -61, 0, 1), (49, -61, 0, 1)])
    kit("Barrel", [(-50, -48 + i * 2.8, 0, 1) for i in range(3)])
    kit("Crate", [(-51, -37, 0, 1), (-51, -37, 4, 0.75)])
    for k in range(6):
        add_text(d, -375 + k * 150, 209.76, 39.5, "HANGAR   0" + str(k + 1), 5.28)
    c = coll("Reference • Windmill Vale")
    path = ROOT.parent / "worlds/Meadow/Meadow.blend"
    with bpy.data.libraries.load(str(path)) as (data, result):
        result.objects = [n for n in data.objects if n.startswith("Meadow_")]
    for o in result.objects:
        c.objects.link(o)


def setup():
    sc.world = bpy.data.worlds.new("Valley daylight")
    sc.world.use_nodes = True
    lamp = bpy.data.lights.new("Sun", "SUN")
    lamp.angle = 0.09
    obj = bpy.data.objects.new("Sun", lamp)
    sc.collection.objects.link(obj)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 6
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 960
    sc.render.fps = 30
    # Meadow materials already have the distance pass. Temporarily exclude them here.
    mc = bpy.data.collections["Reference • Windmill Vale"]
    sc.collection.children.unlink(mc)
    install(sc, 0, THEMES[0], rgb)
    sc.collection.children.link(mc)
    obj.rotation_euler = Vector((0.44, 0.32, -1.03)).to_track_quat("-Z", "Y").to_euler()
    sc.view_settings.exposure = -0.21
    for m in {mat for o in sc.objects if o.type == "MESH" for mat in o.data.materials}:
        for node in m.node_tree.nodes:
            if node.type == "MAP_RANGE":
                node.inputs[2].default_value = 3560
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.overlay.show_overlays = False
                space.shading.color_type = "MATERIAL"
                space.shading.show_shadows = True
                space.clip_end = 7600
                space.clip_start = 0.35
                space.region_3d.view_perspective = "CAMERA"


def airfield():
    from layout import stage

    global sc
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    kits, layout = route()
    groups = {}
    meshes = {}
    for key, zone, *transform in layout:
        if zone not in groups:
            groups[zone] = coll(zone)
        if key not in meshes:
            meshes[key] = make(key, kits[key])
        put(meshes[key], groups[zone], *transform)
    reference()
    stage(sc)
    setup()
    bpy.data.collections["Reference • Windmill Vale"].name = "Windmill Vale"
    return sc
