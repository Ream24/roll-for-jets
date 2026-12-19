"""Run in Blender background mode. Sources, FBXs and previews use Config/Scenery."""

import re
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.dont_write_bytecode = True
import canyon
import meadow
from geometry import Mesh

config = (ROOT.parents[1] / "src/shared/Config/Scenery.luau").read_text(encoding="utf-8")
sizes = {
    n: (float(w), float(d), float(h))
    for n, w, h, d in re.findall(
        r"(\w+) = v\(([\d.]+), ([\d.]+), ([\d.]+)\)", config.split("local Colors")[0]
    )
}
colors = dict(re.findall(r'(\w+) = Color3.fromHex\("#(\w+)"\)', config))
pines = ["Pine", "SnowPine", "Snag"]
cliffs = ["Cliff", "Mesa", "Butte"]
town = ["Adobe", "Market", "Hotel", "Brick"]
city = ["GlassTower", "Spire", "Highrise", "Beacon"]


def generate(name):
    m = Mesh()
    if name in pines:
        meadow.pine(m, pines.index(name))
    elif name in ["Oak", "Bush", "BushBloom", "Boulder", "Granite", "Shale"]:
        meadow.foliage(m, name)
    elif name in ["Bridge", "Skybridge"]:
        meadow.bridge(m, name == "Skybridge")
    elif name in cliffs:
        canyon.mesa(m, cliffs.index(name))
    elif name in town:
        canyon.building(m, town.index(name), False)
    elif name in city:
        canyon.building(m, city.index(name), True)
    else:
        {
            "Barn": meadow.barn,
            "Fence": meadow.fence,
            "Windmill": meadow.windmill,
            "Arch": canyon.arch,
            "WaterTower": canyon.water,
            "GasStation": canyon.gas,
            "Car": canyon.car,
            "Palm": canyon.palm,
            "Billboard": canyon.billboard,
        }[name](m)
    return m


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    materials = {}
    for name, color in colors.items():
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*(pow(x / 255, 2.2) for x in bytes.fromhex(color)), 1)
        mat.roughness = 0.38 if name in ("Steel", "Glass") else 0.73
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = mat.roughness
        if name == "Light":
            shader.inputs["Emission Color"].default_value = mat.diffuse_color
            shader.inputs["Emission Strength"].default_value = 1.5
        materials[name] = mat
    return materials


def export():
    assert len(sizes) == 31
    for name, dims in sizes.items():
        materials = start()
        generate(name).finish(name, dims, materials)
        group = "Meadow" if list(sizes).index(name) < 13 else "Canyon"
        base = ROOT / group / name
        base.parent.mkdir(exist_ok=True)
        objects = bpy.context.scene.objects
        count = sum(len(o.data.polygons) for o in objects)
        print("KIT", name, len(objects), count, flush=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(base.with_suffix(".blend")), compress=True)
        bpy.ops.export_scene.fbx(
            filepath=str(base.with_suffix(".fbx")),
            object_types={"MESH"},
            axis_forward="-Y",
            axis_up="Z",
            use_triangles=True,
            bake_anim=False,
            add_leaf_bones=False,
            mesh_smooth_type="FACE",
        )


