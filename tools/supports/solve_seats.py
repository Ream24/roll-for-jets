# Where supports sit on every plane a player can build (task 70).
# Astra's assets/models/supports/variant-seats.json covers the 13 matching planes. Slots mix freely in
# the game, wooden parts included, and the fuel tank may be missing, so this checks her seats against
# every donor piece and solves the rest from the real meshes. Writes assets/models/supportSeats.json:
#   wings["<Wings>"] = { plain: [x, y, z], boosted: [x, y, z] }   right side; the left mirrors x
#   belly["<Hull>|<FuelTank or None>"] = [x, y, z]
# in game studs from the hull root. Rules, checked for all 79 supports:
#   touches the wing (or hull/tank); nothing below its top 0.16 studs enters any plane piece; the
#   boosted seats and the belly also clear all 13 boosters.
# blender -b --factory-startup --python-exit-code 1 -P tools/supports/solve_seats.py [-- --check]
import json, sys
from pathlib import Path
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2] / "assets"
KITS = ROOT / "models/supports"
OUT = ROOT / "models/supportSeats.json"
TIERS = "Common Uncommon Rare Epic Legendary Mythic Exotic Chromatic DarkMatter Godly Astral Ethereal Infinite".split()
DONORS = ["Wooden"] + TIERS
BAND = -0.16
CHECK = "--check" in sys.argv
# --part I/N does a share of the builds and writes supportSeats.partI.json, so several can run at once;
# --merge joins the parts. Check the result with --check --part I/N.
PART, PARTS = map(int, sys.argv[sys.argv.index("--part") + 1].split("/")) if "--part" in sys.argv else (0, 1)
if "--merge" in sys.argv:
    whole = {"wings": {}, "belly": {}}
    parts = sorted(OUT.parent.glob("supportSeats.part*.json"))
    for f in parts:
        for k, v in json.loads(f.read_text()).items():
            whole[k].update(v)
        f.unlink()
    order = lambda k: [DONORS.index(x) if x in DONORS else 99 for x in k.split("|")]
    whole = {k: {i: v[i] for i in sorted(v, key=order)} for k, v in whole.items()}
    OUT.write_text(json.dumps(whole, indent=1) + "\n")
    print("merged", len(parts), "parts:", len(whole["wings"]), "wings,", len(whole["belly"]), "bellies")
    raise SystemExit
mine = lambda i: i % PARTS == PART


def mesh(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(path))
    bpy.context.view_layer.update()
    groups = {}
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        vs, fs = groups.setdefault(o.name.split("_")[0], ([], []))
        n = len(vs)
        vs.extend(o.matrix_world @ v.co for v in o.data.vertices)
        for p in o.data.polygons:  # fans: every polygon as triangles
            i = [n + k for k in p.vertices]
            fs.extend((i[0], i[k], i[k + 1]) for k in range(1, len(i) - 1))
    return groups


def tree(*parts):
    vs, fs = [], []
    for v, f in parts:
        n = len(vs)
        vs.extend(v)
        fs.extend(tuple(n + i for i in t) for t in f)
    return BVHTree.FromPolygons(vs, fs, all_triangles=True)


def plane_file(t):
    if t == "Wooden":
        return ROOT / "models/WoodenPlane.fbx"
    f = ROOT / f"premium/models/Plane_{t}.fbx"
    return f if f.exists() else ROOT / f"models/Plane_{t}.fbx"


planes = {t: mesh(plane_file(t)) for t in DONORS}
boosters = {t: mesh(ROOT / f"models/Boost_{t}.fbx")["Boost"] for t in TIERS}
kits = {}
for name in sorted(k for k in json.loads((ROOT / "models/uniqueSupports.json").read_text()) if not k.startswith("FreeDrone")):
    kits[name] = tree_parts = ([], [])
    for v, f in mesh(ROOT / f"models/unique-supports/{name.split('_')[0]}/{name}.fbx").values():
        n = len(tree_parts[0])
        tree_parts[0].extend(v)
        tree_parts[1].extend(tuple(n + i for i in t) for t in f)
low = ([], [])  # every support's geometry below the seating band, together
for v, f in kits.values():
    n = len(low[0])
    low[0].extend(v)
    low[1].extend(tuple(n + i for i in t) for t in f if max(v[i].z for i in t) < BAND)
LOW = tree(low)


def shifted(part, at):
    return BVHTree.FromPolygons([v - at for v in part[0]], part[1], all_triangles=True)


def clashes(at, obstacles):
    return [name for name, part in obstacles.items() if LOW.overlap(shifted(part, at))]


hot = []  # what blocked the last tries: tested first, so a bad place is dropped at once


def blocked(at, obstacles):
    for name in hot + [n for n in obstacles if n not in hot]:
        if name in obstacles and LOW.overlap(shifted(obstacles[name], at)):
            if name in hot:
                hot.remove(name)
            hot.insert(0, name)
            return True
    return False


def loose(at, parts):  # supports that don't touch what they hang from
    t = BVHTree.FromPolygons(*join(parts, at), all_triangles=True)
    return [k for k, p in kits.items() if not tree(p).overlap(t)]


def join(parts, at):
    vs, fs = [], []
    for v, f in parts:
        n = len(vs)
        vs.extend(p - at for p in v)
        fs.extend(tuple(n + i for i in t) for t in f)
    return vs, fs


def others(slot, donors=DONORS):
    return {f"{slot}:{t}": planes[t][slot] for t in donors if slot in planes[t]}


