"""Check the material-split FBXs and the same poses used for rendering."""

import json
import sys
from collections import Counter
from math import inf
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "models" / "src"))
import motion
from build import assemble as aircraft
from rig import DATA, SHEETS, bind, evaluate
from sculpt import DESIGNS, ROOT, VFX, assemble, to_blender
from shapes import base_key
from verify import check_axes, geometry


def signature(obj, tree, triangulate):
    b = bmesh.new()
    b.from_mesh(obj.data)
    if triangulate:
        assert all(e.is_manifold and e.is_contiguous for e in b.edges), obj.name
        bmesh.ops.triangulate(b, faces=list(b.faces))
    result = Counter()
    for f in b.faces:
        assert len(f.verts) == 3 and f.calc_area() > 1e-8, obj.name
        points = []
        for v in f.verts:
            _, idx, dist = tree.find(obj.matrix_world @ v.co)
            assert dist < 1e-5, (obj.name, dist)
            points.append(idx)
        result[min(tuple(points[i:] + points[:i]) for i in range(3))] += 1
    b.free()
    return result


def cockpit(tier):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hull = aircraft("Plane_" + tier)[0]
    glass = {i for i, mat in enumerate(hull.data.materials) if mat.name in {"Glass", "Sky", "Ice"}}
    # Sample the original canopy, including its windshield and the cockpit center.
    points = {
        tuple(hull.data.vertices[idx].co)
        for face in hull.data.polygons
        if face.material_index in glass
        for idx in face.vertices
        if hull.data.vertices[idx].co.z >= 0.75
        and abs(hull.data.vertices[idx].co.x) < 1.1
        and -4.5 < hull.data.vertices[idx].co.y < 0.5
    }
    assert points, tier
    return [Vector(p) for p in points]


def playback(tier, meshes, tracks, sample):
    # Check nearest triangle surfaces, including between the vertices of each long blade.
    # Nose safety cylinder is measured around the forward flight axis.
    sample.append(Vector((0, -1.6, 1.3)))
    gap = inf
    span = 0
    data = []
    for name, obj in meshes.items():
        pts = [obj.matrix_world @ v.co for v in obj.data.vertices]
        faces = [p.vertices[:] for p in obj.data.polygons]
        data.append((tracks[name], pts, faces, motion.center(pts)))
    for f in range(97):
        max_x, min_x = -inf, inf
        for entries, pts, faces, center in data:
            pose, _ = evaluate(entries, f / 24, center)
            coords = [pose @ p for p in pts]
            tree = BVHTree.FromPolygons(coords, faces, all_triangles=True)
            gap = min(gap, *(tree.find_nearest(p)[3] for p in sample))
            points = np.asarray(coords)
            max_x = max(max_x, points[:, 0].max())
            min_x = min(min_x, points[:, 0].min())
            assert not np.any((points[:, 1] < -8) & (points[:, 0] ** 2 + points[:, 2] ** 2 < 4**2)), (tier, f)
        span = max(span, max_x - min_x)
    return gap, span


def check():
    assert list(DATA) == list(DESIGNS)
    palette = json.loads((VFX.parent / "models/materials.json").read_text())
    for k, (tier, item) in enumerate(DATA.items()):
        max_parts, max_tris = (6, 1500) if k < 5 else (12, 4000) if k < 10 else (20, 8000)
        base = ROOT / ("Aura_" + tier)
        sample = cockpit(tier)
        assert assemble(tier) == item
        original = geometry()
        bpy.ops.wm.open_mainfile(filepath=str(base.with_suffix(".blend")))
        assert geometry() == original, tier
        trees = {}
        expected = {}
        for obj in bpy.context.scene.objects:
            if obj.type != "MESH":
                continue
            assert obj.matrix_world.is_identity
            tree = trees[obj.name] = KDTree(len(obj.data.vertices))
            for i, v in enumerate(obj.data.vertices):
                tree.insert(v.co, i)
            tree.balance()
            expected[obj.name] = signature(obj, tree, True)
        path = base.with_suffix(".fbx")
        check_axes(path)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.wm.fbx_import(filepath=str(path))
        bpy.context.view_layer.update()
        meshes = {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}
        tracks = bind(tier, meshes)
        assert set(meshes) == set(tracks) == set(expected)
        assert len(meshes) <= max_parts and len(item["emitters"]) <= 3
        assert bool(meshes) == (tier != "Common")
        assert len(meshes) + len(item["emitters"]) == len(bpy.context.scene.objects)
        for i, mount in enumerate(item["emitters"]):
            empty = bpy.data.objects[f"Emitter{i + 1:02}"]
            assert (
                empty.type == "EMPTY"
                and (empty.matrix_world.translation - Vector(to_blender(mount["at"]))).length < 0.001
            )
            assert mount["texture"] in SHEETS and 0 < mount["rate"] <= 12
        total = 0
        for key, obj in meshes.items():
            slot, tag = key.split("_")
            assert slot == "Aura" and base_key(tag) in palette
            assert obj.matrix_world.translation.length < 1e-5
            assert len(obj.data.materials) == 1 and obj.data.materials[0].name == tag
            assert signature(obj, trees[key], False) == expected[key], key
            total += len(obj.data.polygons)
            # Check every imported off-center pivot against the actual mesh on its side.
            for r, i, _ in tracks[key]:
                if r["type"] == "wave" or key.startswith("Aura_Facet") and r["type"] == "spin":
                    pivot = r["pivot"][i] if r["type"] == "wave" else r["pivot"]
                    points = [obj.matrix_world @ v.co for v in obj.data.vertices]
                    assert min((v - Vector(to_blender(pivot))).length for v in points) < 1.9, key
        assert total <= max_tris
        gap, span = playback(tier, meshes, tracks, sample)
        print(
            f"CHECK {tier} meshes={len(meshes)} triangles={total} mounts={len(item['emitters'])} clearance={gap:.2f} span={span:.2f}",
            flush=True,
        )
        assert gap >= 4, tier
        if meshes:
            assert abs(span - SHEETS["Aura" + tier]["size"]) < 5, tier


def check_gifs():
    from PIL import Image, ImageSequence

    views = [tier + view for tier in DATA for view in ("Chase", "Side")] + ["InfiniteGlacier"]
    for clip in views:
        with Image.open(ROOT / "previews" / f"{clip}.gif") as img:
            assert img.size == (544, 320) and img.info["loop"] == 0, clip
            duration = 0
            samples = set()
            for f in ImageSequence.Iterator(img):
                duration += f.info["duration"]
                samples.add(hash(f.convert("RGB").resize((64, 40)).tobytes()))
            assert duration == 4000 and len(samples) >= 10, (clip, duration, len(samples))
    print("CHECK", len(views), "animated previews, four seconds each", flush=True)


if __name__ == "__main__":
    assert bpy.app.background
    check()
    if "--gifs" in sys.argv:
        check_gifs()
