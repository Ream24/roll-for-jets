"""Run headless in Blender. Inspect the on-disk files, including actual FBX round trips."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from forge import (
    MODELS,
    ROOT,
    VFX,
    TIERS,
    bpy,
    bmesh,
    np,
    plane,
    read,
    tree,
    xyz,
    objects,
    surface,
    base_key,
    imported,
    landmarks,
)
from verify import check_axes
from motion import MOVES, TRACKS, bind
from io_scene_fbx import parse_fbx

palette = read(MODELS / "materials.json")
minimum = 999
max_mesh = 0
count = 0


def clean(value):
    if isinstance(value, dict):
        for k, v in value.items():
            assert not any(
                w in k.lower() for w in ["texture", "image", "sprite", "flipbook", "emitter", "decal"]
            ), k
            clean(v)
    elif isinstance(value, list):
        for item in value:
            clean(item)
    elif isinstance(value, str):
        assert not value.lower().endswith(
            (".png", ".jpg", ".webp", ".dds", ".tga", ".jpeg", ".bmp", ".exr")
        ), value


def solid(o):
    global minimum, max_mesh
    name = o.name
    key = name.split("_", 1)[1]
    assert len(o.data.materials) == 1 and o.data.materials[0].name == key, name
    spec = palette[base_key(key)]
    clean(spec)
    assert spec["material"] in {"Neon", "Glass", "ForceField", "SmoothPlastic", "Metal"}
    assert not o.data.uv_layers and not o.modifiers and not o.constraints, name
    mat = o.data.materials[0]
    if mat.node_tree:
        assert all(n.type in {"OUTPUT_MATERIAL", "BSDF_PRINCIPLED"} for n in mat.node_tree.nodes), name
    assert o.matrix_world.translation.length < 1e-5
    pts, faces = surface(o)
    assert np.isfinite(pts).all() and np.min(np.ptp(pts, 0)) >= 0.15 - 1e-5, (name, np.ptp(pts, 0))
    minimum = min(minimum, np.ptp(pts, 0).min())
    assert 0 < len(faces) <= 10000 and all(len(f) == 3 for f in faces), name
    max_mesh = max(max_mesh, len(faces))
    if "Left" in name:
        assert pts[:, 0].max() < 0, name
    if "Right" in name:
        assert pts[:, 0].min() > 0, name
    bm = bmesh.new()
    bm.from_mesh(o.data)
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges), name
    assert all(v.is_manifold for v in bm.verts) and all(f.calc_area() > 1e-9 for f in bm.faces), name
    remaining = set(bm.faces)
    while remaining:
        todo = [remaining.pop()]
        volume = 0
        coords = []
        while todo:
            f = todo.pop()
            a, b, c = [v.co for v in f.verts]
            volume += a.dot(b.cross(c)) / 6
            coords.extend((tuple(a), tuple(b), tuple(c)))
            for edge in f.edges:
                for fac in edge.link_faces:
                    if fac in remaining:
                        remaining.remove(fac)
                        todo.append(fac)
        assert volume > 1e-7 and np.ptp(coords, 0).min() >= 0.14998, (name, volume, np.ptp(coords, 0))
    bm.free()
    return pts, faces


def asset(path, refs):
    global count
    bpy.ops.wm.open_mainfile(filepath=str(path.with_suffix(".blend")), use_scripts=False, load_ui=False)
    assert not any(im.filepath or im.packed_file for im in bpy.data.images), path
    assert not bpy.data.textures and not bpy.data.libraries
    source = {o.name: solid(o) for o in objects() if not o.name.startswith("Guide.")}
    expected = {("Ref_" + k if not k.startswith("Attach_") else k): p for k, p in refs.items()}

    def check_refs():
        for k, p in expected.items():
            o = bpy.data.objects[k]
            assert (
                o.type == "EMPTY" and np.linalg.norm(np.array(xyz(o.matrix_world.translation)) - p) < 0.0002
            ), (k, p)

    check_refs()
    file = path.with_suffix(".fbx")
    check_axes(file)
    root, _ = parse_fbx.parse(str(file))

    def inspect(node):
        assert node.id not in {b"Texture", b"Video", b"LayeredTexture", b"Content", b"LayerElementUV"}, (
            node.id
        )
        for child in node.elems:
            inspect(child)

    inspect(root)
    imported(path)
    check_refs()
    actual = {o.name: solid(o) for o in objects()}
    assert actual.keys() == source.keys() and actual, path
    for name, (p, f) in actual.items():
        q, g = source[name]
        assert np.allclose(p, q, atol=0.00002) and f == g, (path, name)
    count += len(actual)
    return actual


def triangles(data):
    return sum(len(f) for p, f in data.values())


def moving(tracks):
    return sum(
        any(r["type"] in MOVES | {"speedStretch", "flicker"} for r, _, _ in entries)
        for entries in tracks.values()
    )


def check():
    planes = {t: imported(plane(t)) for t in TIERS}
    fixed = {
        t: {
            s: tree({k: v for k, v in data.items() if k.startswith(s + "_")})
            for s in ("Hull", "Wings", "Engine", "Weapon", "FuelTank")
        }
        for t, data in planes.items()
    }
    limit = 1.5 * np.ptp(np.concatenate([p for p, f in imported(MODELS / "JetEngine").values()]), 0)
    meta = read(MODELS / "boosts.json")
    clean(meta)
    clean(TRACKS)
    assert meta.keys() == planes.keys()
    totals = {}
    contacts = 0
    for i, (t, data) in enumerate(planes.items()):
        refs = landmarks(data)
        from boost import STATIONS

        assert meta[t]["mounts"] == STATIONS
        for side, p in STATIONS.items():
            refs["Attach_Boost" + side] = p
        for j, n in enumerate(meta[t]["nozzles"]):
            assert n["name"] == f"Ref_BoostNozzle{j + 1:02}" and n["direction"] == [0, 0, 1]
            refs[n["name"][4:]] = n["position"]
        boost = asset(MODELS / ("Boost_" + t), refs)
        assert all(k.startswith("Boost_") for k in boost)
        tracks = bind(t, data.keys() | boost.keys()) if t in TRACKS else {}
        if i >= 5:
            assert moving({k: v for k, v in tracks.items() if k.startswith("Boost_")})
        assert triangles(boost) <= (2500 if i < 6 else 5000)
        pods = []
        for sign in (-1, 1):
            pod = {k: v for k, v in boost.items() if np.all(sign * v[0][:, 0] > 0)}
            pts = np.concatenate([p for p, f in pod.values()])
            assert (np.ptp(pts, 0) <= limit + 0.001).all(), (t, np.ptp(pts, 0), limit)
            assert np.min(sign * pts[:, 0]) > 2.65 and pts[:, 1].max() < 0
            pods.append(tree(pod))
        assert sum(len(v[1]) for v in boost.values() if abs(v[0][:, 0].mean()) > 2.65) == triangles(boost)
        model = tree(boost)
        for n in meta[t]["nozzles"]:
            assert model.find_nearest(n["position"])[3] < 0.001, n
        for other, slots in fixed.items():
            for pod in pods:
                assert pod.overlap(slots["Wings"]), (t, other, "miss")
                contacts += 1
            for slot in ("Hull", "FuelTank", "Weapon", "Engine"):
                assert not model.overlap(slots[slot]), (t, other, slot)
            p = landmarks_cache[other]["EngineNozzle"]
            assert model.find_nearest(p)[3] > 0.36, (t, other, p)
        totals[t] = [triangles(data) + triangles(boost), moving(tracks)]
        print("PASS", t, "boost", triangles(boost), "tri | aircraft total", *totals[t], flush=True)
    assert contacts == 338
    print(
        "PASS 338/338 underwing contacts across 169 builds | hull, tanks, weapons and engine clear | per-pod JetEngine x1.5",
        flush=True,
    )
    check_auras(planes, totals)
    assert all(n <= 30000 and m <= 80 for n, m in totals.values())
    print(
        f"PASS {count} meshes × source + FBX | min side {minimum:.3f} | peak {max_mesh} tri | 0 non-manifold, flat, texture/image, palette or track errors",
        flush=True,
    )


def check_auras(planes, totals):
    from aura import ANCHORS

    kits = read(VFX / "auras.json")
    clean(kits)
    assert kits.keys() == planes.keys()
    mixed = {
        t: (
            tree({k: v for k, v in data.items() if k.startswith("Hull_")}),
            tree({k: v for k, v in data.items() if k.startswith("Wings_")}),
        )
        for t, data in planes.items()
    }
    for t, meta in kits.items():
        refs = landmarks_cache[t]
        data = asset(ROOT / "auras" / ("Aura_" + t), refs)
        tracks = bind(t, data, meta["tracks"])
        assert data.keys() == tracks.keys()
        model = tree(data)
        for k in ANCHORS:
            assert model.find_nearest(refs[k])[3] < 0.41, (t, k)
        for donor, (body, wings) in mixed.items():
            assert model.overlap(body) and model.overlap(wings), (t, donor)
        # Each moving blade is pinned outside the cockpit envelope. Check a
        # conservative box around every triangle, including the full rock arc.
        for name, (p, f) in data.items():
            poses = [p]
            for r, _, _ in tracks[name]:
                if r["type"] == "rock":
                    assert r["axis"] == [1, 0, 0]
                    d = np.linalg.norm(p - np.array(r["pivot"]), axis=1) * r["amplitude"]
                    poses.extend([p + d[:, None] * [0, 1, 1], p - d[:, None] * [0, 1, 1]])
            lo = np.min(poses, 0)[f].min(1)
            hi = np.max(poses, 0)[f].max(1)
            assert not np.any(
                (lo[:, 2] < -8) & ((np.maximum(0, np.maximum(lo[:, :2], -hi[:, :2])) ** 2).sum(1) < 16)
            ), (t, name, "corridor")
            assert not np.any(((lo < [1.09, 2.4, 0.51]) & (hi > [-1.09, -0.12, -4.24])).all(1)), (
                t,
                name,
                "canopy",
            )
        totals[t][0] += triangles(data)
        totals[t][1] += moving(tracks)
        print("PASS", t, "aura", triangles(data), "tri | combined tri/moving", *totals[t], flush=True)
    print(
        "PASS 169 aura × hull and 169 aura × wing contacts / six anchors each / corridor and cockpit clear / zero emitters",
        flush=True,
    )


if __name__ == "__main__":
    landmarks_cache = {t: landmarks(imported(plane(t))) for t in TIERS}
    check()
