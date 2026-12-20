"""Build the material-split FBX files, editable sources and Cycles previews."""

import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.dont_write_bytecode = True
from building import BUILDING
from geometry import Mesh
from stations import STATIONS

palette = json.loads((ROOT / "materials.json").read_text())
models = BUILDING | STATIONS


def target(name):
    return ROOT / ("Building" if name in BUILDING else "Stations") / name


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    materials = {}
    for name, spec in palette.items():
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = (*(pow(x / 255, 2.2) for x in spec["color"]), 1)
        mat.roughness = 0.38 if name in ("Steel", "Glass") else 0.73
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = mat.roughness
        if spec["material"] == "Metal":
            shader.inputs["Metallic"].default_value = 0.32
        if spec.get("transparency"):
            shader.inputs["Alpha"].default_value = 1 - spec["transparency"]
        if spec["material"] == "Neon":
            shader.inputs["Emission Color"].default_value = mat.diffuse_color
            shader.inputs["Emission Strength"].default_value = 1.5
        materials[name] = mat
    return materials


def generate(name):
    mats = start()
    mesh = Mesh()
    models[name](mesh)
    mesh.finish(name, mats)
    bpy.context.view_layer.update()


def export(name):
    base = target(name)
    base.parent.mkdir(exist_ok=True)
    objects = bpy.context.scene.objects
    n = sum(len(o.data.polygons) for o in objects)
    print(
        "KIT",
        name,
        len(objects),
        n,
        max((len(o.data.polygons), o.name) for o in objects),
        flush=True,
    )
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


def render(name):
    (ROOT / "previews").mkdir(exist_ok=True)
    bpy.context.view_layer.update()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = 1024
    scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.12
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (
        0.28,
        0.46,
        0.72,
        1,
    )
    direction = Vector(
        {
            "Shell": (0.56, -1, 0.49),
            "Frame": (0.26, -1, 0.31),
            "Door": (0.39, -1, 0.34),
            "CableReel": (1, -0.38, 0.54),
            "ToolWall": (0.21, -1, 0.25),
            "Banner": (0.3, -1, 0.19),
            "RollPad": (0.5, -1, 1.15),
            "BuildStand": (0.44, -1, 1),
            "Gantry": (0.42, -1, 0.31),
            "LeaderboardFrame": (0.25, -1, 0.25),
            "Office": (1, -0.87, 0.53),
            "BuildConsole": (0.45, -1, 0.61),
            "Windsock": (-0.6, -1, 0.36),
        }.get(name, (0.54, -1, 0.41))
    )
    rotation = direction.to_track_quat("Z", "Y")
    coords = [
        rotation.inverted() @ (o.matrix_world @ v.co)
        for o in scene.objects
        if o.type == "MESH"
        for v in o.data.vertices
    ]
    bounds = [(min(p[i] for p in coords), max(p[i] for p in coords)) for i in range(3)]
    center = rotation @ Vector([(a + b) / 2 for a, b in bounds])
    span = max(bounds[0][1] - bounds[0][0], (bounds[1][1] - bounds[1][0])) * 1.12
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, -0.51))
    bpy.context.object.scale = (span * 160, span * 160, 1)
    floor = bpy.data.materials.new("Ground")
    floor.diffuse_color = (0.068, 0.106, 0.168, 1)
    floor.use_nodes = True
    floor.node_tree.nodes.get("Principled BSDF").inputs[
        "Base Color"
    ].default_value = floor.diffuse_color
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
        light.rotation_euler = (
            (center - light.location).to_track_quat("-Z", "Y").to_euler()
        )
        light.data.energy = power * span**2
        light.data.shape = "DISK"
        light.data.size = width * span
        light.data.color = tint
    scene.render.filepath = str(ROOT / "previews" / (name + ".png"))
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    assert bpy.app.background
    opts = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    names = [k for k in opts if k in models] or list(models)
    for name in names:
        generate(name)
        if "preview" not in opts:
            export(name)
        if "export" not in opts:
            render(name)
