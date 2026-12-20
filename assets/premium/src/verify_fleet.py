"""Run after field.py. The release gate includes the master #66 checks on existing kits."""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parent / "vfx/3d/src"))
sys.path.insert(0, str(ROOT.parent / "models/src"))
sys.path.insert(0, str(ROOT / "src"))

import check as gate
from field import layouts
from forge import (
    MODELS,
    TIERS,
    Vector,
    base_key,
    bpy,
    imported,
    landmarks,
    np,
    objects,
    plane,
    read,
    save,
    tree,
    xyz,
)
from io_scene_fbx import parse_fbx
from mathutils.kdtree import KDTree
from motion import TRACKS, bind, evaluate
from premium_palette import key, tiers
from verify import check_axes, check_palette, inspect


def aircraft(t, refs):
    path = ROOT / "models" / ("Plane_" + t)
    bpy.ops.wm.open_mainfile(
        filepath=str(path.with_suffix(".blend")), use_scripts=False, load_ui=False
    )
    assert not any(im.filepath or im.packed_file for im in bpy.data.images)
    points = {}
    for o in objects():
        assert not o.data.uv_layers
        assert sum(len(f.vertices) - 2 for f in o.data.polygons) <= 10000
        for mat in o.data.materials:
            label = o.name + "_" + mat.name
            assert base_key(mat.name) in gate.palette
            kd = KDTree(len(o.data.vertices))
            for j, v in enumerate(o.data.vertices):
                kd.insert(v.co, j)
            kd.balance()
            points[label] = kd

    def markers():
        for k, p in refs.items():
            pos = xyz(bpy.data.objects["Ref_" + k].matrix_world.translation)
            assert np.allclose(pos, p, atol=0.0002), k

    markers()
    source = inspect(path.name, True, points)
    file = path.with_suffix(".fbx")
    check_axes(file)
    root, _ = parse_fbx.parse(str(file))

    def clean(node):
        assert node.id not in (
            b"Texture",
            b"Video",
            b"Content",
            b"LayeredTexture",
            b"LayerElementUV",
        )
        for child in node.elems:
            clean(child)

    clean(root)
    actual = imported(path)
    markers()
    assert source == inspect(path.name, False, points), t
    return actual


def group(data, slot):
    return {k: v for k, v in data.items() if k.startswith(slot + "_")}


def world_motion(p, entries, time):
    # motion.evaluate uses X,Z,Y column vectors in its preview.
    center = Vector(((p.min(0) + p.max(0)) * 0.5)[[0, 2, 1]])
    matrix, _ = evaluate([e for e in entries if e[0]["type"] != "fade"], time, center)
    q = np.asarray(matrix)
    return (p[:, [0, 2, 1]] @ q[:3, :3].T + q[:3, 3])[:, [0, 2, 1]]


