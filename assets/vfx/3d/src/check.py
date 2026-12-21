"""Run headless in Blender. Inspect the on-disk files, including actual FBX round trips."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import itertools

from forge import (
    MODELS,
    TIERS,
    VFX,
    base_key,
    bmesh,
    bpy,
    imported,
    landmarks,
    np,
    objects,
    plane,
    read,
    surface,
    tree,
    xyz,
)
from io_scene_fbx import parse_fbx
from motion import MOVES, TRACKS, bind
from verify import check_axes

palette = read(MODELS / "materials.json")
minimum = 999
max_mesh = 0
count = 0


def clean(value):
    if isinstance(value, dict):
        for k, v in value.items():
            assert not any(
                w in k.lower()
                for w in ["texture", "image", "sprite", "flipbook", "emitter", "decal"]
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
        assert all(n.type in {"OUTPUT_MATERIAL", "BSDF_PRINCIPLED"} for n in mat.node_tree.nodes), (
            name
        )
    assert o.matrix_world.translation.length < 1e-5
    pts, faces = surface(o)
    assert np.isfinite(pts).all() and np.min(np.ptp(pts, 0)) >= 0.15 - 1e-5, (
        name,
        np.ptp(pts, 0),
    )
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
    assert all(v.is_manifold for v in bm.verts) and all(f.calc_area() > 1e-9 for f in bm.faces), (
        name
    )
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
        assert volume > 1e-7 and np.ptp(coords, 0).min() >= 0.14998, (
            name,
            volume,
            np.ptp(coords, 0),
        )
    bm.free()
    return pts, faces


def asset(path, refs):
    global count
    bpy.ops.wm.open_mainfile(
        filepath=str(path.with_suffix(".blend")), use_scripts=False, load_ui=False
    )
    assert not any(im.filepath or im.packed_file for im in bpy.data.images), path
    assert not bpy.data.textures and not bpy.data.libraries
    source = {o.name: solid(o) for o in objects() if not o.name.startswith("Guide.")}
    expected = {("Ref_" + k if not k.startswith("Attach_") else k): p for k, p in refs.items()}

    def check_refs():
        for k, p in expected.items():
            o = bpy.data.objects[k]
            assert (
                o.type == "EMPTY"
                and np.linalg.norm(np.array(xyz(o.matrix_world.translation)) - p) < 0.0002
            ), (k, p)

    check_refs()
    file = path.with_suffix(".fbx")
    check_axes(file)
    root, _ = parse_fbx.parse(str(file))

    def inspect(node):
        assert node.id not in {
            b"Texture",
            b"Video",
            b"LayeredTexture",
            b"Content",
            b"LayerElementUV",
        }, node.id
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
    starter = tree({k: v for k, v in imported(plane("Wooden")).items() if k.startswith("Wings_")})
    contacts = 0
    for i, (t, data) in enumerate(planes.items()):
        refs = landmarks(data)
        from boost import STATIONS

        assert meta[t]["mounts"] == STATIONS
        for side, p in STATIONS.items():
            refs["Attach_Boost" + side] = p
        for j, n in enumerate(meta[t]["nozzles"]):
            assert n["name"] == f"Ref_BoostNozzle{j + 1:02}" and n["direction"] == [
                0,
                0,
                1,
            ]
            refs[n["name"][4:]] = n["position"]
        boost = asset(MODELS / ("Boost_" + t), refs)
        assert all(k.startswith("Boost_") for k in boost)
        upload = imported(MODELS / "Upload/models" / ("Boost_" + t))
        assert upload.keys() == boost.keys()
        for name, (verts, faces) in upload.items():
            raw, indices = boost[name]
            assert len(faces) == len(indices)
            assert np.allclose(verts.min(0) * 100, raw.min(0), atol=1e-4), (
                name,
                verts.min(0),
                raw.min(0),
            )
            assert np.allclose(verts.max(0) * 100, raw.max(0), atol=1e-4), name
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
            casing = tree({k: v for k, v in pod.items() if k.startswith("Boost_Steel")})
            for donor, slots in fixed.items():
                assert casing.overlap(slots["Wings"]), (
                    t,
                    donor,
                    sign,
                    "casing misses wing",
                )
            assert casing.overlap(starter), (t, sign, "starter contact")
            pods.append(tree(pod))
        assert sum(len(v[1]) for v in boost.values() if abs(v[0][:, 0].mean()) > 2.65) == triangles(
            boost
        )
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
        for slot in ("Hull", "Wings", "FuelTank", "Weapon", "Engine", "Boost"):
            subset = {k: v for k, v in (data | boost).items() if k.startswith(slot + "_")}
            costs.setdefault(slot, {})[t] = np.array(
                [
                    triangles(subset),
                    moving({k: v for k, v in tracks.items() if k in subset}),
                ]
            )
        totals[t] = [triangles(data) + triangles(boost), moving(tracks)]
        print(
            "PASS",
            t,
            "boost",
            triangles(boost),
            "tri | aircraft total",
            *totals[t],
            flush=True,
        )
    assert contacts == 338
    print(
        "PASS 13 scaled FBXs | 26 starter contacts | 338/338 underwing contacts across 169 builds | hull, tanks, weapons and engine clear | per-pod JetEngine x1.5",
        flush=True,
    )
    check_auras(planes, totals)
    check_flames(planes, totals)
    check_effects(planes)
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
    premium = MODELS.parent / "premium"
    sockets = read(premium / "refs.json")
    for t, meta in kits.items():
        refs = sockets.get(t, landmarks_cache[t])
        data = asset((premium if t in sockets else VFX) / "auras" / ("Aura_" + t), refs)
        tracks = bind(t, data, meta["tracks"])
        assert data.keys() == tracks.keys()
        model = tree(data)
        for k in (
            (
                kind + side
                for kind in ("Emitter", "Crest", "Wingtip", "Crystal")
                for side in ("Left", "Right")
            )
            if t in sockets
            else ANCHORS
        ):
            assert model.find_nearest(refs[k])[3] < (0.56 if t in sockets else 0.41), (
                t,
                k,
            )
        for donor, (body, wings) in mixed.items():
            assert model.overlap(body) and model.overlap(wings), (t, donor)
        # Each moving blade is pinned outside the cockpit envelope. Check a
        # conservative box around every triangle, including the full rock arc.
        for name, (p, f) in data.items():
            poses = [p]
            for r, _, _ in tracks[name]:
                if r["type"] == "rock":
                    d = np.linalg.norm(p - np.array(r["pivot"]), axis=1) * r["amplitude"]
                    poses.extend([p + d[:, None] * [0, 1, 1], p - d[:, None] * [0, 1, 1]])
            lo = np.min(poses, 0)[f].min(1)
            hi = np.max(poses, 0)[f].max(1)
            assert not np.any(
                (lo[:, 2] < -8)
                & ((np.maximum(0, np.maximum(lo[:, :2], -hi[:, :2])) ** 2).sum(1) < 16)
            ), (t, name, "corridor")
            assert not np.any(((lo < [1.09, 2.4, 0.51]) & (hi > [-1.09, -0.12, -4.24])).all(1)), (
                t,
                name,
                "canopy",
            )
        costs.setdefault("Aura", {})[t] = np.array([triangles(data), moving(tracks)])
        totals[t][0] += triangles(data)
        totals[t][1] += moving(tracks)
        print(
            "PASS",
            t,
            "aura",
            triangles(data),
            "tri | combined tri/moving",
            *totals[t],
            flush=True,
        )
    print(
        "PASS 169 aura × hull and 169 aura × wing contacts / active anchors / corridor and cockpit clear / zero emitters",
        flush=True,
    )


def curves(item):
    for k in ("scale", "transparency", "color"):
        pairs = item[k]
        assert pairs[0][0] == 0 and pairs[-1][0] == 1
        assert all(a[0] < b[0] for a, b in itertools.pairwise(pairs))
        for _, value in pairs:
            if k == "color":
                assert len(value) == 3 and all(0 <= c <= 255 for c in value)
            elif k == "scale":
                assert value >= 0
            else:
                assert 0 <= value <= 1


def shot(spec, data):
    assert set(spec) == {"lifetime", "pieces"} and spec["lifetime"] > 0
    count = 0
    for part in spec["pieces"]:
        assert set(part) == {
            "mesh",
            "count",
            "spawn",
            "speed",
            "gravity",
            "drag",
            "spin",
            "scale",
            "transparency",
            "color",
        }
        assert part["mesh"] in data and part["mesh"].startswith("Fx_")
        assert set(part["spawn"]) == {"shape", "radius", "angle"}
        assert part["spawn"]["shape"] in {"point", "sphere", "ring", "cone"}
        assert type(part["count"]) is int and part["count"] > 0
        count += part["count"]
        curves(part)
    assert 0 < count <= 60
    return count


def check_flames(planes, totals):
    from math import ceil

    kits = read(VFX / "flames.json")
    clean(kits)
    assert set(kits) == {"Wooden", *planes}
    boosts = read(MODELS / "boosts.json")
    for t, item in kits.items():
        wooden = t == "Wooden"
        if wooden:
            starter = imported(plane(t))
            totals[t] = [triangles(starter), 0]
            refs = landmarks(starter)
        else:
            # Flame banks retain their authored local pivots. Fx3d rebases them to BoostMount.nozzles.
            original = MODELS.parents[1] / "archive/old-models/planes" / ("Plane_" + t)
            refs = (
                landmarks(imported(original))
                if original.with_suffix(".fbx").exists()
                else landmarks_cache[t].copy()
            )
            assert item["burn"]["enabled"] is False
            assert len(item["nozzles"]) == len(boosts[t]["nozzles"])
            for before, after in zip(item["nozzles"], boosts[t]["nozzles"]):
                assert before["name"] == after["name"] and before["direction"] == after["direction"]
                assert np.allclose(np.subtract(after["position"], before["position"]), [0, 1.10, 0])
            for n in item["nozzles"]:
                refs[n["name"][4:]] = n["position"]
        assert item["Ref_EngineNozzle"] == refs["EngineNozzle"]
        data = asset(VFX / "flames" / ("Flame_" + t), refs)
        active = item["engine"]["tracks"] + item.get("burn", {}).get("tracks", [])
        tracks = bind(t, data, active)
        for k, r in tracks.items():
            assert {"speedStretch", "flicker"} <= {v[0]["type"] for v in r}, k
        for j, p in enumerate(
            [refs["EngineNozzle"]] + [n["position"] for n in item.get("nozzles", [])]
        ):
            key = "Fx_Cloud01" if wooden else "Fx_FloatLight0" + str(min(2, j + 1))
            assert tree({key: data[key]}).find_nearest(p)[3] < 0.12, (t, key, p)
        trail = item["trail"]
        curves(trail)
        segment = trail["segment"]
        assert segment in data
        parts = {k: v for k, v in data.items() if k.endswith("90")}
        assert triangles(parts) <= 300
        length = np.ptp(data[segment][0][:, 2])
        assert (
            0 < trail["every"] <= length * min(v for _, v in trail["scale"]) and length <= 6.00001
        )
        live = ceil(450 * trail["life"] / trail["every"])
        shell = next(k for k in tracks if k.startswith("Fx_Veil") or wooden)
        bb = [r for r, _, _ in tracks[shell]]
        ahead = data[shell][0][:, 2].max() - item["Ref_EngineNozzle"][2]
        for r in bb:
            if r["type"] == "speedStretch":
                ahead *= r["max"]
            if r["type"] == "flicker":
                ahead *= 1 - r["scale"][2]
        assert ahead >= trail["every"], (t, ahead)
        ignitions = shot(item["ignite"], data) * len(item["nozzles"]) if not wooden else 0
        assert ignitions <= 60
        burst = {p["mesh"] for p in item.get("ignite", {}).get("pieces", [])}
        assert set(data) == set(parts) | set(tracks) | burst
        totals[t][0] += (
            sum(len(data[k][1]) for k in tracks)
            + live * triangles(parts)
            + sum(len(data[k][1]) for k in burst) * len(item.get("nozzles", []))
        )
        totals[t][1] += moving(tracks) + live * len(parts) + ignitions
        if not wooden:
            for slot, records in [("Engine", item["engine"]), ("Boost", item["burn"])]:
                group = {r["mesh"] for r in records["tracks"]}
                geoms = parts if slot == "Engine" else {k: data[k] for k in burst}
                copies = live if slot == "Engine" else len(item["nozzles"])
                costs[slot][t] += np.array(
                    [
                        sum(len(data[k][1]) for k in group) + triangles(geoms) * copies,
                        len(group) + len(geoms) * copies,
                    ]
                )
        print(
            "PASS",
            t,
            "segment",
            triangles(parts),
            "tri | 450 studs/s live",
            live,
            "| peak tri/moving",
            *totals[t],
            flush=True,
        )

    maximum = sum(np.max(list(items.values()), axis=0) for items in costs.values())
    from forge import save

    budget = {
        "limit": 80,
        "moving": {
            slot: {t: int(v[1]) for t, v in values.items()} for slot, values in costs.items()
        },
    }
    if "--write-costs" in sys.argv:
        save(VFX / "flightBudget.json", budget)
    assert read(VFX / "flightBudget.json") == budget
    print(
        "PASS mixed upper bound",
        maximum[0],
        "tri | unfiltered",
        maximum[1],
        "motions",
        "| hard cap 80",
        flush=True,
    )
    assert maximum[0] <= 30000 and maximum[1] <= 80


def check_effects(planes):
    from effects import DEST, enemy_sockets

    assert read(VFX / "enemyBlast.json") == enemy_sockets(), "enemy blast sockets drifted"

    effects = read(VFX / "effects3d.json")
    sockets = read(VFX / "muzzles.json")
    clean(effects)
    clean(sockets)
    assert sockets.keys() == planes.keys()
    required = {
        "HitSpark",
        "MuzzleFlash",
        "Explosion",
        "BombBlast",
        "CrashSmoke",
        "CoinBurst",
        "DoorSteam",
        "SpeedStreaks",
        "WingtipStream",
        "LeverSparks",
        "GoldLeverSparks",
        "PadCharge",
        "RollBeam",
        "LandBurst",
    }
    required.update("LandBurst" + t for t in planes)
    required.update("Cinematic" + t for t in list(planes)[5:])
    assert effects.keys() == required
    catalog = {}
    for t, refs in sockets.items():
        basis = {k[4:]: v for k, v in refs.items()}
        original = MODELS.parents[1] / "archive/old-models/planes" / ("Plane_" + t)
        if original.with_suffix(".fbx").exists():
            legacy = landmarks(imported(original))
            for key in list(basis):
                if not key.startswith("Muzzle"):
                    basis[key] = legacy[key]
            active = read(MODELS.parent / "premium/refs.json")[t]
            assert all(active[k[4:]] == v for k, v in refs.items())
        data = asset(DEST / ("Weapon_" + t), basis)
        for side in ("Left", "Right"):
            p = refs["Ref_Muzzle" + side]
            weapon = tree({k: v for k, v in planes[t].items() if k.startswith("Weapon_")})
            assert weapon.find_nearest(p)[3] < 0.0002, (t, p)
        assert tree(data).find_nearest(refs["Ref_Muzzle"])[3] < 0.12
        for k in ("MuzzleFlash", "WingtipStream"):
            assert shot(effects[k], data) * 2 <= 60
        catalog.update(data)
    for path in sorted(DEST.glob("*.fbx")):
        if path.stem.startswith("Weapon_"):
            continue
        refs = (
            {"Pad": [0, 0, 0], "Rise": [0, 4.4, 0]}
            if path.stem.startswith(("Pad", "Cinematic"))
            else {}
        )
        data = asset(path, refs)
        assert not catalog.keys() & data.keys(), path
        catalog.update(data)
    counts = {k: shot(v, catalog) for k, v in effects.items()}
    # JetBlast adds two wing skins and a turbine, each with a hot face and tail.
    counts["Explosion"] += 3 * 3
    assert counts["Explosion"] <= 60
    assert counts["DoorSteam"] * 7 <= 60
    assert catalog.keys() == {p["mesh"] for e in effects.values() for p in e["pieces"]}
    print(
        "PASS",
        len(effects),
        "effects | 26 muzzle contacts | 13 tier bursts | 8 pad cinematics | peak live",
        max(max(counts.values()), 7 * counts["DoorSteam"]),
        flush=True,
    )


costs = {}
if __name__ == "__main__":
    landmarks_cache = {t: landmarks(imported(plane(t))) for t in TIERS}
    check()
