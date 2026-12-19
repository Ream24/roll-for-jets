"""Create Blender playback scenes and tintable 4x4 sheets for the flight pack."""

import re
import sys
from pathlib import Path
from typing import NamedTuple

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "src"))
import flight
import flipbooks
import meshes
import preview


class Effect(NamedTuple):
    name: str
    color: str
    edge: int
    fps: float
    loop: bool
    sample: int
    mask: object


def effects():
    config = (ROOT.parents[1] / "src/shared/Config/Rarities.luau").read_text(encoding="utf-8")
    tiers = re.findall(r'Id\s*=\s*"(\w+)".*?Color3\.fromHex\("#(\w+)"\)', config, re.DOTALL)
    assert len(tiers) == 6, "Review the aura designs for the current tier list"
    auras = [
        Effect(
            "Aura" + name,
            color,
            1024 if level >= 5 else 512,
            (8, 10, 12, 14, 16, 16)[level - 1],
            True,
            3,
            level,
        )
        for level, (name, color) in enumerate(tiers, 1)
    ]
    return [
        *auras,
        Effect("EngineTrail", "68e6ff", 1024, 24, True, 4, 7),
        Effect("HitSpark", "ffce80", 512, 80, False, 3, flight.hit),
        Effect("MuzzleFlash", "ffad50", 512, 40, True, 0, flight.muzzle),
        Effect("Explosion", "ff7138", 1024, 16, False, 3, flight.explosion),
        Effect("CrashSmoke", "a6b8cf", 1024, 16 / 1.5, False, 10, flight.smoke),
        Effect("CoinBurst", "ffc53b", 512, 20, False, 5, flight.coins),
        Effect("DoorSteam", "cdf6ff", 512, 20, False, 8, flight.steam),
        Effect("SpeedLines", "87d3ff", 1024, 24, True, 7, flight.speed),
    ]


def atlas(spec):
    n = spec.edge // 4
    sheet = np.ones((spec.edge, spec.edge, 4), dtype=np.float32)
    tiles = sheet[:, :, 3].reshape(4, n, 4, n).transpose(0, 2, 1, 3)
    for i in range(16):
        tiles[divmod(i, 4)] = flipbooks.frame(spec.mask, i, n, spec.loop)
    path = ROOT / "flipbooks" / (spec.name + ".png")
    flipbooks.save(path, sheet)
    return path, tiles[divmod(spec.sample, 4)].copy()


def playback(spec, path):
    """Use a packed texture and keyed UV offsets. No drivers or external files."""
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = 16
    scene.render.fps = round(spec.fps)
    scene.render.fps_base = scene.render.fps / spec.fps
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 2
    scene.render.resolution_x = scene.render.resolution_y = spec.edge // 4
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene["Playback"] = "Loop" if spec.loop else "OneShot"
    scene["Sheet"] = path.name
    bpy.ops.mesh.primitive_plane_add(size=2)
    card = bpy.context.object
    card.name = spec.name + " Sprite"
    mat = bpy.data.materials.new(spec.name + " tint")
    mat.use_nodes = True
    card.data.materials.append(mat)
    nodes = mat.node_tree.nodes
    nodes.clear()
    link = mat.node_tree.links.new

    def node(kind, title, x, y):
        item = nodes.new("ShaderNode" + kind)
        item.location = (x, y)
        item.name = item.label = title
        return item

    uv = node("TexCoord", "Sprite UV", -940, 200)
    transform = node("VectorMath", "4 x 4 frame", -720, 200)
    transform.operation = "MULTIPLY_ADD"
    transform.inputs[1].default_value = (0.25, 0.25, 1)
    link(uv.outputs["UV"], transform.inputs[0])
    offset = transform.inputs[2]
    for i in range(16):
        row, col = divmod(i, 4)
        offset.default_value = (col * 0.25, (3 - row) * 0.25, 0)
        offset.keyframe_insert(data_path="default_value", frame=i + 1)
    tex = node("TexImage", "White flipbook", -490, 200)
    tex.image = bpy.data.images.load(str(path))
    tex.image.alpha_mode = "STRAIGHT"
    tex.image.pack()
    tex.image.filepath = "//../flipbooks/" + path.name
    tex.extension = "CLIP"
    link(transform.outputs[0], tex.inputs["Vector"])
    clear = node("BsdfTransparent", "Clear", -170, -20)
    color = node("Emission", "Preview tint", -170, -190)
    color.inputs[0].default_value = (*(pow(c / 255, 2.2) for c in bytes.fromhex(spec.color)), 1)
    mix = node("MixShader", "Sprite alpha", 75, 145)
    link(tex.outputs["Alpha"], mix.inputs[0])
    link(clear.outputs[0], mix.inputs[1])
    link(color.outputs[0], mix.inputs[2])
    output = node("OutputMaterial", "Output", 307, 145)
    link(mix.outputs[0], output.inputs[0])
    bpy.ops.object.camera_add(location=(0, 0, 4))
    scene.camera = bpy.context.object
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = 2
    scene.frame_set(spec.sample + 1)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.overlay.show_overlays = False
            area.spaces.active.shading.type = "MATERIAL"


def build():
    assert bpy.app.background
    for folder in ("source", "meshes", "flipbooks"):
        (ROOT / folder).mkdir(exist_ok=True)
    specs = effects()
    samples = []
    for spec in specs:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        path, mask = atlas(spec)
        samples.append(mask)
        if isinstance(spec.mask, int):
            # Keep the existing low-cost Neon substitutes for disabled flipbooks.
            shape = meshes.Shape()
            if spec.name == "EngineTrail":
                meshes.trail(shape)
            else:
                meshes.aura(shape, spec.mask)
            obj = shape.mesh(spec.name)
            if "--meshes" in sys.argv or not (ROOT / "meshes" / (spec.name + ".fbx")).exists():
                bpy.ops.export_scene.fbx(
                    filepath=str(ROOT / "meshes" / (spec.name + ".fbx")),
                    object_types={"MESH"},
                    axis_forward="-Y",
                    axis_up="Z",
                    use_triangles=True,
                    bake_anim=False,
                    add_leaf_bones=False,
                    mesh_smooth_type="FACE",
                )
            obj.hide_render = True
            obj.hide_set(True)
        playback(spec, path)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source" / (spec.name + ".blend")), compress=True)
        print("BUILT", spec.name, spec.edge, flush=True)
    preview.gallery(ROOT / "preview.png", specs, samples)


if __name__ == "__main__":
    build()