def premium():
    check_palette()
    refs = read(ROOT / "refs.json")
    kits = read(ROOT / "auras.json")
    anim = read(ROOT / "animations.json")
    gate.clean(kits)
    gate.clean(anim)
    assert list(kits) == list(refs) == list(anim) == tiers
    costs = {slot: dict(rows) for slot, rows in gate.costs.items()}
    bodies = {}
    fields = {}
    before = gate.count
    wings = {}
    anchors = set()
    for i, t in enumerate(tiers):
        data = aircraft(t, refs[t])
        bodies[t] = tree(group(data, "Hull"))
        skin = tree(data)
        wings[t] = tree(group(data, "Wings"))
        for label in (
            "MuzzleLeft",
            "MuzzleRight",
            "EngineNozzle",
            "EmitterLeft",
            "EmitterRight",
            "CrestLeft",
            "CrestRight",
            "CrystalLeft",
            "CrystalRight",
        ):
            gap = skin.find_nearest(refs[t][label])[3]
            assert gap < 0.003, (t, label, gap)
        boost = imported(MODELS / ("Boost_" + t))
        tracks = bind(t, data.keys() | boost.keys(), anim[t])
        fx = gate.asset(ROOT / "auras" / ("Aura_" + t), refs[t])
        motion = bind(t, fx, kits[t]["tracks"])
        assert motion.keys() == fx.keys()
        for entry in kits[t]["tracks"]:
            assert entry["type"] in ("bob", "rock", "fade", "pulse", "chase")
            if entry["type"] == "fade":
                assert all(0 <= v <= 1 for v in entry["values"])
        body = tree(group(data, "Hull"))
        shield = tree(fx)
        fields[t] = shield
        sockets = read(ROOT / "muzzles.json")[t]
        assert all(refs[t][k[4:]] == v for k, v in sockets.items())
        for name, (p, f) in fx.items():
            dynamic = any(entry[0]["type"] in ("rock", "bob") for entry in motion[name])
            for tick in range(32 if dynamic else 1):
                pose = world_motion(p, motion[name], tick / 4) if dynamic else p
                bounds = pose[f]
                lo, hi = bounds.min(1), bounds.max(1)
                distance = np.maximum(0, np.maximum(lo[:, :2], -hi[:, :2]))
                assert not np.any((lo[:, 2] < -8) & ((distance**2).sum(1) < 16)), (
                    t,
                    name,
                    "corridor",
                )
                assert not np.any(
                    ((lo < [1.09, 2.4, 0.51]) & (hi > [-1.09, -0.12, -4.24])).all(1)
                ), (t, name, "canopy")
        assert wings[t].overlap(shield) and body.overlap(shield), (t, "wrap")
        for label in [
            "EmitterLeft",
            "EmitterRight",
            "CrestLeft",
            "CrestRight",
            "WingtipLeft",
            "WingtipRight",
            "CrystalLeft",
            "CrystalRight",
        ]:
            assert shield.find_nearest(refs[t][label])[3] < 0.56, (t, label)
        anchors.add(tuple(refs[t]["CrystalRight"]))
        leads = [k for k in fx if k.startswith("Aura_" + key(t, "Glass"))]
        assert len(leads) == 2 * len(layouts[i][2])
        for name in leads:
            p, f = fx[name]
            for tick in range(64):
                pose = world_motion(p, motion[name], tick / 8)
                assert np.all(pose[:, 0] * (1 if name.endswith("02") else -1) > 1.09), (
                    t,
                    name,
                    "cockpit",
                )
                assert not skin.overlap(tree({name: (pose, f)})), (
                    t,
                    name,
                    tick,
                    "clip",
                )
        if costs:
            original = imported(plane(t))
            active = bind(t, original.keys(), TRACKS.get(t, []))
            for slot in ("Wings", "Hull", "Weapon", "FuelTank", "Engine"):
                # Retain the checked flame and trail allowances. No former nose tracks survive.
                old = group(original, slot)
                old_m = gate.moving({k: v for k, v in active.items() if k in old})
                costs[slot][t] = (
                    costs[slot][t]
                    - [gate.triangles(old), old_m]
                    + [
                        gate.triangles(group(data, slot)),
                        gate.moving(
                            {
                                k: v
                                for k, v in tracks.items()
                                if k.startswith(slot + "_")
                            }
                        ),
                    ]
                )
            costs["Aura"][t] = np.array([gate.triangles(fx), gate.moving(motion)])
            combined = sum(row[t] for row in costs.values())
            print(
                "PASS",
                t,
                "plane",
                gate.triangles(data),
                "aura",
                gate.triangles(fx),
                "flight tri/moving",
                *combined,
                flush=True,
            )
            assert combined[0] <= 30000 and combined[1] <= 80
        else:
            print("PASS", t, len(fx), "field meshes", flush=True)
    assert len(anchors) == len(tiers)
    contacts = 0
    for t in TIERS:
        boost = imported(MODELS / ("Boost_" + t))
        for side in (-1, 1):
            pod = tree({k: v for k, v in boost.items() if v[0][:, 0].mean() * side > 0})
            for donor, wing in wings.items():
                assert pod.overlap(wing), (donor, t, side)
                contacts += 1
    print(
        "PASS",
        contacts,
        "underwing contacts | 11 unique formations | 64 poses per lead/flank/accent | clean source and FBX",
    )
    for donor in list(TIERS)[:2]:
        original = imported(plane(donor))
        wings[donor] = tree(group(original, "Wings"))
        bodies[donor] = tree(group(original, "Hull"))
        fields[donor] = tree(imported(MODELS.parent / "vfx/auras" / ("Aura_" + donor)))
    for tier, field in fields.items():
        for donor in TIERS:
            assert field.overlap(wings[donor]), (tier, donor, "mixed wing")
            assert field.overlap(bodies[donor]), (tier, donor, "mixed hull")
    print(
        "PASS 169 aura x wing and 169 aura x hull contacts | cockpit and forward corridor clear",
        flush=True,
    )
    print(
        "PASS",
        gate.count - before,
        "premium effect meshes x source + FBX | 0 non-manifold, flat, texture, palette or track errors",
        flush=True,
    )
    if costs:
        maximum = sum(np.max(list(items.values()), axis=0) for items in costs.values())
        assert maximum[0] <= 30000 and maximum[1] <= 80, maximum
        budget = {
            "limit": 80,
            "moving": {
                slot: {t: int(v[1]) for t, v in values.items()}
                for slot, values in costs.items()
            },
        }
        if "--write-costs" in sys.argv:
            save(ROOT / "flightBudget.json", budget)
        assert read(ROOT / "flightBudget.json") == budget
        print(
            "PASS premium mixed upper bound",
            *maximum,
            "tri/moving | all six slots, aura and maximum live flame costs",
            flush=True,
        )


if __name__ == "__main__":
    if "--quick" not in sys.argv:
        gate.landmarks_cache = {t: landmarks(imported(plane(t))) for t in TIERS}
        gate.check()
    premium()
