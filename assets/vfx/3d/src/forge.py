"""Hull-space construction. Source reference aircraft are excluded from FBX selection."""

import sys, json
from pathlib import Path
from math import cos, sin, tau
import bmesh, bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]
VFX = ROOT.parent
MODELS = VFX.parent / "models"
sys.dont_write_bytecode = True
sys.path.insert(0, str(MODELS / "src"))
from shapes import base_key
from rarity import TIERS as TIERS


def read(path):
    return json.loads(path.read_text(encoding="utf8"))


def save(path, data):
    path.write_text(json.dumps(data, indent=2, allow_nan=False) + "\n", encoding="utf8")


def xyz(v):
    return [-v[0], v[2], v[1]]


def vec(p):
    return [round(float(x), 5) for x in p]


def objects():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def surface(o):
    return np.array([xyz(o.matrix_world @ v.co) for v in o.data.vertices]), [
        tuple(f.vertices) for f in o.data.polygons
    ]


def imported(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(path.with_suffix(".fbx")))
    bpy.context.view_layer.update()
    return {o.name: surface(o) for o in objects()}


def plane(t):
    name = "WoodenPlane" if t == "Wooden" else "Plane_" + t
    premium = MODELS.parent / "premium/models" / name
    return premium if premium.with_suffix(".fbx").exists() else MODELS / name


def group(data, slot):
    return np.unique(
        np.concatenate([p for k, (p, _) in sorted(data.items()) if k.startswith(slot + "_")]), axis=0
    )


def tree(data):
    pts = []
    faces = []
    for p, f in data.values():
        faces.extend([tuple(i + len(pts) for i in a) for a in f])
        pts.extend(p)
    return BVHTree.FromPolygons(pts, faces)


def nearest(data, slot, p):
    return vec(tree({k: v for k, v in sorted(data.items()) if k.startswith(slot + "_")}).find_nearest(p)[0])


def landmarks(data):
    wing = group(data, "Wings")
    body = group(data, "Hull")
    gun = group(data, "Weapon")
    rear = body[(abs(body[:, 0]) < 0.44) & (body[:, 1] < 0.82) & (body[:, 1] > -0.2)]
    outlet = nearest(
        data,
        "Hull",
        (
            0,
            0.2
            if len(data.get("Hull_Glow", ([],))[0])
            and np.any(
                (np.abs(data["Hull_Glow"][0][:, 0]) < 0.37)
                & (data["Hull_Glow"][0][:, 2] > 4)
                & (data["Hull_Glow"][0][:, 1] < 0.2)
            )
            else 0.46,
            rear[:, 2].max() + 0.02,
        ),
    )
    refs = dict(
        EngineNozzle=outlet,
        Tail=nearest(data, "Hull", (0, 0.8, outlet[2] - 0.42)),
        Keel=nearest(data, "Hull", (0, -0.55, 4.05)),
        Canopy=nearest(data, "Hull", (0, 2.1, -1.7)),
        Nose=nearest(data, "Engine", (0, 0, min(group(data, "Engine")[:, 2]))),
        FuelTank=nearest(data, "FuelTank", (0, -3, 0)),
    )
    for s, side in [(-1, "Left"), (1, "Right")]:
        tip = wing[(s * wing[:, 0]).argmax()]
        refs["Wingtip" + side] = vec(tip)
        refs["Root" + side] = nearest(data, "Wings", (s * 2.35, 0.2, 0))
        aft = wing[(wing[:, 2] > 2.5) & (s * wing[:, 0] >= 0) & (abs(wing[:, 0]) < 5)]
        refs["Fin" + side] = (
            vec(aft[(aft[:, 1] + aft[:, 2] * 0.23).argmax()])
            if len(aft)
            else nearest(data, "Hull", (s, 1.4, 4))
        )
        barrel = gun[s * gun[:, 0] > 0.8]
        rim = barrel[barrel[:, 2] < barrel[:, 2].min() + 0.01]
        refs["Muzzle" + side] = nearest(data, "Weapon", rim.mean(0))
    refs["Muzzle"] = refs["MuzzleLeft"]
    return refs


