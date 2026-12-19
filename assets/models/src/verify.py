"""Validate generated sources and FBX round trips in fresh background scenes."""

import json
import sys
from collections import Counter
from pathlib import Path

import bmesh
import bpy
from io_scene_fbx import parse_fbx
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import FLEET, MOUNTS, NAMES, ROOT, assemble
from shapes import COLORS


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


def check_axes(path):
    root, _ = parse_fbx.parse(str(path))
    settings = next(e for e in root.elems if e.id == b"GlobalSettings")
    props = {p.props[0]: p.props[-1] for block in settings.elems for p in block.elems}
    assert props[b"UnitScaleFactor"] == 1, path
    for axis, index, sign in ((b"UpAxis", 2, 1), (b"FrontAxis", 1, 1), (b"CoordAxis", 0, -1)):
        assert (props[axis], props[axis + b"Sign"]) == (index, sign), path


def check_palette():
    palette = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
    assert set(palette) == set(COLORS)
    for mat, look in palette.items():
        assert look["color"] == list(bytes.fromhex(COLORS[mat])), mat
        assert look["material"] in {"SmoothPlastic", "Glass", "Metal", "Wood", "WoodPlanks", "Neon"}
        assert 0 <= look.get("transparency", 0) <= 1
    assert palette["Glow"]["material"] == "Neon"
    return palette


def surfaces(meshes, source, vertices):
    # Compare every oriented triangle and its material, including disconnected islands.
    result = Counter()
    for key, obj in meshes.items():
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        if source:
            assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
            assert bm.calc_volume(signed=True) > 0
            bmesh.ops.triangulate(bm, faces=bm.faces)
        else:
            assert len(obj.data.materials) == 1 and bm.faces
            assert key.split("_")[1] == obj.data.materials[0].name, key
        for face in bm.faces:
            assert len(face.verts) == 3
            mat = obj.data.materials[face.material_index].name
            label = f"{key}_{mat}" if source else key
            points = []
            for v in face.verts:
                # Snap import noise to source vertices before comparing triangle winding.
                co, _, distance = vertices.find(obj.matrix_world @ v.co)
                assert distance < 1e-5, key
                points.append(tuple(co))
            result[label, min(tuple(points[i:] + points[:i]) for i in range(3))] += 1
        bm.free()
    return result


def inspect(name, source, vertices):
    meshes = {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}
    slots = set(MOUNTS) if name in ("WoodenPlane", "JetPlane", *FLEET) else {name.removeprefix("Jet")}
    assert {key.split("_")[0] for key in meshes} == slots
    if "Hull" in slots:
        hull = bpy.data.objects["Hull"]
        for slot, pos in MOUNTS.items():
            obj = bpy.data.objects["Attach_" + slot]
            assert obj.parent == hull and obj.type == "EMPTY"
            assert (obj.matrix_world.translation - Vector(pos)).length < 0.001, (name, slot, obj.matrix_world)
    for obj in meshes.values():
        assert obj.matrix_world.translation.length < 1e-5, obj.name
        if source:
            assert obj.matrix_world.is_identity
    return surfaces(meshes, source, vertices)


def bounds(coords):
    return tuple(max(a) - min(a) for a in zip(*coords, strict=True))


def check_fits(hardware):
    reference = hardware["JetPlane"]
    # Check every hull/slot pair directly. Internal root overlap is deliberate.
    for name in FLEET:
        for slot, (size, tree, _) in hardware[name].items():
            assert all(x <= 1.5 * limit + 0.001 for x, limit in zip(size, reference[slot][0], strict=True)), (
                name,
                slot,
                size,
                reference[slot][0],
            )
            if slot != "Hull":
                for other, part in hardware.items():
                    assert tree.overlap(part["Hull"][1]), (name, slot, "misses", other)
    for slot in MOUNTS:
        assert len({hardware[name][slot][2] for name in FLEET}) == len(FLEET), slot
    print(
        "CHECK", len(FLEET) * 4 * len(hardware), "hull/slot contacts and individual size limits", flush=True
    )


def check():
    assert bpy.app.background
    palette = check_palette()
    used = set()
    player = {}
    hardware = {}
    for name in NAMES:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        assemble(name)
        generated = geometry()
        bpy.ops.wm.open_mainfile(filepath=str(ROOT / (name + ".blend")))
        assert geometry() == generated, name
        coords = sorted({v for points, _, _ in generated.values() for v in points})
        vertices = KDTree(len(coords))
        for i, co in enumerate(coords):
            vertices.insert(co, i)
        vertices.balance()
        source = inspect(name, True, vertices)
        if name in ("JetPlane", "WoodenPlane", *FLEET):
            hardware[name] = {
                slot: (bounds(points), BVHTree.FromPolygons(points, [f for f, _ in faces]), points)
                for slot, (points, faces, _) in generated.items()
            }
        bpy.ops.wm.read_factory_settings(use_empty=True)
        path = ROOT / (name + ".fbx")
        check_axes(path)
        bpy.ops.wm.fbx_import(filepath=str(path))
        imported = inspect(name, False, vertices)
        assert imported == source, name
        labels = {key for key, _ in imported}
        counts = Counter()
        for (key, _), n in imported.items():
            slot, mat = key.split("_")
            used.add(mat)
            assert mat in palette
            counts[slot] += n
        for slot in counts:
            for mat in ("Paint", "Glow"):
                assert (f"{slot}_{mat}" in labels) == (name.startswith("Jet") or name in FLEET)
        if name in FLEET:
            assert max(counts.values()) <= 1500 and sum(counts.values()) <= 4000
        assert sum(counts.values()) < 5000
        if name in ("WoodenPlane", "JetPlane"):
            player[name] = source
        elif name.startswith("Jet"):
            prefix = name.removeprefix("Jet") + "_"
            assert source == {k: v for k, v in player["JetPlane"].items() if k[0].startswith(prefix)}
        assert (ROOT / "previews" / (name + ".png")).read_bytes()[:8] == b"\x89PNG\r\n\x1a\n"
        print("VERIFIED", name, len(labels), "meshes,", sum(counts.values()), "triangles", flush=True)
    check_fits(hardware)
    print("Materials covered:", len(used & palette.keys()), "of", len(used))
    maximum = sum(
        max(sum(n for (k, _), n in p.items() if k.startswith(slot + "_")) for p in player.values())
        for slot in MOUNTS
    )
    assert maximum < 5000
    print("Worst case across all 32 builds:", maximum)


if __name__ == "__main__":
    check()
