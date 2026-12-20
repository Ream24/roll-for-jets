"""Blender 5.3 background build, one editable route and one FBX kit library per world."""

import json
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.dont_write_bytecode = True
from routes import KM, NAMES, THEMES, TITLES, Route


def rgb(c):
    return tuple((v / 255.0) ** 2.2 for v in bytes.fromhex(c.lstrip("!"))) + (1.0,)


def material(c):
    key = ("Glow_" if c.startswith("!") else "Paint_") + c[-6:]
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    mat = bpy.data.materials.new(key)
    mat.diffuse_color = rgb(c)
    mat.use_nodes = True
    p = mat.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = rgb(c)
    if c.startswith("!"):
        p.inputs["Emission Color"].default_value = rgb(c)
        p.inputs["Emission Strength"].default_value = 1.5
    return mat


def make(label, m):
    geo = bpy.data.meshes.new(label)
    geo.from_pydata([(-x, -y, z) for x, y, z in m.v], [], m.f)
    assert not geo.validate(verbose=False), label
    colors = list(dict.fromkeys(m.m))
    for c in colors:
        geo.materials.append(material(c))
    geo.polygons.foreach_set("material_index", [colors.index(c) for c in m.m])
    bm = bmesh.new()
    bm.from_mesh(geo)
    assert all(e.is_manifold for e in bm.edges), label
    assert min(f.calc_area() for f in bm.faces) > 1e-6, label
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(e.is_contiguous for e in bm.edges), label
    bm.to_mesh(geo)
    bm.free()
    geo.update()
    assert len(geo.polygons) < 10000, (label, len(geo.polygons))
    return geo


def save(i):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    route = Route(i)
    title = NAMES[i]
    out = ROOT / title
    out.mkdir(exist_ok=True, parents=True)
    scene = bpy.context.scene
    mats = {n: make(title + "_" + n, m) for n, m in route.kits.items()}
    library = []
    for me in mats.values():
        ob = bpy.data.objects.new(me.name, me)
        scene.collection.objects.link(ob)
        library.append(ob)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(
        filepath=str(out / (title + "_Kits.fbx")),
        object_types={"MESH"},
        axis_forward="-Y",
        axis_up="Z",
        use_triangles=True,
        bake_anim=False,
        add_leaf_bones=False,
        mesh_smooth_type="FACE",
    )
    for o in library:
        bpy.data.objects.remove(o, do_unlink=True)
    groups = {}
    placements = []
    tris = 0
    slots = 0
    safe = 9999
    for name, g, x, d, h, s, a in route.places:
        if g not in groups:
            groups[g] = bpy.data.collections.new(g)
            scene.collection.children.link(groups[g])
        me = mats[name]
        o = bpy.data.objects.new(me.name, me)
        groups[g].objects.link(o)
        o.location = (-x, -d, h)
        o.rotation_euler.z = a
        o.scale = (s, s, s)
        placements.append([me.name, g, x, h, -d, s, a])
        tris += len(me.polygons)
        slots += len(me.materials)
    bpy.context.view_layer.update()
    for o in scene.objects:
        if any(term in o.name for term in ("Shore", "Watercourse", "Floes", "Curtain")):
            continue
        side = -1 if o.location.x < 0 else 1
        safe = min(safe, min(side * (o.matrix_world @ v.co).x for v in o.data.vertices))
    assert safe >= 120
    data = {
        "id": title,
        "name": TITLES[i],
        "startMeters": KM[i],
        "endMeters": KM[i + 1],
        "studsPerMeter": 3.5,
        "kitCount": len(mats),
        "objectCount": len(placements),
        "materialSections": slots,
        "triangles": tris,
        "nearestTallGeometryStuds": round(safe, 2),
        "sky": THEMES[i][6:],
        "kits": {
            m.name: {
                "triangles": len(m.polygons),
                "palette": [c.name for c in m.materials],
            }
            for m in mats.values()
        },
        "fields": ["kit", "group", "X", "Y", "Z", "uniformScale", "yawRadians"],
        "instances": placements,
    }
    (out / "layout.json").write_text(
        json.dumps(data, indent=None, separators=(",", ":")).replace("],[", "],\n[")
    )
    print("ROUTE", title, len(mats), len(placements), slots, tris, safe, flush=True)
    scene.world = bpy.data.worlds.new("Atmosphere")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = rgb(
        THEMES[i][7]
    )
    sun = bpy.data.lights.new("Sun", "SUN")
    sun.energy = 3.3
    sun.angle = 0.12
    light = bpy.data.objects.new("Sun", sun)
    scene.collection.objects.link(light)
    light.rotation_euler = (
        Vector((0.56, -0.34, -0.81)).to_track_quat("-Z", "Y").to_euler()
    )
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    from sky import install

    install(scene, i, THEMES[i], rgb)
    scene.frame_start = 1
    scene.frame_end = 241
    scene.render.fps = 30
    cam = bpy.data.cameras.new("Flight camera")
    cam.lens = 18.8
    cam.clip_end = 4700
    obj = bpy.data.objects.new("Flight camera", cam)
    scene.collection.objects.link(obj)
    scene.camera = obj
    for fr, d, h in [(1, 26, 169), (121, 695, 102), (241, 1398, 207)]:
        obj.location = (0, -d, h)
        obj.rotation_euler = Vector((0, -1, -0.18)).to_track_quat("-Z", "Y").to_euler()
        obj.keyframe_insert(data_path="location", frame=fr)
    scene.frame_set(1)
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 900
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.clip_end = 40000
                space.clip_start = 0.5
                space.shading.color_type = "MATERIAL"
                space.overlay.show_overlays = False
                space.shading.show_shadows = True
                space.shading.show_cavity = True
                space.shading.cavity_type = "WORLD"
                space.shading.background_type = "VIEWPORT"
                space.shading.background_color = rgb(THEMES[i][7])[:3]
                space.region_3d.view_perspective = "CAMERA"
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (title + ".blend")), compress=True)


if __name__ == "__main__":
    for i in range(6):
        save(i)
