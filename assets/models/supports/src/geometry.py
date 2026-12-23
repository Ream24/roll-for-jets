"""Closed, color-separated hard-surface shells. Nose is Blender -Y, up is +Z."""

from math import sin, cos, tau, pi
from collections import defaultdict
import bpy, bmesh
from mathutils import Vector

SPEC = {
    "Autocannon": ("ffdc39", "ffe15a", (0, -0.55, -2.3)),
    "Missiles": ("ff6326", "ff783c", (0, -0.6, -1.9)),
    "Laser": ("00afce", "5ae6ff", (0, -0.5, -2.6)),
    "Flak": ("f29222", "ffaa46", (0, -0.7, -2.1)),
    "Drone": ("0eca83", "8cff8c", (0, -0.9, 0)),
    "PointDefense": ("2977ff", "78b4ff", (0, -0.9, -0.4)),
    "FreeDrone": ("0eca83", "8cff8c", None),
}
P = "Paint"
G = "Glow"
D = "Graphite"
M = "Titanium"
W = "Ivory"
B = "Carbon"
L = "Light"
colors = {D: "34445b", M: "91a6b9", W: "edf4f8", B: "101a2a", L: "ecffff"}


def rgb(c):
    return [
        ((v / 255 + 0.055) / 1.055) ** 2.4 if v > 10 else v / 3294.6
        for v in bytes.fromhex(c)
    ] + [1]


def mat(name, c, glow=0, metal=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = rgb(c)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    for key, v in [
        ("Base Color", rgb(c)),
        ("Roughness", 0.32),
        ("Metallic", metal),
        ("Emission Color", rgb(c)),
        ("Emission Strength", glow),
    ]:
        shader.inputs[key].default_value = v
    return m


def section(w, h, n):
    if n == 0:
        u = w * 0.66
        v = h * 0.63
        return [(-u, -h), (u, -h), (w, -v), (w, v), (u, h), (-u, h), (-w, v), (-w, -v)]
    return [
        (w * cos((i + 0.5) * tau / n), h * sin((i + 0.5) * tau / n)) for i in range(n)
    ]


class Kit:
    def __init__(self):
        self.parts = defaultdict(lambda: ([], []))
        self.prefix = ""
        self.shift = 0

    def shell(self, c, rings, loop=False):
        vs, fs = self.parts[self.prefix + c]
        n = len(rings[0])
        start = len(vs)
        for ring in rings:
            vs.extend(ring)
        for i in range(len(rings) - 1 + int(loop)):
            a = start + n * i
            b = start + n * ((i + 1) % len(rings))
            for j in range(n):
                k = (j + 1) % n
                fs.append((a + j, a + k, b + k, b + j))
        if not loop:
            fs.append(tuple(reversed(range(start, start + n))))
            fs.append(tuple(range(len(vs) - n, len(vs))))

    def profile(self, c, x, z, rows, n=0, axis="Y", loop=False):
        def point(a, u, v):
            if axis == "Y":
                return x + u, a, z + v
            if axis == "X":
                return a, x + u, z + v
            return x + u, z + v, a

        rings = []
        for a, w, *opts in rows:
            h = opts[0] if opts else w
            dx, dy = opts[1:] if len(opts) > 1 else (0, 0)
            rings.append([point(a, u + dx, v + dy) for u, v in section(w, h, n)])
        self.shell(c, rings, loop)

    def tube(self, c, x, z, a, b, r, n=14, axis="Y"):
        self.profile(c, x, z, [(a, r), (b, r)], n, axis)

    def rim(self, c, x, z, a, b, r, t, n=16, axis="Y"):
        self.profile(
            c,
            x,
            z,
            [
                (a, r - t),
                (a, r - 0.32 * t),
                (a + (b - a) * 0.22, r),
                (b, r),
                (b, r - t),
            ],
            n,
            axis,
            True,
        )

    def case(self, c, x, z, a, b, w, h, k=0.08):
        k = min(k, abs(b - a) * 0.25)
        self.profile(
            c,
            x,
            z,
            [
                (a, w * 0.86, h * 0.85),
                (a + k, w, h),
                (b - k, w, h),
                (b, w * 0.86, h * 0.85),
            ],
        )

    def block(self, c, x, y, z, w, d, h, angle=0):
        self.shell(
            c,
            [
                [
                    (
                        x + cos(angle) * u - sin(angle) * v,
                        y + sin(angle) * u + cos(angle) * v,
                        z + q * h / 2,
                    )
                    for u, v in [
                        (-w / 2, -d / 2),
                        (w / 2, -d / 2),
                        (w / 2, d / 2),
                        (-w / 2, d / 2),
                    ]
                ]
                for q in (-1, 1)
            ],
        )

    def mount(self):
        self.case(D, 0, -0.11, -0.63, 0.65, 0.38, 0.11)
        self.case(M, 0, -0.036, -0.51, 0.49, 0.42, 0.036)
        self.case(B, 0, -0.21, -0.51, 0.53, 0.285, 0.12)
        for s in (-1, 1):
            self.block(P, 0.37 * s, 0.08, -0.115, 0.056, 0.61, 0.09)

    def rear(self, y, z, w=0.44):
        self.case(B, 0, z, y - 0.06, y + 0.05, w, 0.22)
        for i in (-1, 0, 1):
            self.case(G, i * w * 0.55, z, y + 0.02, y + 0.077, w * 0.16, 0.125, 0.02)

    def make(self, name, style=None):
        paint, glow, _ = SPEC[name.split("_")[0]]
        types = {**colors, P: paint, G: glow, **(style or {})}
        obs = []
        for label, (v, f) in self.parts.items():
            kind = label.split("_")[-1]
            me = bpy.data.meshes.new(name + "_" + label)
            me.from_pydata(v, [], f)
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.triangulate(bm, faces=bm.faces[:])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            bm.to_mesh(me)
            bm.free()
            if label.startswith("Flyer_"):
                for vert in me.vertices:
                    vert.co.z += self.shift
            me.update()
            me.materials.append(
                mat(
                    me.name,
                    types[kind],
                    1.85 if kind == G else 2.4 if kind == L else 0,
                    0.52 if kind in (D, M, B) else 0.18,
                )
            )
            me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
            me.set_sharp_from_angle(angle=0.60)
            o = bpy.data.objects.new(me.name, me)
            bpy.context.scene.collection.objects.link(o)
            obs.append(o)
        return obs
