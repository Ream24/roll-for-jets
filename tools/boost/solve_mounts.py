import bpy, json, math, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
tiers = ["Common","Uncommon","Rare","Epic","Legendary","Mythic","Exotic","Chromatic","DarkMatter","Godly","Astral","Ethereal","Infinite"]
hulls = ["Wooden"] + tiers
noz = json.load(open("assets/vfx/flames.json"))
boosts = json.load(open("assets/models/boosts.json"))
def rb(w): return Vector((-w.x, w.z, w.y))
def load(fn, pred):
    bpy.ops.wm.open_mainfile(filepath=fn)
    out = {}
    for ob in bpy.data.objects:
        if ob.type != "MESH" or not pred(ob.name): continue
        slot = ob.name.split("_")[0]
        mw = ob.matrix_world
        vs = [rb(mw @ v.co) for v in ob.data.vertices]
        d = out.setdefault(slot, ([], [], []))
        base = len(d[0]); d[0].extend(vs)
        d[1].extend([[i + base for i in p.vertices] for p in ob.data.polygons])
        d[2].extend([(e.vertices[0] + base, e.vertices[1] + base) for e in ob.data.edges])
    return out
planes = {t: load("assets/models/WoodenPlane.blend" if t == "Wooden" else f"assets/models/Plane_{t}.blend", lambda n: True) for t in hulls}
pods = {t: load(f"assets/models/Boost_{t}.blend", lambda n: n.startswith("Boost_"))["Boost"] for t in tiers}
bvh = {}
def tree(key, data):
    if key not in bvh: bvh[key] = BVHTree.FromPolygons(data[0], data[1])
    return bvh[key]
def cut(h, z, keep):
    vs, _, es = planes[h]["Hull"]; pts = []
    for a, b in es:
        a, b = vs[a], vs[b]
        if (a.z - z) * (b.z - z) > 0 or a.z == b.z: continue
        f = (z - a.z) / (b.z - a.z); p = (a.x + f * (b.x - a.x), a.y + f * (b.y - a.y))
        if keep(p): pts.append(p)
    return pts
# A candidate: ("side", lift, dz) pylon points into the hull side; ("top", xo, dz) pylon points down.
cands = []
for sc, dz in [(s, d) for s in (1.0, 0.8, 0.65) for d in (0.0, 0.4, -0.4, 0.8, -0.8)]:
    for lift in (0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.5):
        cands.append(("side", lift, dz, sc))
    for xo in (0.9, 1.3, 1.7, 0.6, 1.1, 2.1):
        cands.append(("top", xo, dz, sc))
def mount_for(h, c, zA):
    n = noz[h]["Ref_EngineNozzle"]
    if c[0] == "side":
        y = n[1] + c[1]
        pts = cut(h, zA, lambda p: abs(p[1] - y) <= 0.35)
        if not pts: return None
        return (max(abs(p[0]) for p in pts) - 0.1, y)
    pts = cut(h, zA, lambda p: abs(abs(p[0]) - c[1]) <= 0.5)
    if not pts: return None
    return (c[1], max(p[1] for p in pts) + 0.05)
def place(b, h, c):
    vs = pods[b][0]; m = boosts[b]["mounts"]; nz = boosts[b]["nozzles"][0]["position"]; n = noz[h]["Ref_EngineNozzle"]
    zA = n[2] - (nz[2] - m["Left"][2]) - 0.15 + c[2]
    mt = mount_for(h, c, zA)
    if mt is None: return None, None
    out = []
    for v in vs:
        side = 1 if v.x > 0 else -1
        mount = Vector(m["Right"]) if side > 0 else Vector(m["Left"])
        p = (v - mount) * (c[3] if len(c) > 3 else 1.0)
        a = side * math.pi / 2 if c[0] == "side" else math.pi
        p = Vector((p.x * math.cos(a) - p.y * math.sin(a), p.x * math.sin(a) + p.y * math.cos(a), p.z))
        q = p + Vector((side * mt[0], mt[1], zA))
        if q.x * side < 0.08: return None, None  # a pod may not cross the centre line (pods would overlap)
        out.append(q)
    return out, (mt[0], mt[1], zA)
