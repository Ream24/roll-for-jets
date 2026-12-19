"""Generate the flight, combat and world textures, manifest and packed Blender playback files."""

import json
import sys
from pathlib import Path

import bpy
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "src"))
import meshes
from flight import nozzle, ribbon, world
from flipbooks import TIERS, aura

FAMILIES = {
    0: ["Wooden", "Common"],
    2: ["Uncommon", "Rare"],
    3: ["Epic", "Legendary", "Mythic"],
    **{k: [TIERS[k]] for k in range(6, 13)},
}
WORLD = {
    "HitSpark": (80, 3, 14, 24, 80, 0.23, "Bullet impact"),
    "MuzzleFlash": (160, 2.5, 0, 0, 0, 0.26, "Attached muzzle glint"),
    "Explosion": (16, 14, 4, 50, 26, 0.17, "Destroyed aircraft and debris"),
    "CrashSmoke": (10.667, 11, 7, 18, 14, 0.01, "Rising crash plume"),
    "CoinBurst": (20, 8, 2, 27, 0, 0.12, "Flight reward coins"),
    "DoorSteam": (20, 9, 5, 21, 8, 0.04, "Door launch vents"),
    "SpeedLines": (24, 1, 0, 0, 0, 0.08, "Screen-space speed overlay"),
}


def effects():
    specs = {}

    def emit(
        name,
        kind,
        tiers,
        fps,
        size,
        *,
        loop=True,
        rotation=0,
        speed=0,
        spread=0,
        light=0.12,
        description="",
        **options,
    ):
        trail = kind.endswith("Ribbon")
        specs[name] = {
            "file": ("trails/" if trail else "flipbooks/") + name + ".png",
            "kind": kind,
            "purpose": description,
            "tiers": tiers,
            "grid": [1, 1] if trail else [4, 4],
            "fps": fps,
            "loop": loop,
            "color": "baked",
            "size": size,
            "sizeOverLife": [[0, 1], [1, 0]]
            if trail
            else ([[0, 1], [1, 1]] if loop else [[0, 0.78], [0.22, 1], [1, 1.22]]),
            "speed": speed,
            "spread": [spread, spread],
            "rotation": rotation,
            "LightEmission": light,
            **options,
        }

    for k, tier in enumerate(TIERS):
        emit(
            "Aura" + tier,
            "aura",
            [tier],
            (8, 10, 14, 18, 18, 20, 16, 20, 20, 16, 16, 18, 20)[k],
            [20, 21, 23, 24, 26, 29, 32, 33, 35, 37, 39, 41, 43][k],
            rotation=[0, 0, 0, 16, 22, -30, 10, 25, -20, 9, 17, 12, 0][k],
            light=0.03 if k in (0, 8, 12) else 0.13,
            description=tier + " flight aura",
            emitters=1,
            maxLive=2,
            lockedToPart=True,
        )
    for k, tiers in FAMILIES.items():
        name = tiers[0] if k >= 6 else {0: "Prop", 2: "Jet", 3: "Burner"}[k]
        emit(
            "EngineTrail" if k == 0 else "Nozzle" + name,
            "nozzle",
            tiers,
            32,
            3 if k == 0 else 5 if k == 2 else 8,
            description="Engine-locked nozzle flame, root at left",
            lockedToPart=True,
            maxLive=1,
        )
        emit(
            "Stream" + name,
            "engineRibbon",
            tiers,
            0,
            1.38 if k < 3 else 2.2,
            description="Continuous exhaust behind nozzle",
            length=52,
            textureLength=14,
            scrollSpeed=28,
            transparency=[[0, 0.03], [0.55, 0.18], [1, 1]],
            light=0.08,
        )
    for tier in TIERS[2:]:
        emit(
            "Tip" + tier,
            "wingRibbon",
            [tier],
            0,
            0.39,
            description=tier + " wingtip pair",
            length=32,
            textureLength=10,
            scrollSpeed=20,
            transparency=[[0, 0.09], [0.6, 0.38], [1, 1]],
            light=0.08,
        )
    for n, (fps, size, speed, spread, rot, light, desc) in WORLD.items():
        emit(
            n,
            "world",
            [],
            fps,
            size,
            speed=speed,
            spread=spread,
            rotation=rot,
            light=light,
            loop=n == "SpeedLines",
            description=desc,
        )
    return specs