def reference(path):
    data = imported(path)
    bpy.ops.wm.open_mainfile(filepath=str(path.with_suffix(".blend")), load_ui=False, use_scripts=False)
    # Use the editable model for context, the actual Studio export for landmarks.
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        o.name = "Guide." + o.name
        o.hide_render = True
        o.hide_select = True
        for mat in o.data.materials:
            if not mat.name.startswith("Guide."):
                mat.name = "Guide." + mat.name
    bpy.context.view_layer.update()
    return data


def marker(name, p):
    o = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(o)
    o.location = xyz(p)
    o.empty_display_size = 0.16
    o.show_name = True
    return o


class Kit:
    def __init__(self, prefix, refs):
        self.prefix = prefix + "_"
        self.refs = refs
        self.parts = {}
        self.tracks = []

    def loft(self, key, rows, loop=False):
        v, f = self.parts.setdefault(key, ([], []))
        start = len(v)
        n = len(rows[0])
        m = len(rows)
        v.extend(xyz(p) for row in rows for p in row)
        for i in range(m if loop else m - 1):
            a = start + i * n
            b = start + (i + 1) % m * n
            for j in range(n):
                k = (j + 1) % n
                f.append((a + j, a + k, b + k, b + j))
        if not loop:
            f.extend([list(reversed(range(start, start + n))), list(range(len(v) - n, len(v)))])

    def tube(self, key, points, r, n=7, loop=False):
        path = list(map(Vector, points))
        rows = []
        u = None
        for i, p in enumerate(path):
            prev = path[i - 1] if i or loop else p
            nxt = path[(i + 1) % len(path)] if i + 1 < len(path) or loop else p
            w = ((p - prev).normalized() + (nxt - p).normalized()).normalized()
            if u is None:
                u = w.orthogonal().normalized()
            v = w.cross(u).normalized()
            u = v.cross(w).normalized()
            a = r[i] if isinstance(r, list) else r
            rows.append([p + a * (u * cos(tau * j / n) + v * sin(tau * j / n)) for j in range(n)])
        self.loft(key, rows, loop)

    def disk(self, key, x, y, z, r, h, n=12, end=None):
        self.tube(key, [(x, y, z - h / 2), (x, y, z + h / 2)], [r, r if end is None else end], n)

    def torus(self, key, p, r, w, n=20, sides=6):
        self.tube(
            key,
            [(p[0] + r * cos(i * tau / n), p[1] + r * sin(i * tau / n), p[2]) for i in range(n)],
            w,
            sides,
            True,
        )

    def box(self, key, p, size):
        self.loft(
            key,
            [
                [
                    [p[0] + a * size[0] / 2, p[1] + b * size[1] / 2, p[2] + s * size[2] / 2]
                    for a, b in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                ]
                for s in (-1, 1)
            ],
        )

    def gem(self, key, a, b, r, n=5):
        self.tube(key, [a, Vector(a).lerp(Vector(b), 0.36), b], [r * 0.39, r, r * 0.12], n)

    def track(self, kind, key, chain=False, **kw):
        self.tracks.append({"type": kind, ("chain" if chain else "mesh"): self.prefix + key, **kw})

    def export(self, base):
        base.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.object.select_all(action="DESELECT")
        for k, p in self.refs.items():
            marker(k if k.startswith("Attach_") else "Ref_" + k, p).select_set(True)
        palette = read(MODELS / "materials.json")
        for key, (v, f) in self.parts.items():
            name = self.prefix + key
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata(v, [], f)
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            bm.to_mesh(mesh)
            bm.free()
            o = bpy.data.objects.new(name, mesh)
            bpy.context.scene.collection.objects.link(o)
            o.select_set(True)
            mat = bpy.data.materials.new(key)
            spec = palette[base_key(key)]
            mat.diffuse_color = (
                *(float(c / 255) ** 2.2 for c in spec["color"]),
                1 - spec.get("transparency", 0),
            )
            mat.metallic = 0.8 if spec["material"] == "Metal" else 0
            mesh.materials.append(mat)
        bpy.context.view_layer.update()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(base.with_suffix(".blend")), compress=True)
        bpy.ops.export_scene.fbx(
            filepath=str(base.with_suffix(".fbx")),
            use_selection=True,
            object_types={"EMPTY", "MESH"},
            axis_forward="-Y",
            axis_up="Z",
            use_triangles=True,
            bake_anim=False,
            add_leaf_bones=False,
            mesh_smooth_type="FACE",
            use_custom_props=False,
        )
        print("BUILT", base.name, len(self.parts), flush=True)
