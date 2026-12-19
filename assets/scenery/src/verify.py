"""Independently reopen sources and compare each oriented material triangle after import."""

import sys
from pathlib import Path

import bmesh
import bpy
from io_scene_fbx import parse_fbx
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from build import ROOT, city, colors, layouts, pines, sizes, town


def inspect(name, dims):
    records = {}
    coords = []
    for obj in bpy.context.scene.objects:
        key, paint = obj.name.split("_")
        assert key == name or (name == "Windmill" and key == "Blades")
        assert len(obj.data.materials) == 1 and paint in colors and obj.data.materials[0].name == paint
        if key == name:
            assert obj.matrix_world.translation.length < 1e-4
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        assert all(e.is_contiguous and e.is_manifold for e in bm.edges), obj.name
        assert bm.calc_volume(signed=True) > 0
        bm.free()
        pts = [obj.matrix_world @ v.co for v in obj.data.vertices]
        coords.extend(pts)
        records[obj.name] = (
            pts,
            [tuple(f.vertices) for f in obj.data.polygons],
            obj.matrix_world.translation.copy(),
        )
    for axis, span in enumerate(dims):
        lo = min(p[axis] for p in coords)
        hi = max(p[axis] for p in coords)
        assert abs(hi - lo - span) < 0.001 and abs(lo if axis == 2 else lo + hi) < 0.001, (name, axis, lo, hi)
    return records


def verify(name, dims):
    base = ROOT / ("Meadow" if (ROOT / "Meadow" / (name + ".blend")).exists() else "Canyon") / name
    bpy.ops.wm.open_mainfile(filepath=str(base.with_suffix(".blend")))
    original = inspect(name, dims)
    fbx = base.with_suffix(".fbx")
    root, _ = parse_fbx.parse(str(fbx))
    settings = next(e for e in root.elems if e.id == b"GlobalSettings")
    props = {p.props[0]: p.props[-1] for block in settings.elems for p in block.elems}
    assert props[b"UnitScaleFactor"] == 1
    for axis, index, sign in ((b"UpAxis", 2, 1), (b"FrontAxis", 1, 1), (b"CoordAxis", 0, -1)):
        assert (props[axis], props[axis + b"Sign"]) == (index, sign)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(fbx))
    imported = inspect(name, dims)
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
                # Coincident branch ends can round to different nearest vertices in FBX.
                near = tree.find_range(pos, 0.0002)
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
    if name in city:
        assert 3000 <= count <= 8000
    if name in town + ["GasStation", "WaterTower", "Windmill", "Barn"]:
        assert 1500 <= count <= 6000
    if name in pines + ["Oak", "Palm", "Boulder", "Granite", "Shale"]:
        assert 300 <= count <= 1500
    print("VERIFIED", name, len(original), count, flush=True)


if __name__ == "__main__":
    assert bpy.app.background and len(sizes) == 31
    for key, size in sizes.items():
        verify(key, size)
    for label in layouts:
        assert (ROOT / "previews" / (label + ".png")).read_bytes().startswith(b"\x89PNG")
