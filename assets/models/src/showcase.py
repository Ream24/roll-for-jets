"""Blender background animation showcase. Requires Pillow on PYTHONPATH."""

import sys
import tempfile
from pathlib import Path

import bpy
from mathutils import Vector
from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import ROOT
from motion import TRACKS, bind, center, evaluate
from shapes import NEON, base_key


def studio(scene, objects):
    # A two-light faceted shader keeps the loop noise-free at preview resolution.
    for obj in objects:
        mat = obj.data.materials[0]
        obj.color = mat.diffuse_color
        glow = base_key(obj.name.split("_")[1]) in NEON
        tree = mat.node_tree
        tree.nodes.clear()
        node = tree.nodes.new
        link = tree.links.new
        surface = node("ShaderNodeEmission")
        link(node("ShaderNodeObjectInfo").outputs["Color"], surface.inputs["Color"])
        if glow:
            surface.inputs["Strength"].default_value = 3.4
        else:
            d = node("ShaderNodeVectorMath")
            d.operation = "DOT_PRODUCT"
            link(node("ShaderNodeNewGeometry").outputs["Normal"], d.inputs[0])
            d.inputs[1].default_value = (-0.56, -0.44, 0.76)
            ramp = node("ShaderNodeValToRGB")
            ramp.color_ramp.elements[0].color = (0.19, 0.23, 0.33, 1)
            ramp.color_ramp.elements[1].color = (1.61, 1.58, 1.58, 1)
            link(d.outputs["Value"], ramp.inputs[0])
            link(ramp.outputs["Color"], surface.inputs["Strength"])
        output = node("ShaderNodeOutputMaterial")
        if mat.name.startswith(("Spire", "Crystal")):
            mix = node("ShaderNodeMixShader")
            mix.inputs[0].default_value = 0.55
            link(node("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[2])
            link(surface.outputs[0], mix.inputs[1])
            link(mix.outputs[0], output.inputs[0])
        else:
            link(surface.outputs[0], output.inputs[0])
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.cycles.transparent_max_bounces = 6
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.use_persistent_data = True
    scene.render.resolution_x = 576
    scene.render.resolution_y = 384
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.01, 0.019, 0.045, 1)
    direction = Vector((0.37, -0.75, 1.12)).normalized()
    rotation = direction.to_track_quat("Z", "Y")
    pts = [rotation.inverted() @ v.co for o in objects for v in o.data.vertices]
    target = center(pts)
    target.z = 0
    span = max(max(abs(p.x - target.x), abs(p.y - target.y) * 1.5) for p in pts) * 2.22
    bpy.ops.object.camera_add(location=rotation @ target + direction * 55)
    camera = bpy.context.object
    camera.rotation_euler = rotation.to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = span
    scene.camera = camera


MIXES = {
    "MixFlight": ["Ethereal", "DarkMatter", "Infinite", "Exotic", "Astral"],
    "MixFrost": ["Chromatic", "Infinite", "Ethereal", "Godly", "DarkMatter"],
}


def render(tier):
    tracks = {}
    if tier in MIXES:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.world = bpy.data.worlds.new("World")
        for slot, donor in zip(("Hull", "Engine", "Wings", "FuelTank", "Weapon"), MIXES[tier], strict=True):
            with bpy.data.libraries.load(str(ROOT / f"Plane_{donor}.blend")) as (src, dst):
                part = bind(donor, src.objects)
                dst.objects = [n for n in src.objects if n.startswith(slot + "_")]
            for obj in dst.objects:
                bpy.context.collection.objects.link(obj)
                if obj.name in part:
                    tracks[obj.name] = part[obj.name]
    else:
        bpy.ops.wm.open_mainfile(filepath=str(ROOT / f"Plane_{tier}.blend"))
        tracks = bind(tier, [o.name for o in bpy.context.scene.objects])
    scene = bpy.context.scene
    objs = {o.name: o for o in scene.objects if o.type == "MESH"}
    origins = {n: center([v.co for v in o.data.vertices]) for n, o in objs.items()}
    studio(scene, list(objs.values()))
    frames = []
    with tempfile.TemporaryDirectory() as tmp:
        scene.render.filepath = str(Path(tmp) / "frame.png")
        for frame in range(50):
            for name, entries in tracks.items():
                obj = objs[name]
                pose, color = evaluate(entries, frame * 0.08, origins[name])
                obj.matrix_world = pose
                if color is not None:
                    obj.color = tuple((max(c, 0) / 255) ** 2.2 for c in color) + (1,)
            bpy.ops.render.render(write_still=True)
            with Image.open(scene.render.filepath) as img:
                frames.append(img.convert("RGB").quantize(256, dither=Image.Dither.NONE))
    frames[0].save(
        ROOT / "previews" / f"{tier}.gif",
        save_all=True,
        append_images=frames[1:],
        duration=80,
        loop=0,
        disposal=2,
    )
    print("CHECK", tier, "50 frames", flush=True)


if __name__ == "__main__":
    assert bpy.app.background
    for name in sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [*(t for t in TRACKS if t != "Mythic"), *MIXES]:
        render(name)
