"""Intersect triangle surfaces with continuous swept volumes, including between frames."""

import bpy
import numpy as np
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root / "Kestrel.blend"))
sc = bpy.context.scene
sc.frame_set(1)


def verts(o):
    return np.array([o.matrix_world @ v.co for v in o.data.vertices])


def bounds(o):
    a = np.array([o.matrix_world @ Vector(v) for v in o.bound_box])
    return a.min(0), a.max(0)


def intersects(p, lo, hi):
    for sign, edge in ((1, lo), (-1, hi)):
        for k in range(3):
            new = []
            for a, b in zip(p, p[1:] + p[:1]):
                inside = sign * (a[k] - edge[k]) >= 0
                if inside:
                    new.append(a)
                if inside != (sign * (b[k] - edge[k]) >= 0):
                    new.append(a + (b - a) * ((edge[k] - a[k]) / (b[k] - a[k])))
            if not new:
                return False
            p = new
    return True


def check(lo, hi, skip):
    hits = []
    for o in sc.objects:
        if o.type != "MESH" or o.name in skip:
            continue
        a, b = bounds(o)
        if (b < lo).any() or (a > hi).any():
            continue
        o.data.calc_loop_triangles()
        tris = verts(o)[[tuple(t.vertices) for t in o.data.loop_triangles]]
        for f in tris[((tris.max(1) >= lo) & (tris.min(1) <= hi)).all(axis=1)]:
            if intersects(list(f), lo, hi):
                hits.append((o.name, f[0].round(1).tolist()))
                break
    return hits


train = sc.objects["Ridge line express"]
a, b = bounds(train)
print("train", a, b, flush=True)
player = next(o for o in sc.objects if o.name.startswith("Departure"))
print("Player bounds", bounds(player), flush=True)
sc.frame_set(601)
c, d = bounds(train)
print("end", c, d)
assert b[0] < 648 and c[0] > -648 and a[0] > 331 and d[0] < -331
trainhits = check(c + [0, -0.8, 0.025], b + [0, 0.8, 1], {train.name})
print("Train envelope violations", trainhits)
flight = check(
    [-13, -395, 1],
    [13, 162, 100],
    {o.name for o in sc.objects if any("Launch" in u.name for u in o.users_collection)},
)
print("Departure violations", flight)
assert not trainhits and not flight
for i in range(1, 602, 5):
    sc.frame_set(i)
    assert (
        abs(train.location.x - (365 - 916 * (i - 1) / 600)) < 0.001
        and abs(train.location.y - 464) < 0.001
        and abs(train.location.z - 58.5) < 0.001
    )
(root / "clearance.txt").write_text(
    f"PASS continuous train sweep from X {c[0]:.2f} to {b[0]:.2f}, sides +0.8, roof +1, excluding the rail contact patch. Both loop endpoints enclosed.\nPASS runway corridor X +/-13, Blender Y -395 to 162, height 1 to 100. Static scenery at frame 601.\n"
)
print("PASS continuous train and departure sweeps")
