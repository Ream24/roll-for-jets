"""Validate the saved Blender assets and both sides of the FBX round trip."""

from pathlib import Path
import bpy, bmesh, json, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent.resolve()))
from airframes import ROOT, load, TIERS, surface
from geometry import SPEC

manifest = json.loads((ROOT / "kits.json").read_text())
seats = json.loads((ROOT / "seats.json").read_text())
report = []


def passed(msg):
    report.append("PASS " + msg)
    print(report[-1], flush=True)


def read(name, fbx):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if fbx:
        bpy.ops.import_scene.fbx(filepath=str(ROOT / (name + ".fbx")))
    else:
        bpy.ops.wm.open_mainfile(filepath=str(ROOT / (name + ".blend")))
    bpy.context.view_layer.update()
    sc = bpy.context.scene
    muzzle = SPEC[name][-1]
    expected = {"Ref_Forward": (0, -1, 0)}
    if muzzle:
        expected["Ref_Mount"] = (0, 0, 0)
        expected["Ref_Muzzle"] = (0, muzzle[2], muzzle[1])
    else:
        expected["Ref_Orbit"] = (0, 0, 0)
    if name == "Drone":
        expected["Ref_Dock"] = (0, 0, -0.9)
    for k, v in expected.items():
        assert (sc.objects[k].matrix_world.translation - Vector(v)).length < 1e-5, (
            name,
            k,
        )
    pieces = {}
    for o in sc.objects:
        if o.type != "MESH":
            continue
        assert o.matrix_world.translation.length < 1e-6, o.name
        assert len(o.data.materials) == 1
        assert not any(
            n.type == "TEX_IMAGE" for n in o.data.materials[0].node_tree.nodes
        )
        bm = bmesh.new()
        bm.from_mesh(o.data)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges), o.name
        assert (
            bm.calc_volume(signed=True) > 0
            and min(f.calc_area() for f in bm.faces) > 1e-7
        ), o.name
        bm.free()
        vertices = np.array([o.matrix_world @ v.co for v in o.data.vertices])
        assert min(np.ptp(vertices, axis=0)) > 0.03
        assert all(len(p.vertices) == 3 for p in o.data.polygons)
        assert len(o.data.polygons) == manifest[name]["pieces"][o.name]["triangles"]
        pieces[o.name] = vertices[[tuple(f.vertices) for f in o.data.polygons]]
    assert set(pieces) == set(manifest[name]["pieces"])
    for s in ("_Paint", "_Glow"):
        assert any(k.endswith(s) for k in pieces)
    return pieces


def bvh(tris):
    return BVHTree.FromPolygons(
        tris.reshape(-1, 3).tolist(),
        np.arange(tris.size // 3).reshape(-1, 3).tolist(),
        all_triangles=True,
    )


finishes = json.loads((ROOT / "finishes.json").read_text())
assert len(finishes) == 79 and finishes["Autocannon_Wooden"]["name"] == "Slingshot"
for tier in TIERS:
    assert len({finishes[name + "_" + tier]["tint"] for name in list(SPEC)[:6]}) == 1
passed("78 named finishes and the Slingshot starter mapped to the six mounted kits")


def attached(tris, name):
    tree = bvh(tris)
    roots = list(range(len(tris)))

    def root(i):
        while i != roots[i]:
            roots[i] = roots[roots[i]]
            i = roots[i]
        return i

    seen = {}
    for i, face in enumerate(tris):
        for v in face:
            j = seen.setdefault(tuple(v), i)
            roots[root(j)] = root(i)
    for i, j in tree.overlap(tree):
        roots[root(i)] = root(j)
    ids = np.array([root(i) for i in range(len(tris))])
    assert len(set(ids)) == 1, (name, "unattached details")


library = {}
for name in SPEC:
    artist = read(name, False)
    data = read(name, True)
    for key in artist:
        assert np.allclose(data[key], artist[key], atol=0.00002), (
            key,
            artist[key][0],
            data[key][0],
        )
    alltris = np.concatenate(list(data.values()))
    library[name] = alltris
    attached(alltris, name)
    verts = alltris.reshape(-1, 3)
    if name != "FreeDrone":
        assert abs(max(verts[:, 2])) < 0.0001
    w, d, h = np.ptp(verts, axis=0)
    assert w <= 2.51 and d <= 4.51 and h <= 1.601
    passed(
        f"{name} | {len(data)} meshes | {len(alltris)} tris | {w:.3f} x {h:.3f} x {d:.3f} studs | root, facing, references, solid connected pieces, names and FBX"
    )
    if name == "Drone":
        docked = data
    if name == "FreeDrone":
        for key in data:
            assert np.allclose(
                data[key] + [0, 0, -0.9],
                docked[key.replace("FreeDrone_", "Drone_Flyer_")],
                atol=0.00002,
            )
        passed("Docked and standalone drone match at (0, -0.9, 0)")
from boosts import boost

outboard = json.loads((ROOT / "outboard.json").read_text())
boosts = {}
for t in TIERS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kit = boost(t)
    boosts[t] = surface(kit, {o.name.split("_")[0] for o in kit})
count = 0
withboost = 0
clashes = []
bad = []
for t in TIERS:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = load(t)
    shape = surface(obs, ["Wings", "Hull", "Engine", "FuelTank"])
    for side in (-1, 1):
        x, h, y = outboard[t]["offset"]
        for k, tri in library.items():
            if k == "FreeDrone":
                continue
            local = bvh(tri + [side * x, y, h])
            hits = local.overlap(shape)
            if not hits or any(tri[i, :, 2].max() < -0.16 for i, _ in hits):
                bad.append((t, side, k, "outboard"))
            for tier, boostbody in boosts.items():
                if local.overlap(boostbody):
                    clashes.append((t, side, k, tier))
                withboost += 1
    for mount, row in seats[t].items():
        x, h, y = row["offset"]
        for k, tri in library.items():
            if k == "FreeDrone":
                continue
            local = bvh(tri + [-x, y, h])
            if mount == "Belly":
                for tier, boostbody in boosts.items():
                    if local.overlap(boostbody):
                        clashes.append((t, mount, k, tier))
                    withboost += 1
            hits = local.overlap(shape)
            if not hits:
                bad.append([t, mount, k, "no contact"])
            elif any(tri[i, :, 2].max() < -0.16 for i, _ in hits):
                bad.append([t, mount, k, "body"])
            count += 1
print("CLASHES", clashes[:12], flush=True)
assert not bad, bad
assert not clashes, clashes[:10]
passed(
    f"{withboost} static support and boost checks across all 13 paired boost kits at outboard wing and belly positions, no intersecting surfaces"
)
passed(
    f"{count} support placements on {len(TIERS)} matching airframes (no boosts) at seats.json offsets. Contact required, triangles wholly below the top 0.16 stud band must clear the airframe."
)
(ROOT / "checks.txt").write_text("\n".join(report) + "\n")
