"""Blender-only scenery library and world-space animation bake."""

import bpy, bmesh, json, re, hashlib, math
from pathlib import Path
from mathutils import Matrix, Vector
import numpy as np

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root / "Kestrel.blend"))
sc = bpy.context.scene
sc.frame_set(1)
bpy.context.view_layer.update()
R = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))


def save(name, data):
    (root / (name + ".json")).write_text(
        json.dumps(data, separators=(",", ":"), allow_nan=False).replace("],[", "],\n[")
        + "\n"
    )


def fmt(a):
    return [round(float(i), 6) for i in a]


def position(v):
    return fmt([-v.x, v.z, v.y + 350])


def pose(o, basis):
    p, q, _ = o.matrix_world.decompose()
    rot = R @ q.to_matrix() @ basis
    return position(p) + fmt([v for row in rot for v in row])


meadow = (root.parent / "motion/Meadow/layout.json").read_bytes()
old = json.loads(meadow)
skip = [
    i
    for i, row in enumerate(old["instances"], 1)
    if row[4] > -1750
    or row[0].startswith("Meadow_Vale_")
    or row[0] in ("Meadow_Start_bed", "Meadow_Start_edge")
]
save(
    "replace",
    dict(
        source="assets/scenery/motion/Meadow/layout.json",
        sha256LF=hashlib.sha256(meadow.replace(b"\r\n", b"\n")).hexdigest(),
        skipRowsOneBased=skip,
    ),
)
# Batch trees together per streaming cell, preserving each
# vertex position, palette and pivot relative to its cell. Source stays editable.
cells = {}
for o in list(sc.objects):
    if o.type == "MESH" and o.data.name.startswith("Alpine fir"):
        cells.setdefault(tuple(math.floor(v / 280) for v in o.location[:2]), []).append(
            o
        )
for (cx, cy), trees in sorted(cells.items()):
    origin = Vector((280 * cx + 140, 280 * cy + 140, 0))
    v = []
    faces = []
    slots = []
    palette = []
    for o in trees:
        first = len(v)
        v.extend(o.matrix_world @ a.co - origin for a in o.data.vertices)
        for f in o.data.polygons:
            faces.append([first + i for i in f.vertices])
            col = o.data.materials[f.material_index]
            if col not in palette:
                palette.append(col)
            slots.append(palette.index(col))
        bpy.data.objects.remove(o, do_unlink=True)
    me = bpy.data.meshes.new("Forest")
    me.from_pydata(v, [], faces)
    for col in palette:
        me.materials.append(col)
    me.polygons.foreach_set("material_index", slots)
    me.update()
    patch = bpy.data.objects.new("Forest", me)
    patch.location = origin
    sc.collection.objects.link(patch)
bpy.context.view_layer.update()
layout = []
cache = {}
kits = {}
library = []
tracked = []
triangles = sections = 0
for o in list(sc.objects):
    if o.type not in ("MESH", "FONT") or any(
        u.name.startswith("Reference") for u in o.users_collection
    ):
        continue
    p, q, s = o.matrix_world.decompose()
    assert abs(s.x - s.y) + abs(s.x - s.z) < 0.0001
    moving = bool(o.animation_data or (o.parent and o.parent.animation_data))
    a = q.to_euler().z if not moving else 0
    rot = Matrix.Rotation(-a, 3, "Z") @ q.to_matrix()
    key = (o.data, tuple(round(x, 4) for row in rot for x in row))
    if key not in cache:
        label = re.sub("[^a-zA-Z0-9]", "", o.name.split(".")[0])[:23] or "Lettering"
        name = "Kestrel_%03d_%s" % (len(cache) + 1, label)
        me = (
            o.data.copy()
            if o.type == "MESH"
            else bpy.data.meshes.new_from_object(
                o.evaluated_get(bpy.context.evaluated_depsgraph_get())
            )
        )
        me.name = name
        me.transform(rot.to_4x4())
        bm = bmesh.new()
        bm.from_mesh(me)
        if o.type == "FONT":
            bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0001)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.to_mesh(me)
        bm.free()
        me.update()
        assert len(me.polygons) > 0, name
        palette = [c.name for c in me.materials]
        assert all(re.fullmatch(r"(Paint|Glow)_[0-9a-fA-F]{6}", n) for n in palette), (
            name,
            palette,
        )
        kits[name] = dict(triangles=len(me.polygons), palette=palette)
        cache[key] = name
        library.append(bpy.data.objects.new(name, me))
    name = cache[key]
    layout.append([name, "Ambient", *position(p), round(s.x, 6), round(a, 6)])
    triangles += kits[name]["triangles"]
    sections += len(kits[name]["palette"])
    if moving:
        tracked.append(
            (
                o,
                q.to_matrix().transposed() @ R.transposed(),
                dict(row=len(layout), name=o.name, poses=[]),
            )
        )
