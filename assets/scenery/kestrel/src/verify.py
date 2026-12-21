"""Re-import both FBXs and compare names, palette coverage and scale."""

import bpy, json, math, re
from pathlib import Path
from collections import Counter
import numpy as np

root = Path(__file__).resolve().parents[1]


def read(name):
    return json.loads((root / (name + ".json")).read_text())


layout = read("layout")
motion = read("motion")
takeoff = read("takeoff")


def load(p):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(p / "Kestrel_Kits.fbx"))
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


kits = load(root)
assert set(o.name for o in kits) == set(layout["kits"])
expected = set()
for o in kits:
    for m in set(o.data.materials[f.material_index].name for f in o.data.polygons):
        expected.add((o.name, m))
pieces = load(root / "Upload/kestrel")
actual = set()
widest = 0
largest = 0
for o in pieces:
    key, mat, *chunks = o.name.split("__")
    assert len(o.data.materials) == 1 and o.data.materials[0].name == mat, (
        o.name,
        o.data.materials[0].name,
    )
    assert not chunks or re.fullmatch("c[0-9]+", chunks[0]), o.name
    actual.add((key, mat))
    widest = max(widest, max(o.dimensions) * 100)
    largest = max(largest, len(o.data.loop_triangles))
print("missing", sorted(expected - actual)[:5], "extra", sorted(actual - expected)[:5])
print("max studs", widest, "max triangles", largest)
assert expected == actual and widest < 2048 and largest < 20000
byname = Counter(o.name.split("__")[0] for o in pieces)
assert len(pieces) == len(set(o.name for o in pieces))
assert len(takeoff["samples"]) == 301
d = np.array(takeoff["samples"])
assert np.isfinite(d).all() and np.allclose(d[-1, :3], [0, 60, 0])
for i in [3, 15]:
    assert np.allclose(
        np.linalg.det(d[:, i : i + 9].reshape(-1, 3, 3)), 1, atol=0.00001
    )
for track in motion["tracks"]:
    row = layout["instances"][track["row"] - 1]
    poses = np.array(track["poses"])
    assert row[-1] == 0 and len(poses) == 601 and np.allclose(poses[0, :3], row[2:5])
    assert np.allclose(np.linalg.det(poses[:, 3:].reshape(-1, 3, 3)), 1, atol=0.00001)
    assert np.max(np.linalg.norm(np.diff(poses[:, :3], axis=0), axis=1)) < 10
    assert np.max(np.linalg.norm(np.diff(poses[:, 3:], axis=0), axis=1)) < 0.8
skip = set(read("mobile")["skipRowsOneBased"])
lite = [r for i, r in enumerate(layout["instances"], 1) if i not in skip]
lines = [
    f"Optional mobile selection {sum(layout['kits'][r[0]]['triangles'] for r in lite)} triangles, {sum(byname[r[0]] for r in lite)} material placements",
    "PASS Blender FBX reimport and palette coverage",
    f"{len(kits)} unique kits, {len(layout['instances'])} instances, {len(pieces)} material pieces",
    f"Widest piece {widest:.2f} studs, largest {largest} triangles",
    f"Full-detail scene {layout['triangles']} triangles, {sum(byname[r[0]] for r in layout['instances'])} material placements before culling",
    f"PASS {len(motion['tracks'])} rigid tracks, 601 poses each at 30 Hz, valid rotation matrices and layout origins",
    "PASS launch 301 samples at 60 Hz, camera and jet rotations, handoff (0,60,0)",
    f"Meadow exclusions {len(read('replace')['skipRowsOneBased'])} using original one-based rows",
]
print("\n".join(lines))
(root / "checks.txt").write_text(
    "\n".join(lines) + "\n" + (root / "clearance.txt").read_text()
)
