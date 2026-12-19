"""Run in Blender background mode. Validate source and reimported game assets."""

import sys
import tempfile
from pathlib import Path

import bmesh
import bpy
import numpy as np
from io_scene_fbx import parse_fbx
from mathutils.kdtree import KDTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import ROOT, effects
from flipbooks import frame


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


def source(spec):
    name = spec.name
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / "source" / (name + ".blend")))
    scene = bpy.context.scene
    assert (scene.frame_start, scene.frame_end) == (1, 16)
    assert scene.camera.data.ortho_scale == 2
    assert abs(scene.render.fps / scene.render.fps_base - spec.fps) < 0.001
    assert scene["Playback"] == ("Loop" if spec.loop else "OneShot")
    nodes = scene.objects[name + " Sprite"].active_material.node_tree.nodes
    image = nodes["White flipbook"].image
    assert (
        image.packed_file and image.packed_file.data == (ROOT / "flipbooks" / (name + ".png")).read_bytes()
    ), name
    for i in range(16):
        scene.frame_set(i + 1)
        offset = nodes["4 x 4 frame"].inputs[2].default_value
        assert tuple(offset) == ((i % 4) * 0.25, (3 - i // 4) * 0.25, 0), (name, i, tuple(offset))


def check_render(spec, expected):
    """Test the packed material and camera, allowing subpixel filtering."""
    scene = bpy.context.scene
    scene.frame_set(spec.sample + 1)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "sprite.png"
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(str(path), check_existing=False)
        pixels = np.empty(expected.size * 4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        rendered = pixels.reshape(*expected.shape, 4)[::-1, :, 3]
        similarity = np.corrcoef(rendered.ravel(), expected.ravel())[0, 1]
        assert similarity > 0.9, (spec.name, similarity)
        print("CHECK", spec.name, "render", round(similarity, 3), flush=True)


def texture(spec):
    name = spec.name
    image = bpy.data.images.load(str(ROOT / "flipbooks" / (name + ".png")), check_existing=False)
    w, h = image.size
    assert w == h == spec.edge and w in (512, 1024) and image.channels == 4
    pixels = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(pixels)
    rgba = pixels.reshape(h, w, 4)[::-1]
    assert np.min(rgba[rgba[:, :, 3] > 0, :3]) > 0.98, name
    size = w // 4
    tiles = rgba[:, :, 3].reshape(4, size, 4, size).transpose(0, 2, 1, 3).reshape(16, size, size)
    assert len({tile.tobytes() for tile in tiles}) == 16, name
    for i, tile in enumerate(tiles):
        assert np.max(abs(tile - frame(spec.mask, i, size, spec.loop))) <= 1 / 255, (name, i)
        assert not tile[:4].any() and not tile[-4:].any()
        assert not tile[:, :4].any() and not tile[:, -4:].any()
        if i < 15 or spec.loop:
            assert tile.max() > 0.005, (name, i)
    if spec.loop:
        assert np.max(abs(tiles[0] - frame(spec.mask, 16, size, True))) < 1 / 255, name
    else:
        assert not tiles[-1].any()
    if name == "SpeedLines":
        assert not tiles[:, size * 3 // 8 : size * 5 // 8, size * 3 // 8 : size * 5 // 8].any()
    if "--render" in sys.argv:
        check_render(spec, tiles[spec.sample])
    return w


if __name__ == "__main__":
    assert bpy.app.background
    specs = effects()
    assert len({s.name for s in specs}) == 14
    for spec in specs:
        source(spec)
        width = texture(spec)
        count = mesh(spec.name) if isinstance(spec.mask, int) else 0
        print(f"VERIFIED {spec.name}: {count} triangles, {width}x{width} RGBA, 16 frames", flush=True)
    image = bpy.data.images.load(str(ROOT / "preview.png"))
    assert image.size[0] == 1568 and image.size[1] == 448
