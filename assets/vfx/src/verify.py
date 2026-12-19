"""Run in Blender background mode. Validate source and reimported game assets."""

import json
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from io_scene_fbx import parse_fbx
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import ROOT, atlas, effects, sprite
from PIL import Image


def geometry(name):
    obj = bpy.context.scene.objects[name]
    assert obj.type == "MESH" and obj.name == name
    assert obj.matrix_world.translation.length < 1e-5
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges), name
    assert all(len(f.verts) == 3 and f.calc_area() > 1e-9 for f in bm.faces), name
    assert bm.calc_volume(signed=True) > 0
    bm.free()
    coords = [obj.matrix_world @ v.co for v in obj.data.vertices]
    assert len(obj.data.polygons) < 1200
    if name == "EngineTrail":
        assert abs(min(p.y for p in coords)) < 1e-5 and abs(max(p.y for p in coords) - 4) < 1e-5
    return coords, [tuple(f.vertices) for f in obj.data.polygons]


def triangles(faces):
    # Allow cyclic reindexing but never reversed winding.
    return sorted(min(f, f[1:] + f[:1], f[2:] + f[:2]) for f in faces)


def mesh(name):
    points, faces = geometry(name)
    tree = KDTree(len(points))
    for i, point in enumerate(points):
        tree.insert(point, i)
    tree.balance()
    path = ROOT / "meshes" / (name + ".fbx")
    root, _ = parse_fbx.parse(str(path))
    settings = next(e for e in root.elems if e.id == b"GlobalSettings")
    props = {p.props[0]: p.props[-1] for block in settings.elems for p in block.elems}
    assert props[b"UnitScaleFactor"] == 1
    for axis, index, sign in ((b"UpAxis", 2, 1), (b"FrontAxis", 1, 1), (b"CoordAxis", 0, -1)):
        assert (props[axis], props[axis + b"Sign"]) == (index, sign)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(path))
    imported, polygons = geometry(name)
    mapping = []
    for p in imported:
        _, index, error = tree.find(p)
        assert error < 1e-5, (name, p, error)
        mapping.append(index)
    assert triangles(faces) == triangles([tuple(mapping[i] for i in f) for f in polygons]), name
    return len(faces)


def source(name, spec):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "source" / (name + ".blend")))
    scene = bpy.context.scene
    assert (scene.frame_start, scene.frame_end) == (1, 16)
    assert scene.camera.data.ortho_scale == 2
    assert abs(scene.render.fps / scene.render.fps_base - (spec["fps"] or 16)) < 0.001
    assert scene["Playback"] == ("Loop" if spec["loop"] else "OneShot")
    nodes = scene.objects[name + " Sprite"].active_material.node_tree.nodes
    image = nodes["Baked color"].image
    assert image.packed_file and image.packed_file.data == (ROOT / spec["file"]).read_bytes(), name
    assert nodes["Emission"].inputs[0].is_linked
    strip = spec["grid"] == [1, 1]
    for i in range(16):
        scene.frame_set(i + 1)
        offset = nodes["Scroll" if strip else "4 x 4 frame"].inputs[2].default_value
        expected = (-i / 16, 0, 0) if strip else ((i % 4) * 0.25, (3 - i // 4) * 0.25, 0)
        assert tuple(offset) == expected, (name, i, tuple(offset))


def texture(name, spec):
    with Image.open(ROOT / spec["file"]) as image:
        assert image.mode == "RGBA"
        assert image.size == ((512, 128) if spec["grid"] == [1, 1] else (1024, 1024))
        rgba = np.array(image)
    assert np.array_equal(rgba, np.asarray(atlas(name, spec))), name
    if spec["grid"] == [1, 1]:
        assert np.array_equal(rgba[:, 0], rgba[:, -1]), name
        assert rgba[:, :, 3].max(axis=0).min() > 200, name
        assert not rgba[[0, -1], :, 3].any()
        assert spec["scrollSpeed"] > 0 and spec["transparency"][-1] == [1, 1]
        if spec["kind"] == "engineRibbon":
            assert spec["length"] >= 40
        return
    frames = rgba.reshape(4, 256, 4, 256, 4).transpose(0, 2, 1, 3, 4).reshape(16, 256, 256, 4)
    for i, frame in enumerate(frames):
        a = frame[:, :, 3]
        assert not a[:4].any() and not a[-4:].any() and not a[:, :4].any() and not a[:, -4:].any()
        if i < 15 or spec["loop"]:
            # A one-shot can be nearly transparent on its penultimate frame.
            assert a.max() > (35 if spec["loop"] else 35 * (1 - i / 15)), (name, i)
    assert len({f.tobytes() for f in frames}) == 16, name
    if spec["loop"]:
        endpoint = np.asarray(sprite(name, spec, 16))
        error = np.abs(endpoint.astype(float) - frames[0]).mean()
        assert error < 1, (name, error)
    else:
        assert not frames[-1, :, :, 3].any(), name
    if spec["kind"] == "aura":
        assert spec["emitters"] <= 2 and spec["maxLive"] <= 40
    if spec["kind"] == "nozzle":
        assert spec["lockedToPart"] and 3 <= spec["size"] <= 8


def verify():
    assert bpy.app.background
    specs = json.loads((ROOT / "vfx.json").read_text())
    assert specs == effects() and len(specs) == 51
    for name, spec in specs.items():
        source(name, spec)
        if (ROOT / "meshes" / (name + ".fbx")).exists():
            mesh(name)
        texture(name, spec)
        print("VERIFIED", name, flush=True)
    for name in ("Flight", "Auras", "Engines", "Wingtips", "World"):
        with Image.open(ROOT / "previews" / f"{name}.gif") as img:
            assert img.n_frames == 16 and img.info["loop"] == 0
            img.seek(15)
            img.load()
    print("CHECK", len(specs), "sheets and packed scenes, five GIFs", flush=True)


if __name__ == "__main__":
    verify()
