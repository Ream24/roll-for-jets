"""Blender chase and side camera renders. Set PYTHONPATH to a Pillow installation."""

import sys
import tempfile
from math import ceil, cos, pi, sin, sqrt
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "models" / "src"))
import motion
from build import split_materials
from rig import DATA, SHEETS, bind, evaluate
from sculpt import ROOT, VFX, to_blender
from shapes import AURA_GLASS, base_key
from showcase import studio

OUT = ROOT / "previews"


def simple(tag, color):
    mat = bpy.data.materials.new(tag)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    light = tree.nodes.new("ShaderNodeEmission")
    light.inputs[0].default_value = (*color, 1)
    tree.links.new(light.outputs[0], tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return mat


def backdrop(snow):
    # A faceted valley beneath the route. Keep the middle lane clear.
    colors = (
        [(0.56, 0.74, 0.93), (0.24, 0.47, 0.82), (0.43, 0.65, 0.88), (0.84, 0.92, 0.98), (0.24, 0.51, 0.73)]
        if snow
        else [
            (0.012, 0.026, 0.057),
            (0.022, 0.048, 0.087),
            (0.031, 0.063, 0.118),
            (0.064, 0.12, 0.19),
            (0.17, 0.37, 0.45),
        ]
    )
    mats = [simple("Terrain", c) for c in colors]
    verts = []
    faces = []
    ids = []

    def face(pts, i):
        n = len(verts)
        verts.extend(pts)
        faces.append(list(range(n, n + len(pts))))
        ids.append(i)

    floor = -24
    face([(-250, -260, floor), (250, -260, floor), (250, 260, floor), (-250, 260, floor)], 0)
    for s in (-1, 1):
        for j in range(34):
            x = s * (23 + 11 * sin(j * 41) ** 2)
            y = j * 11 - 184
            z = floor + 5 + 12 * cos(j * 71) ** 2
            top = (x + 7 * s, y + 2, z)
            base = [
                (x - 10 * s, y - 9, floor),
                (x - 11 * s, y + 9, floor),
                (x + 18 * s, y + 13, floor),
                (x + 16 * s, y - 17, floor),
            ]
            for k in range(4):
                face([base[k - 1], base[k], top], 1 + (k + j) % 3)
        for j in range(30):
            y = j * 7 - 168
            face([(s * x, y + v, floor + 0.1) for x, v in [(11, 0), (11.21, 0), (11.21, 3), (11, 3)]], 4)
    mesh = bpy.data.meshes.new("Valley")
    mesh.from_pydata(verts, [], faces)
    for mat in mats:
        mesh.materials.append(mat)
    for poly, idx in zip(mesh.polygons, ids, strict=True):
        poly.material_index = idx
    bpy.context.collection.objects.link(bpy.data.objects.new("Valley", mesh))


def sprites(tier, cam):
    # Camera-facing cards are only used for the emitter pass. Main volumes are FBX geometry.
    parts = []
    for mount in DATA[tier]["emitters"]:
        spec = SHEETS[mount["texture"]]
        image = bpy.data.images.load(str(VFX / spec["file"]), check_existing=True)
        for j in range(ceil(mount["rate"] * mount["lifetime"])):
            bpy.ops.mesh.primitive_plane_add(size=1)
            obj = bpy.context.object
            obj.rotation_euler = cam.rotation_euler
            mat = simple("Flecks", (1, 1, 1))
            obj.data.materials.append(mat)
            nodes = mat.node_tree.nodes
            link = mat.node_tree.links.new
            tex = nodes.new("ShaderNodeTexImage")
            tex.image = image
            uv = nodes.new("ShaderNodeVectorMath")
            uv.operation = "MULTIPLY_ADD"
            uv.inputs[1].default_value = (0.25, 0.25, 1)
            link(nodes.new("ShaderNodeTexCoord").outputs["UV"], uv.inputs[0])
            link(uv.outputs[0], tex.inputs[0])
            light = next(n for n in nodes if n.type == "EMISSION")
            light.inputs[1].default_value = 1.36 if tier != "Common" else 0.85
            link(tex.outputs["Color"], light.inputs[0])
            mix = nodes.new("ShaderNodeMixShader")
            link(tex.outputs["Alpha"], mix.inputs[0])
            link(nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[1])
            link(light.outputs[0], mix.inputs[2])
            link(mix.outputs[0], next(n for n in nodes if n.type == "OUTPUT_MATERIAL").inputs[0])
            parts.append((mount, j, obj, uv.inputs[2]))
    return parts


def fit(cam, actions, objects, aspect):
    # Size the sensor once for the complete clip, without zoom or camera drift.
    view = np.asarray(cam.rotation_euler.to_matrix().transposed())
    action = {o: (fn, e, c) for o, e, fn, c in actions}
    extents = []
    for o in objects:
        pts = np.asarray([tuple(v.co) for v in o.data.vertices])
        moving = o in action
        for i in range(40 if moving else 1):
            if moving:
                fn, e, c = action[o]
                matrix = np.asarray(fn(e, i / 10, c)[0])
                transformed = pts @ matrix[:3, :3].T + matrix[:3, 3]
            else:
                transformed = pts
            q = (transformed - np.asarray(cam.location)) @ view.T
            uv = q[:, :2] / -q[:, 2:]
            extents.extend([uv.min(0), uv.max(0)])
    low = np.min(extents, axis=0)
    high = np.max(extents, axis=0)
    ratio = max(high[0] - low[0], (high[1] - low[1]) * aspect) * 1.13
    cam.data.lens = cam.data.sensor_width / ratio
    cam.data.shift_x, cam.data.shift_y = (high + low) * 0.5 / ratio


def bloom(scene):
    g = bpy.data.node_groups.new("Neon", "CompositorNodeTree")
    scene.compositing_node_group = g
    g.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    image = g.nodes.new("CompositorNodeRLayers")
    glare = g.nodes.new("CompositorNodeGlare")
    glare.inputs["Type"].default_value = "Bloom"
    glare.inputs["Threshold"].default_value = 0.68
    glare.inputs["Size"].default_value = 0.29
    glare.inputs["Strength"].default_value = 0.66
    glare.inputs["Saturation"].default_value = 1.27
    out = g.nodes.new("NodeGroupOutput")
    g.links.new(image.outputs[0], glare.inputs[0])
    g.links.new(glare.outputs[0], out.inputs[0])


def scene_for(tier, view):
    bpy.ops.wm.open_mainfile(filepath=str(VFX.parent / "models" / f"Plane_{tier}.blend"))
    scene = bpy.context.scene
    for o in list(scene.objects):
        if o.type == "MESH" and "_" not in o.name:
            split_materials(o)
    plane = {o.name: o for o in scene.objects if o.type == "MESH"}
    with bpy.data.libraries.load(str(ROOT / f"Aura_{tier}.blend")) as (src, dst):
        dst.objects = [n for n in src.objects if n.startswith("Aura_")]
    aura = {o.name: o for o in dst.objects}
    for obj in aura.values():
        bpy.context.collection.objects.link(obj)
    if not scene.world:
        scene.world = bpy.data.worlds.new("Sky")
    studio(scene, [*plane.values(), *aura.values()])
    # The aircraft and their JSON retain the #57 basis. Only aura parts use the corrected X.
    actions = []
    for mode, group, tracks in [
        (motion.evaluate, plane, motion.bind(tier, plane) if tier in motion.TRACKS else {}),
        (evaluate, aura, bind(tier, aura)),
    ]:
        for label, entries in tracks.items():
            obj = group[label]
            actions.append((obj, entries, mode, motion.center([v.co for v in obj.data.vertices])))
    for label, obj in aura.items():
        key = base_key(label[5:])
        mat = obj.data.materials[0]
        nodes = mat.node_tree.nodes
        link = mat.node_tree.links.new
        if key not in AURA_GLASS and key not in ("NightEdge", "Singularity"):
            emission = next(n for n in nodes if n.type == "EMISSION")
            d = nodes.new("ShaderNodeVectorMath")
            d.operation = "DOT_PRODUCT"
            link(nodes.new("ShaderNodeNewGeometry").outputs["Normal"], d.inputs[0])
            d.inputs[1].default_value = (0.51, 0.49, 0.73)
            scale = nodes.new("ShaderNodeMath")
            scale.operation = "MULTIPLY_ADD"
            link(d.outputs["Value"], scale.inputs[0])
            scale.inputs[1].default_value = 1.04
            scale.inputs[2].default_value = 1.34
            link(scale.outputs[0], emission.inputs[1])
        if key in AURA_GLASS:
            mix = nodes.new("ShaderNodeMixShader")
            mix.inputs[0].default_value = AURA_GLASS[key]
            link(next(n for n in nodes if n.type == "EMISSION").outputs[0], mix.inputs[1])
            link(nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[2])
            link(mix.outputs[0], next(n for n in nodes if n.type == "OUTPUT_MATERIAL").inputs[0])
    snow = view == "Glacier"
    backdrop(snow)
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (
        (0.42, 0.73, 1.1, 1) if snow else (0.023, 0.049, 0.107, 1)
    )
    scene.render.resolution_x = 544
    scene.render.resolution_y = 320
    scene.cycles.samples = 4
    cam = scene.camera
    pos = Vector((41, 0, 2.1)) if view == "Side" else Vector((0, 35, 35 / sqrt(3)))
    cam.location = pos
    cam.rotation_euler = (-pos).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "PERSP"
    cam.data.clip_end = 600
    fit(cam, actions, [*plane.values(), *aura.values()], 544 / 320)
    if tier == "Common":
        cam.data.lens *= 0.75
        cam.data.shift_x = 0
        cam.data.shift_y = 0
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    bloom(scene)
    return scene, actions, sprites(tier, cam)


def render(tier, view, proof=False):
    scene, actions, parts = scene_for(tier, view)
    frames = []
    with tempfile.TemporaryDirectory() as tmp:
        scene.render.filepath = str(Path(tmp) / "view.png")
        for i in [4] if proof else range(40):
            t = i / 10
            for obj, entries, mode, c in actions:
                pose, color = mode(entries, t, c)
                obj.matrix_world = pose
                if color is not None:
                    obj.color = tuple((max(v, 0) / 255) ** 2.2 for v in color) + (1,)
            for mount, j, obj, offset in parts:
                n = ceil(mount["rate"] * mount["lifetime"])
                age = ((t * mount["rate"] + j + 0.21) % n) / mount["rate"]
                f = min(1, age / mount["lifetime"])
                idx = min(15, int(f * 16))
                offset.default_value = (idx % 4 * 0.25, (3 - idx // 4) * 0.25, 0)
                obj.location = Vector(to_blender(mount["at"])) + Vector(
                    (0.29 * sin(1.5 * pi * t + j) * f, 2.3 * f, f * 0.88)
                )
                obj.scale = Vector((1, 1, 1)) * mount["size"] * sin(pi * f) ** 0.5
            bpy.ops.render.render(write_still=True)
            with Image.open(scene.render.filepath) as img:
                frames.append(img.convert("RGB"))
    if proof:
        frames[0].save(Path.cwd().parent / f"{tier}{view}.png")
    else:
        # A shared palette stops luminance flicker. With disposal 1 the
        # encoder can leave the unchanging landscape out of delta frames.
        strip = Image.new("RGB", (136, 80 * len(frames)))
        for i, frame in enumerate(frames):
            strip.paste(frame.resize((136, 80)), (0, 80 * i))
        palette = strip.quantize(255)
        frames = [f.quantize(palette=palette, dither=Image.Dither.NONE) for f in frames]
        frames[0].save(
            OUT / f"{tier}{view}.gif",
            save_all=True,
            append_images=frames[1:],
            duration=100,
            loop=0,
            disposal=1,
            optimize=True,
        )
    print("CHECK", tier, view, len(frames), flush=True)


if __name__ == "__main__":
    assert bpy.app.background
    OUT.mkdir(exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    tiers = [x for x in args if x in DATA] or list(DATA)
    for tier in tiers:
        for view in ["Chase", "Side", "Glacier"] if tier == "Infinite" else ["Chase", "Side"]:
            if "--chase" in args and view == "Side":
                continue
            render(tier, view, "--proof" in args)