def sprite(name, spec, i):
    u = i / (16 if spec["loop"] else 15)
    if spec["kind"] == "world":
        return world(name, u)
    if spec["kind"] == "aura":
        return aura(TIERS.index(spec["tiers"][0]), u)
    return nozzle(next(k for k, v in FAMILIES.items() if v == spec["tiers"]), u)


def atlas(name, spec):
    if spec["grid"] == [1, 1]:
        k = (
            TIERS.index(spec["tiers"][-1])
            if spec["kind"] == "wingRibbon"
            else next(k for k, v in FAMILIES.items() if v == spec["tiers"])
        )
        return ribbon(k, spec["kind"] == "wingRibbon")
    sheet = Image.new("RGBA", (1024, 1024))
    for i in range(16):
        sheet.paste(sprite(name, spec, i), ((i % 4) * 256, (i // 4) * 256))
    return sheet


def playback(name, spec, path):
    strip = spec["grid"] == [1, 1]
    fps = spec["fps"] or 16
    """Use a packed texture and keyed UV offsets. No drivers or external files."""
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = 16
    scene.render.fps = round(fps)
    scene.render.fps_base = scene.render.fps / fps
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 2
    scene.render.resolution_x = scene.render.resolution_y = 256
    if strip:
        scene.render.resolution_x = 512
        scene.render.resolution_y = 128
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene["Playback"] = "Loop" if spec["loop"] else "OneShot"
    scene["Sheet"] = path.name
    bpy.ops.mesh.primitive_plane_add(size=2)
    if strip:
        bpy.context.object.scale.y = 0.25
    card = bpy.context.object
    card.name = name + " Sprite"
    mat = bpy.data.materials.new(name + " color")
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
    transform = node("VectorMath", "Scroll" if strip else "4 x 4 frame", -720, 200)
    transform.operation = "MULTIPLY_ADD"
    transform.inputs[1].default_value = (1 if strip else 0.25, 1 if strip else 0.25, 1)
    link(uv.outputs["UV"], transform.inputs[0])
    offset = transform.inputs[2]
    for i in range(16):
        row, col = divmod(i, 4)
        offset.default_value = (-i / 16, 0, 0) if strip else (col * 0.25, (3 - row) * 0.25, 0)
        offset.keyframe_insert(data_path="default_value", frame=i + 1)
    tex = node("TexImage", "Baked color", -490, 200)
    tex.image = bpy.data.images.load(str(path))
    tex.image.alpha_mode = "STRAIGHT"
    tex.image.pack()
    tex.image.filepath = "//../" + spec["file"]
    tex.extension = "REPEAT" if strip else "CLIP"
    link(transform.outputs[0], tex.inputs["Vector"])
    clear = node("BsdfTransparent", "Clear", -170, -20)
    color = node("Emission", "Emission", -170, -190)
    link(tex.outputs["Color"], color.inputs[0])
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
    scene.frame_set((3 if not strip else 0) + 1)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.overlay.show_overlays = False
            area.spaces.active.shading.type = "MATERIAL"


def build():
    assert bpy.app.background
    for folder in ("source", "flipbooks", "trails", "previews"):
        (ROOT / folder).mkdir(exist_ok=True)
    specs = effects()
    (ROOT / "vfx.json").write_text(json.dumps(specs, indent=2) + "\n", encoding="utf-8")
    selected = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else specs
    for name in selected:
        spec = specs[name]
        path = ROOT / spec["file"]
        atlas(name, spec).save(path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        if (ROOT / "meshes" / (name + ".fbx")).exists():
            shape = meshes.Shape()
            if name == "EngineTrail":
                meshes.trail(shape)
            else:
                meshes.aura(shape, TIERS.index(name[4:]) + 1)
            obj = shape.mesh(name)
            obj.hide_render = True
            obj.hide_set(True)
        playback(name, spec, path)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source" / (name + ".blend")), compress=True)
        print("BUILT", name, flush=True)
    print("CHECK", len(selected), "assets generated", flush=True)


if __name__ == "__main__":
    build()
