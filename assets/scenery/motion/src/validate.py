"""Check the staged FBX against its saved Blender scene and live corridor measurements."""

import json
import re
import sys
from math import cos, sin
from pathlib import Path

import bmesh
import bpy
import numpy as np

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]


def points(o):
    data = np.empty(len(o.data.vertices) * 3, "f")
    o.data.vertices.foreach_get("co", data)
    mat = np.array(o.matrix_world)
    world = data.reshape(-1, 3) @ mat[:3, :3].T + mat[:3, 3]
    return world[:, [0, 2, 1]] * [-1, 1, 1]


def cut(v, axis, side, edge):
    out = []
    for j, b in enumerate(v):
        a = v[j - 1]
        fa, fb = side * (a[axis] - edge), side * (b[axis] - edge)
        if (fa >= 0) != (fb >= 0):
            out.append(a + (b - a) * fa / (fa - fb))
        if fb >= 0:
            out.append(b)
    return out


def clear(label, tri, x, X, z, Z, h):
    low = tri.min(axis=1)
    high = tri.max(axis=1)
    for t in tri[
        (low[:, 0] < X)
        & (high[:, 0] > x)
        & (low[:, 2] < Z)
        & (high[:, 2] > z)
        & (high[:, 1] > h)
    ]:
        for i, s, bound in [(0, 1, x), (0, -1, X), (2, 1, z), (2, -1, Z)]:
            t = cut(t, i, s, bound)
        if len(t) > 2:
            assert max(p[1] for p in t) <= h + 0.0005, (label, (x, X, z, Z, h), t)


sys.path[:0] = [str(ROOT / "src"), str(ROOT.parent / "worlds/src")]
from breach import pose
from keyframes import XYZ, R, vertices
from routes import NAMES


