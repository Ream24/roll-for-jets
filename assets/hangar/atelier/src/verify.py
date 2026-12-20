"""Independently reopen every source and re-import its FBX to check the handoff."""

import struct
import sys
from math import radians
from pathlib import Path

import bmesh
import bpy
from io_scene_fbx import parse_fbx
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from build import BUILDING, ROOT, models, palette, target
from geometry import SCREENS


def limits(coords):
    return [Vector(f(p[i] for p in coords) for i in range(3)) for f in (min, max)]


def close(a, b):
    assert (Vector(a) - Vector(b)).length < 0.001, (a, b)


def check_sweep(records):
    """Sweep both moving pieces together, excluding contact with the actual axle."""
    pivot = Vector((0, 0, 5))
    obstacles = []
    for label, (pts, faces, _) in records.items():
        if label.startswith("Housing_"):
            # The bearing between the two side plates intentionally meets the shaft.
            outside = [
                f for f in faces if any((pts[i] - pivot).length > 0.81 for i in f)
            ]
            obstacles.append(BVHTree.FromPolygons(pts, outside, all_triangles=True))
    for degrees in range(0, 101, 5):
        rotation = Matrix.Rotation(radians(degrees), 3, "X")
        for label, (pts, faces, _) in records.items():
            if label.startswith(("Arm_", "Knob_")):
                swept = [pivot + rotation @ (p - pivot) for p in pts]
                tree = BVHTree.FromPolygons(swept, faces, all_triangles=True)
                assert not any(tree.overlap(body) for body in obstacles), (
                    label,
                    degrees,
                )


def inspect(name):
    records = {}
    for obj in bpy.context.scene.objects:
        assert obj.type == "MESH"
        label = obj.name
        key = label if label in SCREENS else label.split("_")[1]
        assert label in SCREENS or label.count("_") == 1
        assert (
            key in palette
            and len(obj.data.materials) == 1
            and obj.data.materials[0].name == key
        ), label
        assert 0 < len(obj.data.polygons) < 10000
        origin = (0, 0, 0)
        if label.startswith(("Arm_", "Knob_")):
            origin = (0, 0, 5)
        if label.startswith("Door_"):
            origin = (0, 0, 31)
        close(obj.matrix_world.translation, origin)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        assert all(e.is_contiguous and e.is_manifold for e in bm.edges), label
        assert all(f.calc_area() > 1e-8 for f in bm.faces), label
        assert bm.calc_volume(signed=True) > 0, label
        bm.free()
        pts = [obj.matrix_world @ v.co for v in obj.data.vertices]
        records[label] = (
            pts,
            [tuple(f.vertices) for f in obj.data.polygons],
            obj.matrix_world.translation.copy(),
        )
        if label in SCREENS:
            # Thin rectangular screens must present a clean local front for SurfaceGui.
            width, height = {
                "NameSign": (42, 7),
                "LeaderboardScreen": (14.18, 13.71),
                "ConsoleScreen": (3.6, 2.2),
            }[label]
            lo, hi = limits([v.co for v in obj.data.vertices])
            assert (
                abs(hi.x - lo.x - width) < 0.001
                and abs(hi.z - lo.z - height) < 0.001
                and hi.y - lo.y < 0.2
            )
            expected = radians(-25) if label == "ConsoleScreen" else 0
            assert abs(obj.rotation_euler.x - expected) < 0.001
    if name in ("RollLever", "LuckyLever"):
        assert {k.split("_")[0] for k in records} == {"Base", "Housing", "Arm", "Knob"}
        lo, hi = limits([p for pts, _, _ in records.values() for p in pts])
        close(lo, (-2, -1.5, 0))
        close(hi, (2, 1.5, 9))
        check_sweep(records)
    if name == "Door":
        assert "Door_Drum" in records
        a, b = limits(records["Door_Panel"][0])
        close((a.x, a.z, 0), (-32, 0, 0))
        close((b.x, b.z, 0), (32, 31, 0))
        for label, (pts, _, _) in records.items():
            if label != "Door_Panel":
                assert min(p.z for p in pts) >= 31, label
    if name == "RollPad":
        assert "Pad_Base" in records
        pts = records["Pad_Ring"][0]
        rs = [p.xy.length for p in pts]
        assert abs(max(rs) - 7) < 0.001 and min(rs) > 6
    if name == "Shell":
        a, b = limits(records["Floor_Concrete"][0])
        close(a, (-46, -58, 0))
        close(b, (46, 58, 0.35))
        for pts, faces, _ in records.values():
            for f in faces:
                tri = [pts[i] for i in f]
                lo, hi = limits(tri)
                if lo.y < -57 and hi.z > 0.5:
                    assert lo.z >= 30.999 or hi.x <= -31.999 or lo.x >= 31.999, (lo, hi)
    for model, screen in (
        ("Frame", "NameSign"),
        ("BuildConsole", "ConsoleScreen"),
        ("LeaderboardFrame", "LeaderboardScreen"),
    ):
        if model == name:
            assert screen in records
    return records


