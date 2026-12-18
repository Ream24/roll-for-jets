"""Validate generated sources and FBX round trips in fresh background scenes."""

import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import MOUNTS, NAMES, ROOT, assemble


def geometry():
    return {
        obj.name: (
            tuple(tuple(v.co) for v in obj.data.vertices),
            tuple((tuple(f.vertices), f.material_index) for f in obj.data.polygons),
            tuple(mat.name for mat in obj.data.materials),
        )
        for obj in bpy.context.scene.objects
        if obj.type == "MESH"
    }


def inspect(name, source):
    meshes = {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}
    if name in ("WoodenPlane", "JetPlane"):
        assert set(meshes) == set(MOUNTS)
    else:
        assert set(meshes) == {name.removeprefix("Jet")}
    if "Hull" in meshes:
        for slot, pos in MOUNTS.items():
            obj = bpy.data.objects["Attach_" + slot]
            assert obj.parent == meshes["Hull"] and obj.type == "EMPTY"
            assert (obj.matrix_world.translation - Vector(pos)).length < 0.001, (name, slot, obj.matrix_world)
    sizes = {}
    for slot, obj in meshes.items():
        if source:
            assert obj.matrix_world.is_identity
            bm = bmesh.new()
            bm.from_mesh(obj.data)
            assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
            assert bm.calc_volume(signed=True) > 0
            bm.free()
        if name.startswith("Jet"):
            assert "Paint" in obj.data.materials and "Glow" in obj.data.materials
        coords = [obj.matrix_world @ v.co for v in obj.data.vertices]
        bounds = tuple(round(fn(p[i] for p in coords), 3) for i in range(3) for fn in (min, max))
        sizes[slot] = (sum(len(p.vertices) - 2 for p in obj.data.polygons), bounds)
    assert sum(t for t, _ in sizes.values()) < 5000
    return sizes


def check():
    assert bpy.app.background
    player = {}
    for name in NAMES:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        assemble(name)
        generated = geometry()
        bpy.ops.wm.open_mainfile(filepath=str(ROOT / (name + ".blend")))
        assert geometry() == generated, name
        source = inspect(name, True)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.wm.fbx_import(filepath=str(ROOT / (name + ".fbx")))
        imported = inspect(name, False)
        for slot, (count, bounds) in source.items():
            n, box = imported[slot]
            assert n == count and all(abs(x - y) < 0.002 for x, y in zip(box, bounds)), (
                name,
                slot,
                imported,
                source,
            )
        if name in ("WoodenPlane", "JetPlane"):
            player[name] = source
        elif name.startswith("Jet"):
            for slot, data in source.items():
                assert player["JetPlane"][slot] == data
        assert (ROOT / "previews" / (name + ".png")).read_bytes()[:8] == b"\x89PNG\r\n\x1a\n"
        print("VERIFIED", name, sum(t for t, _ in source.values()), flush=True)
    maximum = sum(max(p[slot][0] for p in player.values()) for slot in MOUNTS)
    assert maximum < 5000
    print("Worst case across all 32 builds:", maximum)


if __name__ == "__main__":
    check()