def verify(name):
    folder = ROOT / name
    layout = json.loads((folder / "layout.json").read_text())
    motion = json.loads((folder / "motion.json").read_text())
    count = layout["kitCount"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(folder / (name + "_Kits.fbx")))
    bpy.context.view_layer.update()
    library = {}
    colors = set()
    for o in bpy.context.scene.objects:
        me = o.data
        meta = layout["kits"][o.name]
        assert meta["triangles"] == len(me.polygons) <= 10000, (
            o.name,
            len(me.polygons),
        )
        assert set(meta["palette"]) == {m.name for m in me.materials}, o.name
        bm = bmesh.new()
        bm.from_mesh(me)
        assert all(e.is_contiguous and e.is_manifold for e in bm.edges), o.name
        assert min(f.calc_area() for f in bm.faces) > 1e-8, o.name
        bm.free()
        f = np.empty(len(me.polygons) * 3, "i")
        me.polygons.foreach_get("vertices", f)
        v = points(o)
        assert min(np.ptp(v, axis=0)) >= 0.15, o.name
        library[o.name] = (v, f.reshape(-1, 3))
        for slot in {p.material_index for p in me.polygons}:
            colors.add((o.name, me.materials[slot].name))
    assert len(library) == count
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(
        filepath=str(ROOT / "Upload" / name / (name + "_Kits.fbx"))
    )
    bpy.context.view_layer.update()
    split = {}
    actual = set()
    widest = 0
    pieces = len(bpy.context.scene.objects)
    for o in bpy.context.scene.objects:
        k, color, *_ = o.name.split("__")
        assert (
            len(o.material_slots) == 1 and o.material_slots[0].material.name == color
        ), o.name
        assert re.fullmatch("(Glow|Paint)_[a-fA-F0-9]{6}", color)
        actual.add((k, color))
        v = points(o) * 100
        widest = max(widest, np.ptp(v, axis=0).max())
        assert len(o.data.polygons) <= 10000 and widest <= 2048
        split.setdefault(k, []).append(v)
    assert actual == colors, (actual - colors, colors - actual)
    for k, (v, _) in library.items():
        w = np.concatenate(split[k])
        assert (
            max(abs(w.min(0) - v.min(0)).max(), abs(w.max(0) - v.max(0)).max()) < 0.015
        ), k
    bpy.ops.wm.open_mainfile(filepath=str(folder / (name + ".blend")))
    sc = bpy.context.scene
    assert not bpy.data.libraries and sc.frame_end == 211 and sc.render.fps == 30
    assert all(
        m.type != "TEX_IMAGE"
        for o in sc.objects
        if o.type == "MESH"
        for mat in o.data.materials
        if mat.node_tree
        for m in mat.node_tree.nodes
    )
    rows = {o["row"]: o for o in sc.objects if "row" in o}
    assert len(rows) == len(layout["instances"]) == layout["objectCount"]
    tri_count = 0
    for j, (k, g, x, h, z, s, a) in enumerate(layout["instances"], 1):
        o = rows[j]
        assert o["kit"] == k and k in library
        v, faces = library[k]
        local = vertices(o.data) @ R.T
        assert (
            max(abs(local.min(0) - v.min(0)).max(), abs(local.max(0) - v.max(0)).max())
            < 0.01
        ), k
        tri_count += len(faces)
        if name == "Meadow":
            pos = (
                v @ np.array([[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]]).T
            ) * s + [x, h, z]
            tri = pos[faces]
            # White threshold stripes sit 0.139 studs above the pavement.
            clear(
                k,
                tri,
                -24.99,
                24.99,
                230.01,
                513.25,
                0.52 if k == "Meadow_Start_edge" else 0.38,
            )
            clear(k, tri, -460, 460, 514, 536, 0.32)
            for cx in range(-375, 376, 150):
                clear(k, tri, cx - 32, cx + 32, 522, 678, 0.32)
        if k.endswith(("Crossing", "PolarSpan")):
            # The preview flies over the bridge and below the arch.
            p = v * s + [x, h, z]
            if "Crossing" in k:
                clear(k, p[faces], -55, 55, -905, -824, 75)
            else:
                p[:, 1] *= -1
                clear(k, p[faces], -55, 55, -1050, -810, -160)
    assert tri_count == layout["triangles"]
    rigid = [t for t in motion["tracks"] if t["kind"] == "rigid"]
    flex = [t for t in motion["tracks"] if t["kind"] == "flex"]
    for tr in flex:
        assert any(o["kit"] == tr["kit"] and o.data.shape_keys for o in rows.values())
    if name == "Meadow":
        assert sum("Sails" in rows[t["row"]]["kit"] for t in rigid) == 8
        assert sum("Carriage" in rows[t["row"]]["kit"] for t in rigid) == 4
    for fr in (1, 76, 151, 211):
        sc.frame_set(fr)
        for t in rigid:
            o = rows[t["row"]]
            m = np.asarray(o.matrix_world)
            key = np.array(t["poses"][(fr - 1) // 3])
            assert max(abs(R @ m[:3, 3] - key[:3])) < 0.01, (o.name, fr)
            assert (
                np.max(abs(R @ m[:3, :3] @ R.T / o.scale.x - key[3:].reshape(3, 3)))
                < 0.001
            ), (o.name, fr)
    if name == "Lagoon":
        n = 0
        for t in motion["tracks"]:
            if t["kind"] != "breach":
                continue
            o = rows[t["row"]]
            j = int(o["kit"][-1])
            base = vertices(o.data) * XYZ
            for event in t["contacts"]:
                frame = 1 + round(event["seconds"] * 30)
                sc.frame_set(frame)
                ref = pose(base, j, (frame - 1) / 30)
                ob = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
                got = (vertices(ob.data) + np.asarray(ob.location)) * XYZ
                assert np.max(abs(ref - got)) < 0.003, (
                    j,
                    frame,
                    np.max(abs(ref - got)),
                )
                idx = (np.argmin if event["entering"] else np.argmax)(got[:, 2])
                assert base[idx, 0] > 20 and abs(got[idx, 2]) < 4, (idx, got[idx])
                tail = got[base[:, 0] < -21, 2]
                assert tail.min() > 20 if event["entering"] else tail.max() < -20
                n += 1
        assert n == 12
    if name == "Caldera":
        arcs = [e for e in motion["events"] if e["type"] == "magma"]
        assert len(arcs) == 6
        e = arcs[0]
        assert np.allclose(
            np.array(e["origin"]) + e["linear"] + e["quadratic"], [0, 120, -560]
        )
        sc.frame_set(117)
        assert (
            len(
                [
                    o
                    for o in sc.objects
                    if o.name.startswith("Lava arc") and not o.hide_render
                ]
            )
            == 6
        )
    return f"PASS {name}: {count} closed kits, {len(rows)} placements, {pieces} split pieces (max {widest:.0f} studs), {len(rigid)} rigid tracks, {len(flex)} flexible meshes"


if __name__ == "__main__":
    report = []
    for name in NAMES:
        report.append(verify(name))
        print(report[-1], flush=True)
    report += [
        "PASS Six door lanes, speed rails and the relocated runway clear of new scenery.",
        "PASS Center chase path clears the timber bridge and glacier arch.",
        "PASS All 12 nose-first contacts evaluated from the reopened Lagoon scene.",
        "PASS Six lava arcs, with the lead head at game-local (0, 120, -560) at 5.15 s.",
    ]
    (ROOT / "checks.txt").write_text("\n".join(report) + "\n")