def preview(name, layout):
    mats = start()
    for i, (label, x, y, scale) in enumerate(layout):
        m = generate(label)
        before = set(bpy.context.scene.objects)
        m.finish(label, sizes[label], mats)
        for obj in set(bpy.context.scene.objects) - before:
            obj.location = obj.location * scale + Vector((x, y, 83 if label == "Skybridge" else 0))
            obj.scale = (scale,) * 3
    bpy.context.view_layer.update()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = 1440
    scene.render.resolution_y = 810
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.3
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.51, 0.7, 1, 1)
    direction = Vector((0.44, -1, 0.52))
    rotation = direction.to_track_quat("Z", "Y")
    coords = [rotation.inverted() @ (o.matrix_world @ v.co) for o in scene.objects for v in o.data.vertices]
    bounds = [(min(p[i] for p in coords), max(p[i] for p in coords)) for i in range(3)]
    center = rotation @ Vector([(a + b) / 2 for a, b in bounds])
    span = max(bounds[0][1] - bounds[0][0], (bounds[1][1] - bounds[1][0]) * 16 / 9) * 1.12
    bpy.ops.mesh.primitive_plane_add(size=span * 10, location=(0, 0, -0.01))
    floor = bpy.data.materials.new("Ground")
    floor.diffuse_color = (0.31, 0.53, 0.145, 1) if name == "Meadow" else (0.65, 0.396, 0.205, 1)
    floor.use_nodes = True
    floor.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = floor.diffuse_color
    bpy.context.object.data.materials.append(floor)
    bpy.ops.object.camera_add(location=center + direction.normalized() * span * 1.6)
    cam = bpy.context.object
    cam.rotation_euler = rotation.to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = span
    cam.data.clip_end = span * 8
    scene.camera = cam
    for vec, power, width, tint in [
        ((-0.48, -0.62, 0.92), 14, 0.44, (1, 0.84, 0.64)),
        ((0.63, -0.25, 0.54), 3, 0.6, (0.71, 0.86, 1)),
        ((0.12, 0.64, 0.65), 7, 0.43, (0.85, 0.94, 1)),
    ]:
        bpy.ops.object.light_add(type="AREA", location=center + Vector(vec) * span)
        light = bpy.context.object
        light.rotation_euler = (center - light.location).to_track_quat("-Z", "Y").to_euler()
        light.data.energy = power * span**2
        light.data.shape = "DISK"
        light.data.size = width * span
        light.data.color = tint
    scene.render.filepath = str(ROOT / "previews" / (name + ".png"))
    bpy.ops.render.render(write_still=True)


layouts = {
    "Meadow": [
        ("Barn", -32, 0, 1),
        ("Windmill", 43, 16, 1.2),
        ("Bridge", 48, -74, 0.36),
        ("Oak", -84, -26, 1.2),
        ("Snag", -103, 0, 1.4),
        ("SnowPine", -85, 19, 1.43),
        ("Pine", -65, 36, 1.84),
        ("SnowPine", 88, 22, 1.22),
        ("Pine", 110, 21, 1.45),
        ("Boulder", 91, -42, 1.35),
        ("Granite", -86, -58, 1.5),
        ("Shale", -58, -76, 1.18),
        ("BushBloom", 8, -27, 1.4),
        ("Bush", -77, -74, 1),
        ("BushBloom", 101, -55, 1.28),
    ]
    + [("Fence", -69 + i * 18, -52, 1) for i in range(5)],
    "RedPass": [
        ("Arch", 0, -60, 1),
        ("Cliff", -392, 56, 1.32),
        ("Butte", 228, 164, 1.12),
        ("Mesa", 401, 23, 1.06),
    ],
    "MesaTown": [
        ("Adobe", -106, 6, 1),
        ("Market", -37, 5, 1),
        ("Hotel", 37, 12, 1),
        ("Brick", 110, 12, 1),
        ("WaterTower", -86, 63, 1.33),
        ("GasStation", -76, -73, 1),
        ("Billboard", 57, -58, 0.86),
        ("Palm", 6, -37, 1),
        ("Palm", 107, -41, 1.22),
        ("Palm", -8, -87, 0.84),
        ("Car", 13, -91, 1.33),
        ("Car", -35, -110, 1.2),
        ("Car", 84, -84, 1.35),
    ],
    "CanyonCity": [
        ("GlassTower", -72, 84, 1),
        ("Highrise", -160, 0, 1),
        ("Skybridge", 0, 0, 1),
        ("Beacon", 71, 88, 1),
        ("Spire", 160, 0, 1),
    ],
}

if __name__ == "__main__":
    assert bpy.app.background
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if not args or "export" in args:
        export()
    for name, layout in layouts.items():
        if not args or name in args:
            preview(name, layout)