save(
    "layout",
    dict(
        id="Kestrel",
        name="Kestrel Air Station",
        startMeters=0,
        endMeters=500,
        studsPerMeter=3.5,
        kitCount=len(kits),
        objectCount=len(layout),
        sky=["348cdb", "d1edf9", "ffefd0"],
        kits=kits,
        triangles=triangles,
        materialSections=sections,
        fields=old["fields"],
        instances=layout,
    ),
)
mobile = [
    i
    for i, (name, _, x, y, z, s, a) in enumerate(layout, 1)
    if ("Forest" in name and (abs(x) > 420 or z < -920))
    or any(k in name for k in ("Staged", "Stores", "Cloudbank", "Groundpower"))
]
save("mobile", dict(skipRowsOneBased=mobile))
for f in range(1, 602):
    sc.frame_set(f)
    for o, basis, track in tracked:
        track["poses"].append(pose(o, basis))
for o, _, track in tracked:
    if o.name != "Ridge line express":
        assert np.allclose(track["poses"][0], track["poses"][-1], atol=0.002), o.name
save("motion", dict(hz=30, seconds=20, tracks=[t[2] for t in tracked]))
player = next(o for o in sc.objects if o.name.startswith("Departure"))
camera = sc.objects["Launch"]
samples = []
for i in range(301):
    sc.frame_set(451 + i // 2, subframe=(i % 2) * 0.5)
    jet = pose(player, R.transposed())
    cam = pose(camera, Matrix.Identity(3))
    samples.append(jet + cam + fmt([player["fold"], player["thrust"], player["climb"]]))
data = np.array(samples)
assert np.all(np.diff(data[:, 2]) < 0)
assert np.all(np.diff(data[:, 1]) > -0.001)
assert np.allclose(data[-1, :3], [0, 60, 0]) and samples[0][2] == 502
assert max(np.linalg.norm(np.diff(data[:, 12:15], axis=0), axis=1)) < 3.6
assert max(np.linalg.norm(np.diff(data[:, 15:24], axis=0), axis=1)) < 0.10
save(
    "takeoff",
    dict(
        hz=60,
        seconds=5,
        referenceGroundY=samples[0][1],
        verticalFOV=round(
            math.degrees(2 * math.atan(18 * 9 / 16 / camera.data.lens)), 5
        ),
        fields=["jetXYZ_R00to22", "cameraXYZ_R00to22", "gearFold", "thrust", "climb"],
        samples=samples,
    ),
)
print(
    "Layout",
    len(layout),
    "kits",
    len(kits),
    "sections",
    sections,
    "triangles",
    triangles,
    "replace",
    len(skip),
    "tracks",
    len(tracked),
    "takeoff",
    len(samples),
    flush=True,
)
bpy.ops.object.select_all(action="DESELECT")
for ob in library:
    sc.collection.objects.link(ob)
    ob.select_set(True)
bpy.context.view_layer.update()
bpy.ops.export_scene.fbx(
    filepath=str(root / "Kestrel_Kits.fbx"),
    object_types={"MESH"},
    use_selection=True,
    axis_forward="-Y",
    axis_up="Z",
    use_triangles=True,
    bake_anim=False,
    add_leaf_bones=False,
    mesh_smooth_type="FACE",
)
