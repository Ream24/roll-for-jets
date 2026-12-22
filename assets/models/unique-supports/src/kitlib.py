"""Chunky low-poly solids for the unique supports. Nose -Y, mount plate top at z = 0, studs.
Every call adds one closed solid to the mesh of its colour. Colours starting "glow" shine."""
import bpy, bmesh
import numpy as np
from math import pi, sin, cos, tau
from mathutils import Vector, Matrix, Euler


def V(p):
    return Vector(p)


class Kit:
    def __init__(self, name, palette):
        self.name, self.palette, self.solids, self.layer = name, palette, {}, ""
        self.fixed, self.fitted = set(), False

    def add(self, c, verts, faces):
        assert c in self.palette, f"{self.name}: no colour {c}"
        self.solids.setdefault(self.layer + c, []).append(([tuple(v) for v in verts], faces))

    def sweep(self, c, pts, radii, n=8, sx=1.0, sz=1.0, turn=None, closed=False, up=(0, 0, 1)):
        """A tube through pts. radii: one number or one per point (0 makes a tip). sx, sz squash it."""
        pts = [V(p) for p in pts]
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * len(pts)
        turn = pi / n if turn is None else turn
        m, verts, rings, u = len(pts), [], [], V(up)
        for i, p in enumerate(pts):
            a = pts[i - 1] if (i or closed) else p
            b = pts[(i + 1) % m] if (i < m - 1 or closed) else p
            t = (b - a).normalized()
            if abs(t.dot(u)) > 0.95:
                u = V((1, 0, 0)) if abs(t.x) < 0.9 else V((0, 1, 0))
            side = t.cross(u).normalized()
            u2 = side.cross(t).normalized()
            u = u2 if not closed else V(up)
            if radii[i] <= 0:
                rings.append([len(verts)])
                verts.append(p)
            else:
                rings.append(list(range(len(verts), len(verts) + n)))
                for k in range(n):
                    w = turn + tau * k / n
                    verts.append(p + side * (radii[i] * sx * cos(w)) + u2 * (radii[i] * sz * sin(w)))
        faces = []
        for i in range(m if closed else m - 1):
            A, B = rings[i], rings[(i + 1) % m]
            for k in range(n):
                j = (k + 1) % n
                if len(A) == 1 and len(B) == 1:
                    continue
                if len(A) == 1:
                    faces.append((A[0], B[k], B[j]))
                elif len(B) == 1:
                    faces.append((A[k], A[j], B[0]))
                else:
                    faces.append((A[k], A[j], B[j], B[k]))
        if not closed:
            faces += [tuple(r) for r in (rings[0], rings[-1]) if len(r) > 1]
        self.add(c, verts, faces)

    def lathe(self, c, prof, x=0, z=-0.6, n=10, **kw):
        """Round body along Y: prof is [(y, radius), ...]."""
        self.sweep(c, [(x, y, z) for y, _ in prof], [r for _, r in prof], n, **kw)

    def ring(self, c, at, R, r, length, n=10, axis=(0, 1, 0), turn=None):
        """A square-edged hoop: outer radius R, hole radius r."""
        a = V(axis).normalized()
        s = a.cross(V((0, 0, 1)) if abs(a.z) < 0.9 else V((1, 0, 0))).normalized()
        u = s.cross(a)
        turn = pi / n if turn is None else turn
        verts, faces = [], []
        for k in range(n):
            w = turn + tau * k / n
            d = s * cos(w) + u * sin(w)
            for rad, h in ((R, -0.5), (R, 0.5), (r, 0.5), (r, -0.5)):
                verts.append(V(at) + d * rad + a * (h * length))
        for k in range(n):
            j = (k + 1) % n
            for e in range(4):
                f = (e + 1) % 4
                faces.append((4 * k + e, 4 * j + e, 4 * j + f, 4 * k + f))
        self.add(c, verts, faces)

    def loop(self, c, pts, r, n=5, **kw):
        self.sweep(c, pts, r, n, closed=True, **kw)

    def torus(self, c, at, R, r, n=14, m=5, axis=(0, 1, 0), squash=1.0):
        q = V((0, 0, 1)).rotation_difference(V(axis))
        self.sweep(c, [V(at) + q @ V((R * cos(tau * k / n), R * squash * sin(tau * k / n), 0)) for k in range(n)], r, m, closed=True, up=axis)

    def box(self, c, at, size, bevel=0.06, rot=(0, 0, 0), top=1.0):
        """Bevelled block. top < 1 narrows its upper side."""
        x, y, z = (s / 2 for s in size)
        b = min(bevel, x * 0.9, y * 0.9, z * 0.9)
        M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        bm = bmesh.new()
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    t = top if sz > 0 else 1.0
                    for d in ((b, 0, 0), (0, b, 0), (0, 0, b)):
                        bm.verts.new((sx * (x - d[0]) * t if d[0] else sx * x * t - 0, sy * (y - d[1]) * t if d[1] else sy * y * t, sz * (z - d[2])) if False else (sx * t * (x - (b if d[0] == 0 else 0)), sy * t * (y - (b if d[1] == 0 else 0)), sz * (z - (b if d[2] == 0 else 0))))
        self.hull(c, [M @ v.co for v in bm.verts])
        bm.free()

    def hull(self, c, pts):
        """The convex solid around some points."""
        bm = bmesh.new()
        for p in pts:
            bm.verts.new(p)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        out = bmesh.ops.convex_hull(bm, input=bm.verts)
        bmesh.ops.delete(bm, geom=list({g for g in out["geom_interior"] + out["geom_unused"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
        bm.verts.index_update()
        self.add(c, [v.co.copy() for v in bm.verts], [tuple(v.index for v in f.verts) for f in bm.faces])
        bm.free()

    def ball(self, c, at, r, sub=2, rough=0.0, seed=1):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        r = V(r) if isinstance(r, (tuple, list)) else V((r, r, r))
        rng = np.random.default_rng(seed)
        P = [V(at) + V((v.co.x * r.x, v.co.y * r.y, v.co.z * r.z)) * (1 + rough * float(rng.uniform(-1, 1))) for v in bm.verts]
        self.add(c, P, [tuple(v.index for v in f.verts) for f in bm.faces])
        bm.free()

    def shell(self, c, at, r, gap=0.13, depth=0.25, sub=1, seed=1, rough=0.1, skip=lambda d: False):
        """Broken crust: separate chunks around a hidden core, so whatever is inside shines through."""
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        r = V(r) if isinstance(r, (tuple, list)) else V((r, r, r))
        rng = np.random.default_rng(seed)
        for f in bm.faces:
            mid = f.calc_center_median()
            if skip(mid.normalized()):
                continue
            k = 1 + rough * float(rng.uniform(-1, 1))
            pts = []
            for v in f.verts:
                d = v.co.lerp(mid, gap)
                pts += [V(at) + V((d.x * r.x, d.y * r.y, d.z * r.z)) * h for h in (k, k * (1 - depth))]
            top = mid.normalized() * (k * 1.05)
            self.hull(c, pts + [V(at) + V((top.x * r.x, top.y * r.y, top.z * r.z))])
        bm.free()

    def gem(self, c, a, b, r, n=6, mid=0.35, squash=1.0):
        a, b = V(a), V(b)
        self.sweep(c, [a, a.lerp(b, mid), b], [0, r, 0], n, sx=squash)

    def plate(self, c, outline, t, at=(0, 0, 0), x=(0, 1, 0), y=(0, 0, 1), edge=0.75):
        """A flat shape: outline [(u, v)...] drawn on the axes x and y, t thick, edges thinned to a bevel."""
        ax, ay = V(x).normalized(), V(y).normalized()
        nrm = ax.cross(ay).normalized()
        P = [V(at) + V(x) * u + V(y) * v for u, v in outline]
        mid = sum(P, V((0, 0, 0))) / len(P)
        n = len(P)
        verts = [p + nrm * s for s in (-t * 0.2, t * 0.2) for p in P]
        verts = [mid + (p - mid) * edge - nrm * t / 2 for p in P] + verts + [mid + (p - mid) * edge + nrm * t / 2 for p in P]
        faces = [tuple(range(n)), tuple(range(3 * n, 4 * n))]
        for l in range(3):
            faces += [(l * n + i, l * n + (i + 1) % n, (l + 1) * n + (i + 1) % n, (l + 1) * n + i) for i in range(n)]
        self.add(c, verts, faces)

    def gear(self, c, at, R, t, teeth=10, axis=(0, 1, 0), hole=0.0):
        a = V(axis).normalized()
        s = a.cross(V((0, 0, 1)) if abs(a.z) < 0.9 else V((1, 0, 0))).normalized()
        u = s.cross(a)
        self.ring(c, at, R * 0.84, hole or R * 0.3, t, teeth * 2 if teeth < 8 else teeth, axis)
        for i in range(teeth):
            w = tau * i / teeth
            d, e = s * cos(w) + u * sin(w), u * cos(w) - s * sin(w)
            self.hull(c, [V(at) + d * R * q + e * (R * b * o) + a * (t / 2 * h) for q, b in ((0.74, 0.17), (1.0, 0.1)) for o in (-1, 1) for h in (-1, 1)])

    def frame(self, c, at, size, r, rot=(0, 0, 0)):
        """The twelve edges of a cube."""
        M = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        h = size / 2
        for i in range(3):
            for a in (-h, h):
                for b in (-h, h):
                    p, q = [a, b], [a, b]
                    p.insert(i, -h - r * 0.7)
                    q.insert(i, h + r * 0.7)
                    self.sweep(c, [M @ V(p), M @ V(q)], r, 4)

    def eyes(self, white, dark, x, y, z, r, look=(0, -1, 0)):
        for s in (-1, 1):
            e = V((s * x, y, z))
            d = V((s * look[0], look[1], look[2])).normalized()
            self.ball(white, e, r, 1)
            self.ball(dark, e + d * r * 0.62, r * 0.55, 1)

    def pair(self, fn):
        for s in (-1, 1):
            fn(s)

    def fit(self):
        """Squeezes everything but the mount plate into the room under a wing: 1.8 wide (drones 2.4),
        1.45 deep, and nothing but the plate in the top 0.08."""
        if self.fitted:
            return
        self.fitted = True
        P = [v for c, s in self.solids.items() for i, (vs, _) in enumerate(s) if (c, i) not in self.fixed for v in vs]
        wide = 1.2 if self.name.startswith("Drone_") else 0.9
        sx = min(1.0, wide / max(abs(p[0]) for p in P))
        lo, hi = min(p[2] for p in P), max(p[2] for p in P)
        lo2, hi2 = max(lo, -1.45), min(hi, -0.08)
        sz = (hi2 - lo2) / (hi - lo)
        for c, s in self.solids.items():
            for i, (vs, f) in enumerate(s):
                if (c, i) not in self.fixed:
                    s[i] = ([(x * sx, y, lo2 + (z - lo) * sz) for x, y, z in vs], f)

    def build(self, at=(0, 0, 0), collection=None, only=""):
        self.fit()
        out = []
        for c, solids in self.solids.items():
            if not c.startswith(only):
                continue
            base = c.split("_")[-1]
            bm = bmesh.new()
            for verts, faces in solids:
                vs = [bm.verts.new(v) for v in verts]
                fs = [bm.faces.new([vs[i] for i in f]) for f in faces]
                bmesh.ops.recalc_face_normals(bm, faces=fs)
                if sum(f.calc_center_median().dot(f.normal) * f.calc_area() for f in fs) < 0:
                    bmesh.ops.reverse_faces(bm, faces=fs)
            me = bpy.data.meshes.new(f"{self.name}_{c}")
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            me.uv_layers.new()
            me.materials.append(material(f"{self.name}_{c}", self.palette[base], base.startswith("glow")))
            o = bpy.data.objects.new(f"{self.name}_{c}", me)
            o.location = at
            (collection or bpy.context.scene.collection).objects.link(o)
            out.append(o)
        return out


def material(name, hexa, glow):
    lin = [((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in (int(hexa[i : i + 2], 16) / 255 for i in (0, 2, 4))]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = 0.55
    if glow:
        b.inputs["Emission Color"].default_value = (*lin, 1)
        b.inputs["Emission Strength"].default_value = 1.0
    m.diffuse_color = (*lin, 1)
    return m
