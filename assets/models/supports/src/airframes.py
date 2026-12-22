"""Sample the actual lower skins in the airframe FBXs. Coordinates are Blender XYZ."""

import bpy
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import sys, json

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent.resolve()))
ROOT = Path(__file__).resolve().parents[1]
TIERS = "Common Uncommon Rare Epic Legendary Mythic Exotic Chromatic DarkMatter Godly Astral Ethereal Infinite".split()


def load(t):
    filename = f"Plane_{t}.fbx"
    file = ROOT.parents[1] / "premium/models" / filename
    if not file.exists():
        file = ROOT.parent / filename
    bpy.ops.wm.fbx_import(filepath=str(file))
    bpy.context.view_layer.update()
    result = []
    for o in list(bpy.context.selected_objects):
        if o.type == "MESH" and o.name.split("_")[0] in (
            "Hull",
            "Wings",
            "Engine",
            "FuelTank",
        ):
            result.append(o)
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    return result


def surface(obs, groups):
    vs = []
    fs = []
    for ob in obs:
        if ob.name.split("_")[0] not in groups:
            continue
        n = len(vs)
        vs.extend([ob.matrix_world @ v.co for v in ob.data.vertices])
        fs.extend([tuple(n + i for i in p.vertices) for p in ob.data.polygons])
    return BVHTree.FromPolygons(vs, fs)


def cast(bvh, x, y):
    p = bvh.ray_cast((x, y, -12), (0, 0, 1))[0]
    return round(p.z, 4) if p else None


def shapes():
    # Union of actual support triangle surfaces below the seating band.
    vs = []
    fs = []
    from geometry import SPEC

    for name in list(SPEC)[:6]:
        with bpy.data.libraries.load(str(ROOT / (name + ".blend"))) as (src, dst):
            dst.objects = [x for x in src.objects if not x.startswith("Ref_")]
        for ob in dst.objects:
            n = len(vs)
            points = [v.co.copy() for v in ob.data.vertices]
            vs.extend(points)
            fs.extend(
                [
                    tuple(n + i for i in p.vertices)
                    for p in ob.data.polygons
                    if max(points[i].z for i in p.vertices) < -0.16
                ]
            )
    return BVHTree.FromPolygons(vs, fs, all_triangles=True)


def nearby(obs, x):
    vs = []
    fs = []
    for o in obs:
        n = len(vs)
        points = [o.matrix_world @ v.co for v in o.data.vertices]
        vs.extend(points)
        for f in o.data.polygons:
            p = [points[i] for i in f.vertices]
            if min(a.x for a in p) < x + 1.3 and max(a.x for a in p) > x - 1.3:
                fs.append(tuple(n + i for i in f.vertices))
    return vs, fs


def seat(bvh, x, y, extra=False, test=None):
    # Maximize the area within .12 studs of the broad upper shoe at each candidate.
    choices = []
    for j in range(-16 if extra else -25, 39 if extra else 21):
        cy = round(y + j * 0.1, 4)
        middle = cast(bvh, x, cy)
        if middle is None:
            continue
        samples = [
            cast(bvh, x + i * 0.112, cy + k * 0.123)
            for i in range(-3, 4)
            for k in range(-4, 5)
        ]
        hits = [h for h in samples if h is not None]
        bottom = min(hits)
        near = sum(h <= bottom + 0.115 for h in hits)
        score = near + 0.35 * len(hits) - abs(j) * 1.45 - abs(middle - bottom) * 17
        choices.append((score, cy, round(bottom + 0.059, 4), near))
    if not choices:
        raise ValueError((x, y))
    for _, cy, h, n in sorted(choices, reverse=True):
        if test:
            vs, fs, bank = test
            shift = Vector((x, cy, h))
            if bank.overlap(BVHTree.FromPolygons([p - shift for p in vs], fs)):
                continue
        return dict(offset=[-x, h, cy], samples=n)
    raise ValueError(f"No clear seat at {x},{y}")


def fits():
    rows = {}
    bank = shapes()
    for t in TIERS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obs = load(t)
        wing = surface(obs, ["Wings"])
        belly = surface(obs, ["Hull", "FuelTank"])
        row = {
            key: seat(wing, x, -0.4, test=(*nearby(obs, x), bank))
            for key, x in [("Left", 4.4), ("Right", -4.4)]
        }
        row["Belly"] = seat(belly, 0, -2.2, test=(*nearby(obs, 0), bank))
        print("FIT", t, row, flush=True)
        rows[t] = row
        if t == "Ethereal":
            print(
                "SHOW",
                [seat(wing, x, 0, True) for x in (3.3, 5.93, 8.48, -3.3, -5.93, -8.48)],
                flush=True,
            )
    (ROOT / "seats.json").write_text(json.dumps(rows, indent=2) + "\n")


if __name__ == "__main__":
    fits()
