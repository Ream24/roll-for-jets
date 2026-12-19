"""Run blender -b --factory-startup --python-exit-code 1 -P assets/models/src/build.py
Optional arguments after -- are model names. Run from a fresh background session only.
"""

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "src"))
from players import MOUNTS, build
from rarity import SUPER, TIERS, build_slot, limits
from shapes import AURA_GLASS, COLORS, METAL, NEON, material

ENEMIES = ["Scout", "Gunship", "Interceptor", "Bomber"]
FLEET = ["Plane_" + tier for tier in TIERS]
NAMES = ["WoodenPlane", "JetPlane", *("Jet" + s for s in MOUNTS), *ENEMIES, *FLEET]


def assemble(name):
    if name in ENEMIES:
        from enemies import enemy

        return [enemy(name)]
    parts = list(MOUNTS) if name.endswith("Plane") or name in FLEET else [name[3:]]
    if name in FLEET:
        objects = [build_slot(slot, name.removeprefix("Plane_")) for slot in parts]
    else:
        objects = [build(slot, name != "WoodenPlane") for slot in parts]
    if "Hull" in parts:
        for slot, pos in MOUNTS.items():
            obj = bpy.data.objects.new("Attach_" + slot, None)
            bpy.context.collection.objects.link(obj)
            obj.parent = objects[0]
            obj.location = pos
            obj.empty_display_size = 0.25
    return objects


def light(pos, energy, size, tint, center, span):
    bpy.ops.object.light_add(type="AREA", location=center + Vector(pos) * span)
    obj = bpy.context.object
    obj.rotation_euler = (center - obj.location).to_track_quat("-Z", "Y").to_euler()
    obj.data.energy = energy * span**2
    obj.data.color = tint
    obj.data.shape = "DISK"
    obj.data.size = size * span


def preview(objects, name, below=False):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 10
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.cycles.seed = 15
    scene.render.resolution_x = 1120
    scene.render.resolution_y = 840
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.38
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.53, 0.68, 0.94, 1)
    vertices = [v.co for obj in objects for v in obj.data.vertices]
    if below:
        for obj in objects:
            obj.rotation_euler.y = math.pi
        vertices = [Vector((-v.x, v.y, -v.z)) for v in vertices]
    direction = Vector((0.68, -1, 0.71))
    if name in ("JetHull", "JetFuelTank", "JetWeapon", "JetEngine"):
        direction = Vector((1, -0.82, 0.52))
    rotation = direction.to_track_quat("Z", "Y")
    view = [rotation.inverted() @ v for v in vertices]
    bounds = [(min(p[i] for p in view), max(p[i] for p in view)) for i in range(3)]
    center = rotation @ Vector([(lo + hi) / 2 for lo, hi in bounds])
    span = max(bounds[0][1] - bounds[0][0], (bounds[1][1] - bounds[1][0]) * 4 / 3) * 1.17
    bpy.ops.object.camera_add(location=center + direction.normalized() * span * 2)
    cam = bpy.context.object
    cam.rotation_euler = rotation.to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = span
    scene.camera = cam
    bpy.ops.mesh.primitive_plane_add(
        size=span * 10, location=(0, 0, min(v.z for v in vertices) - span * 0.039)
    )
    night = name.removeprefix("Plane_") in SUPER or name.startswith("Cross")
    bpy.context.object.data.materials.append(material("Intake" if night else "Pearl"))
    light((-0.4, -0.54, 0.87), 10, 0.62, (1, 0.86, 0.72), center, span)
    light((0.63, -0.25, 0.54), 4, 0.72, (0.71, 0.86, 1), center, span)
    light((0.12, 0.64, 0.65), 7, 0.43, (0.85, 0.94, 1), center, span)
    scene.render.filepath = str(ROOT / "previews" / (name + ".png"))
    bpy.ops.render.render(write_still=True)