def verify(name):
    base = target(name)
    bpy.ops.wm.open_mainfile(filepath=str(base.with_suffix(".blend")))
    original = inspect(name)
    fbx = base.with_suffix(".fbx")
    root, _ = parse_fbx.parse(str(fbx))
    settings = next(e for e in root.elems if e.id == b"GlobalSettings")
    props = {p.props[0]: p.props[-1] for block in settings.elems for p in block.elems}
    assert props[b"UnitScaleFactor"] == 1
    for axis, index, sign in (
        (b"UpAxis", 2, 1),
        (b"FrontAxis", 1, 1),
        (b"CoordAxis", 0, -1),
    ):
        assert (props[axis], props[axis + b"Sign"]) == (index, sign)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(fbx))
    imported = inspect(name)
    assert original.keys() == imported.keys()
    count = 0
    for label, (points, faces, pivot) in original.items():
        new, polys, origin = imported[label]
        assert (pivot - origin).length < 0.001
        tree = KDTree(len(points))
        for i, p in enumerate(points):
            tree.insert(p, i)
        tree.balance()

        def triangles(pts, tri, tree=tree, label=label):
            mapped = []
            for pos in pts:
                # Treat coincident vertices as one point even if FBX changed their order.
                near = tree.find_range(pos, 0.0003)
                assert near, (label, pos)
                mapped.append(min(index for _, index, _ in near))
            result = []
            for f in tri:
                assert len(f) == 3
                a, b, c = (mapped[i] for i in f)
                result.append(min((a, b, c), (b, c, a), (c, a, b)))
            return sorted(result)

        assert triangles(points, faces) == triangles(new, polys), label
        count += len(faces)

    a, b = limits([p for pts, _, _ in original.values() for p in pts])
    size = b - a
    path = ROOT / "previews" / (name + ".png")
    data = path.read_bytes()
    assert data.startswith(b"\x89PNG") and min(struct.unpack(">II", data[16:24])) >= 800
    print(
        "VERIFIED",
        name,
        len(original),
        count,
        *(round(size[i], 3) for i in (0, 2, 1)),
        max(len(t) for _, t, _ in original.values()),
        flush=True,
    )
    return count


if __name__ == "__main__":
    assert bpy.app.background and len(models) == 22
    counts = {k: verify(k) for k in models}
    building = sum(counts[k] for k in BUILDING)
    stations = sum(counts.values()) - building
    repeats = {"Floodlight": 2, "Crate": 2, "Barrel": 5, "HangingLamp": 8, "Banner": 6}
    placed = building + sum((n - 1) * counts[k] for k, n in repeats.items())
    print("TOTAL", building, stations, placed, flush=True)
    assert building <= 60000 and stations <= 30000
