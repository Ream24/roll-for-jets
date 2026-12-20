"""Independently reopen the FBX, apply the JSON transforms and compare to the saved scene."""

import json
import sys
from math import cos, sin
from pathlib import Path

import bmesh
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.dont_write_bytecode = True
from routes import KM, NAMES


def points(o):
    data = np.empty(len(o.data.vertices) * 3, "f")
    o.data.vertices.foreach_get("co", data)
    a = np.array(o.matrix_world)
    return data.reshape(-1, 3) @ a[:3, :3].T + a[:3, 3]


def convert(p):
    return p[:, [0, 2, 1]] * [-1, 1, 1]


def check(i, n):
    stem = ROOT / n
    data = json.loads((stem / "layout.json").read_text())
    assert data["startMeters"] == KM[i] and data["endMeters"] == KM[i + 1]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(stem / (n + "_Kits.fbx")))
    bpy.context.view_layer.update()
    library = {}
    triangles = {}
    for o in bpy.context.scene.objects:
        assert o.type == "MESH", o.name
        meta = data["kits"][o.name]
        assert meta["triangles"] == len(o.data.polygons) < 10000
        assert {c.name for c in o.data.materials} == set(meta["palette"]), o.name
        bm = bmesh.new()
        bm.from_mesh(o.data)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges), o.name
        assert min(f.calc_area() for f in bm.faces) > 1e-6, o.name
        bm.free()
        library[o.name] = convert(points(o))
        indices = np.empty(len(o.data.polygons) * 3, "i")
        o.data.polygons.foreach_get("vertices", indices)
        triangles[o.name] = indices.reshape(-1, 3)
    assert len(library) == len(data["kits"])
    bpy.ops.wm.open_mainfile(filepath=str(stem / (n + ".blend")))
    bpy.context.view_layer.update()
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert len(objs) == len(data["instances"]) == data["objectCount"]
    assert data["materialSections"] < 2500
    bykey = {(o.data.name, tuple(round(x, 2) for x in o.location)): o for o in objs}
    assert len(bykey) == len(objs)
    diff = 0
    limit = 0
    for name, g, x, y, z, s, a in data["instances"]:
        o = bykey.pop((name, tuple(round(float(np.float32(k)), 2) for k in (-x, z, y))))
        assert g == o.users_collection[0].name
        mat = np.array([[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]])
        actual = library[name] @ mat.T * s + [x, y, z]
        ref = convert(points(o))
        # FBX importers can change vertex ordering. Compare both sets of extrema.
        diff = max(
            diff,
            abs(ref.min(axis=0) - actual.min(axis=0)).max(),
            abs(ref.max(axis=0) - actual.max(axis=0)).max(),
        )
        if min(actual[:, 0]) < 120 and max(actual[:, 0]) > -120:
            faces = actual[triangles[name]]
            lateral = faces[:, :, 0]
            cand = faces[(lateral.min(axis=1) < 120) & (lateral.max(axis=1) > -120)]
            if not len(cand):
                continue
            lo, hi = cand[:, :, 1].min(axis=1), cand[:, :, 1].max(axis=1)
            assert all((hi < 25) | (lo > 400)), (name, min(lo), max(hi))
            if (hi < 25).any():
                limit = max(limit, max(hi[hi < 25]))
    assert diff < 0.02, (n, diff)
    result = f"{n}   {len(library)} kits   {len(objs)} objects   {data['materialSections']} sections   {data['triangles']} tris   max bounds error {diff:.4f}   highest low decor {limit:.2f}"
    print("PASS", result, flush=True)
    return result


report = [check(i, n) for i, n in enumerate(NAMES)]
(ROOT / "checks.txt").write_text(
    "Blender FBX round trip and layout validation (studs)\nClosed edges, consistent winding, positive face area, fewer than 10000 triangles per kit.\nThe full 240 stud lane is clear from altitude 25 to 400.\n"
    + "\n".join(report)
    + "\n"
)