def body_clash(moved, polys, other, mt):
    # True when the pod's body (not the pylon tip that grips the hull) cuts through `other`.
    pairs = BVHTree.FromPolygons(moved, polys).overlap(other)
    if not pairs: return False
    tips = (Vector((mt[0], mt[1], mt[2])), Vector((-mt[0], mt[1], mt[2])))
    for i, _ in pairs:
        ids = polys[i]
        c = sum((moved[j] for j in ids), Vector()) / len(ids)
        if min((c - t).length for t in tips) > 0.8:
            return True
    return False
table = {}
fails = []
for h in hulls:
    for w in hulls:
        chosen = None
        for c in cands:
            ok = True
            for b in tiers:
                moved, mt = place(b, h, c)
                if moved is None: ok = False; break
                pt = BVHTree.FromPolygons(moved, pods[b][1])
                if not pt.overlap(tree(("Hull", h), planes[h]["Hull"])): ok = False; break
                if body_clash(moved, pods[b][1], tree(("Wings", w), planes[w]["Wings"]), mt): ok = False; break
                for s in ("Engine", "FuelTank", "Weapon"):
                    if s in planes[h] and pt.overlap(tree((s, h), planes[h][s])): ok = False; break
                if not ok: break
            if ok: chosen = c; break
        table[f"{h}|{w}"] = chosen
        if not chosen: fails.append(f"{h}|{w}")
print("FAILS", len(fails), fails[:40])
from collections import Counter
print("USED", Counter(str(v) for v in table.values()).most_common(12))
json.dump({k: v for k, v in table.items()}, open(sys.argv[sys.argv.index("--")+1], "w"))
# Per boost tier for the pairs no single spot fits.
def fits(b, h, w, c):
    moved, mt = place(b, h, c)
    if moved is None: return False
    pt = BVHTree.FromPolygons(moved, pods[b][1])
    if not pt.overlap(tree(("Hull", h), planes[h]["Hull"])): return False
    if body_clash(moved, pods[b][1], tree(("Wings", w), planes[w]["Wings"]), mt): return False
    for s in ("Engine", "FuelTank", "Weapon"):
        if s in planes[h] and pt.overlap(tree((s, h), planes[h][s])): return False
    return True
still = []
for key in fails:
    h, w = key.split("|")
    per = {}
    for b in tiers:
        per[b] = next((c for c in cands if fits(b, h, w, c)), None)
        if per[b] is None: still.append(f"{key}|{b}")
    table[key] = per
print("STILL", len(still), still[:40])
json.dump(table, open(sys.argv[sys.argv.index("--")+1], "w"))
# Export every hull|wings|boost mix as [kind, x, y, z]: kind 0 = side (pylon into the hull side,
# right pod turned +90 deg about Z), 1 = top (pylon down, turned 180 deg); x is the right pod's
# mount (the left mirrors it), y and z the mount height and depth on the hull.
outj = {}
fallback = ("side", 0.0, 0.0, 0.65)
for h in hulls:
    for w in hulls:
        v = table[f"{h}|{w}"]
        for b in tiers:
            c = (v.get(b) if isinstance(v, dict) else v) or fallback
            c = tuple(c)
            _, mt = place(b, h, c)
            if mt is None:
                _, mt = place(b, h, fallback); c = fallback
            outj[f"{h}|{w}|{b}"] = [0 if c[0] == "side" else 1, round(mt[0], 3), round(mt[1], 3), round(mt[2], 3), c[3]]
json.dump(outj, open("assets/models/boostMounts.json", "w"), separators=(",", ":"), sort_keys=True)
print("EXPORTED", len(outj))