def skin(surface, x, y):
    # Height that beds the shoe (0.78 x 1.1) into the lowest skin under it, or None off the edge.
    if surface.ray_cast((x, y, -12), (0, 0, 1))[0] is None:
        return None
    zs = []
    for i in range(-3, 4):
        for k in range(-4, 5):
            p = surface.ray_cast((x + i * 0.112, y + k * 0.123, -12), (0, 0, 1))[0]
            if p:
                zs.append(p.z)
    low_z = min(zs)
    near = sum(z <= low_z + 0.115 for z in zs)
    return low_z, near, len(zs)


def game(at):
    return [round(-at.x, 4), round(at.z, 4), round(at.y, 4)]


def blender(o):
    return Vector((-o[0], o[2], o[1]))


def solve(surface, contact, xs, ys, obstacles, mirror):
    choices = []
    for x in xs:
        for y in ys:
            s = skin(surface, x, y)
            if s and s[1] >= 12:
                choices.append((s[1] + 0.35 * s[2] - abs(y - ys[len(ys) // 2]) * 3 - abs(x - xs[0]) * 6, x, y, s[0]))
    best = None
    for _, x, y, z in sorted(choices, reverse=True):
        for bed in (0.06, 0.03, 0.09, 0.12):
            at = Vector((x, y, z + bed))
            both = [at, Vector((-x, y, z + bed))] if mirror else [at]
            if any(blocked(a, obstacles) for a in both):
                best = best or (at, ["clash"])
            elif not any(loose(a, contact) for a in both):
                return at, []
    return best or (None, ["no surface"])


astra = json.loads((KITS / "variant-seats.json").read_text())
if CHECK:
    out = json.loads(OUT.read_text())
else:
    out = {"wings": {}, "belly": {}}
    span = lambda a, b, n: [a + (b - a) * i / n for i in range(n + 1)]
    body = {**others("Hull"), **others("Engine"), **others("FuelTank")}
    for i, t in enumerate(DONORS):
        if not mine(i):
            continue
        wing = planes[t]["Wings"]
        row = {}
        for key, name in (("plain", "Right"), ("boosted", "BoostRight")):
            obstacles = {"Wings": wing, **body}
            if key == "boosted":
                obstacles.update({f"Boost:{b}": p for b, p in boosters.items()})
            at, why = (blender(astra[t][name]), None) if t in astra else (None, None)
            if at:
                m = Vector((-at.x, at.y, at.z))
                why = clashes(at, obstacles) + clashes(m, obstacles) + loose(at, [wing]) + loose(m, [wing])
            if at is None or why:
                print("SOLVE", t, key, why, flush=True)
                xs = [-4.4 - 0.2 * i for i in range(4)] + [-4.2, -4.0] if key == "plain" else [-7.6 + 0.15 * i for i in range(12)] + [-2.5, -2.4, -2.3, -2.2]
                at, why = solve(tree(wing), [wing], xs, span(-3.2, 3.6, 68), obstacles, True)
            row[key] = game(at)
            print("WING", t, key, row[key], why, flush=True)
        out["wings"][t] = row
    around = {**others("Wings"), **others("Engine"), **{f"Boost:{b}": p for b, p in boosters.items()}}
    for h in DONORS:
        for i, tank in enumerate(DONORS + ["None"]):
            if not mine(i + DONORS.index(h)):
                continue
            hang = [planes[h]["Hull"]] + ([planes[tank]["FuelTank"]] if tank != "None" else [])
            obstacles = {str(i): p for i, p in enumerate(hang)}
            obstacles.update(around)
            at = why = None
            for t in dict.fromkeys([h, tank]):
                if t in astra:
                    c = blender(astra[t]["Belly"])
                    if not clashes(c, obstacles) and not loose(c, hang):
                        at, why = c, []
                        break
            if at is None:
                at, why = solve(tree(*hang), hang, [0.0], span(-4.6, 3.4, 80), obstacles, False)
            out["belly"][f"{h}|{tank}"] = game(at)
            print("BELLY", h, tank, game(at), why, flush=True)
    (OUT.with_name(f"supportSeats.part{PART}.json") if PARTS > 1 else OUT).write_text(json.dumps(out, indent=1) + "\n")

# Final check, one support at a time, against every mix.
count, bad = 0, []
kit_trees = {k: tree(p) for k, p in kits.items()}


def verify(label, at, hang, obstacles):
    global count
    vs, fs = join(hang, at)
    t = BVHTree.FromPolygons(vs, fs, all_triangles=True)
    for k, kt in kit_trees.items():
        count += 1
        if not kt.overlap(t):
            bad.append((label, k, "not touching"))
    for name in clashes(at, obstacles):
        bad.append((label, name, "clash"))


for i, t in enumerate(DONORS):
    if t not in out["wings"] or CHECK and not mine(i):
        continue
    wing = planes[t]["Wings"]
    body = {"Wings": wing, **others("Hull"), **others("Engine"), **others("FuelTank")}
    for key in ("plain", "boosted"):
        obstacles = dict(body)
        if key == "boosted":
            obstacles.update({f"Boost:{b}": p for b, p in boosters.items()})
        for side in (1, -1):
            x, y, z = out["wings"][t][key]
            verify((t, key, side), blender([x * side, y, z]), [wing], obstacles)
around = {**others("Wings"), **others("Engine"), **{f"Boost:{b}": p for b, p in boosters.items()}}
for i, (key, o) in enumerate(out["belly"].items()):
    if CHECK and not mine(i):
        continue
    h, tank = key.split("|")
    hang = [planes[h]["Hull"]] + ([planes[tank]["FuelTank"]] if tank != "None" else [])
    verify(key, blender(o), hang, {**{str(i): p for i, p in enumerate(hang)}, **around})
print(f"CHECKED {count} support placements, {len(bad)} problems")
for b in bad[:40]:
    print("BAD", b)