def write_palette():
    looks = {}
    for name, hex_color in COLORS.items():
        kind = "SmoothPlastic"
        if name in AURA_GLASS:
            kind = "Glass"
        elif name in {"Cedar", "Honey", "Oak", "Ash", "Walnut"}:
            kind = "Wood"
        elif name in METAL:
            kind = "Metal"
        elif name in NEON:
            kind = "Neon"
        elif name in {"Glass", "Sky", "Crystal"} or name.startswith(("Spire", "Veil")):
            kind = "Glass"
        look = {"color": list(bytes.fromhex(hex_color)), "material": kind}
        if kind == "Glass":
            look["transparency"] = AURA_GLASS.get(
                name, 0.52 if name == "Crystal" or name.startswith("Spire") else 0.3
            )
            if name.startswith("Veil"):
                look["transparency"] = 0.62
        looks[name] = look
    (ROOT / "materials.json").write_text(json.dumps(looks, indent=2) + "\n", encoding="utf-8")


def split_materials(obj):
    """Keep local coordinates and winding. Only duplicate vertices along material seams."""
    assert obj.matrix_world.is_identity
    mesh = obj.data
    for index, mat in enumerate(mesh.materials):
        faces = [p.vertices[:] for p in mesh.polygons if p.material_index == index]
        if not faces:
            continue
        ids = sorted({i for face in faces for i in face})
        remap = {old: new for new, old in enumerate(ids)}
        name = f"{obj.name}_{mat.name}"
        part = bpy.data.meshes.new(name)
        part.from_pydata([mesh.vertices[i].co for i in ids], [], [[remap[i] for i in f] for f in faces])
        part.materials.append(mat)
        part.update()
        bpy.context.collection.objects.link(bpy.data.objects.new(name, part))
    # Keep the existing attachment hierarchy without exporting a second copy of the hull.
    if obj.children:
        anchor = bpy.data.objects.new(obj.name + "Anchor", None)
        bpy.context.collection.objects.link(anchor)
        for child in list(obj.children):
            child.parent = anchor
        obj.name = "Source"
        anchor.name = mesh.name
    bpy.data.objects.remove(obj, do_unlink=True)


def generate(name, fbx_only=False):
    assert name in NAMES
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if not bpy.context.scene.world:
        bpy.context.scene.world = bpy.data.worlds.new("World")
    objects = assemble(name)
    sizes = {o.name: sum(len(f.vertices) - 2 for f in o.data.polygons) for o in objects}
    count = sum(sizes.values())
    print("MODEL", name, count, sizes, flush=True)
    if name in FLEET:
        part_cap, plane_cap, _ = limits(name)
        assert count <= plane_cap and max(sizes.values()) <= part_cap, sizes
    else:
        assert count < 5000
    for o in objects:
        assert o.matrix_world.is_identity
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.context.preferences.filepaths.save_version = 0
    moving = name.removeprefix("Plane_") in SUPER
    if moving:
        for obj in objects:
            split_materials(obj)
        print("CHECK", name, "meshes", sum(o.type == "MESH" for o in bpy.context.scene.objects), flush=True)
    if not fbx_only:
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / (name + ".blend")), compress=True)
    if not moving:
        for obj in objects:
            split_materials(obj)
    bpy.ops.export_scene.fbx(
        filepath=str(ROOT / (name + ".fbx")),
        object_types={"EMPTY", "MESH"},
        axis_forward="-Y",
        axis_up="Z",
        use_triangles=True,
        bake_anim=False,
        add_leaf_bones=False,
        mesh_smooth_type="FACE",
    )
    if fbx_only:
        return
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / (name + ".blend")))
    preview([obj for obj in bpy.context.scene.objects if obj.type == "MESH"], name)
    if name == "Bomber":
        bpy.ops.wm.open_mainfile(filepath=str(ROOT / "Bomber.blend"))
        preview([bpy.data.objects["Bomber"]], "BomberBay", below=True)


if __name__ == "__main__":
    assert bpy.app.background, "Use a separate background Blender process."
    (ROOT / "previews").mkdir(exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    write_palette()
    selected = [arg for arg in args if arg != "--fbx-only"] or NAMES
    for name in selected:
        generate(name, fbx_only="--fbx-only" in args)
