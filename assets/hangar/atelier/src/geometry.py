"""Indexed geometry for the hangar kit. Blender Z is up and -Y is the facade."""

from collections import defaultdict
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Euler, Vector


class Mesh:
    def __init__(self):
        self.groups = defaultdict(lambda: ([], []))
        self.prefix = ""
        self.origins = {}
        self.tilts = {}

    def add(self, material, points, faces):
        verts, polygons = self.groups[(self.prefix, material)]
        start = len(verts)
        verts.extend(Vector(p) for p in points)
        polygons.extend(tuple(start + i for i in f) for f in faces)

    def loft(self, mat, sections):
        n = len(sections[0])
        verts = [p for ring in sections for p in ring]
        faces = [list(reversed(range(n))), list(range(len(verts) - n, len(verts)))]
        for k in range(0, len(verts) - n, n):
            for i in range(n):
                j = (i + 1) % n
                faces.append((k + i, k + j, k + j + n, k + i + n))
        self.add(mat, verts, faces)

    def box(self, mat, pos, size, b=0, rot=(0, 0, 0)):
        x, y, z = [d / 2 for d in size]
        b = min(b, x * 0.7, y * 0.7, z * 0.7)
        base = [(-x, -y), (x, -y), (x, y), (-x, y)]
        layers = [(-z, base), (z, base)]
        if b:
            # Three rings give the plate a chamfered silhouette and light-catching edges.
            def chamfer(u, v, c):
                return [
                    (-u + c, -v),
                    (u - c, -v),
                    (u, -v + c),
                    (u, v - c),
                    (u - c, v),
                    (-u + c, v),
                    (-u, v - c),
                    (-u, -v + c),
                ]

            edge = chamfer(x - b * 0.55, y - b * 0.55, b * 0.65)
            mid = chamfer(x, y, b)
            layers = [(-z, edge), (-z + b * 0.55, mid), (z - b * 0.55, mid), (z, edge)]
        matrix = Euler(rot).to_matrix()
        self.loft(
            mat,
            [
                [Vector(pos) + matrix @ Vector((u, v, h)) for u, v in ring]
                for h, ring in layers
            ],
        )

    def plate(self, mat, outline, y, depth):
        # Vertical plate cut from a 2D silhouette in XZ.
        self.loft(
            mat,
            [
                [(x, d, z) for x, z in outline]
                for d in (y - depth * 0.5, y + depth * 0.5)
            ],
        )

    def post(self, mat, a, b, r, n=10, tip=None):
        axis = Vector(b) - Vector(a)
        rot = axis.to_track_quat("Z", "Y")
        self.loft(
            mat,
            [
                [
                    Vector(pt)
                    + rot
                    @ Vector((size * cos(i * tau / n), size * sin(i * tau / n), 0))
                    for i in range(n)
                ]
                for pt, size in [(a, r), (b, tip if tip else r)]
            ],
        )

    def disc(self, mat, x, y, z, r, h, n=24, tip=None):
        self.post(mat, (x, y, z - h / 2), (x, y, z + h / 2), r, n, tip)

    def ring(self, mat, center, r, w, h, n=32, rot=(0, 0, 0), start=0, arc=tau):
        # Closed rectangular section, with capped ends for partial sweeps.
        matrix = Euler(rot).to_matrix()
        path = []
        for i in range(n + int(arc < tau)):
            a = start + arc * i / n
            path.append(
                [
                    Vector(center) + matrix @ Vector((t * cos(a), t * sin(a), d))
                    for t, d in [
                        (r - w, -h / 2),
                        (r, -h / 2),
                        (r, h / 2),
                        (r - w, h / 2),
                    ]
                ]
            )
        if arc < tau:
            self.loft(mat, path)
        else:
            self.add(
                mat,
                [v for section in path for v in section],
                [
                    (
                        4 * i + j,
                        4 * i + (j + 1) % 4,
                        4 * ((i + 1) % n) + (j + 1) % 4,
                        4 * ((i + 1) % n) + j,
                    )
                    for i in range(n)
                    for j in range(4)
                ],
            )

    def bolt(self, x, y, z, r=0.1, mat="Steel"):
        self.post(mat, (x, y, z), (x, y - r * 0.55, z), r, 6)

    def vents(self, x, y, z, w, h, n, mat="Black"):
        self.box(mat, (x, y, z), (w, 0.04, h))
        for i in range(n):
            self.box(
                "Slate",
                (x, y - 0.055, z + h * ((i + 0.5) / n - 0.5)),
                (w * 0.89, 0.11, h * 0.42 / n),
                rot=(0.25, 0, 0),
            )

    def stripes(self, x, y, z, w, h, n, paint="Line"):
        self.box("Black", (x, y, z), (w, 0.05, h))
        for i in range(n):
            a = x - w / 2 + w * i / n
            b = z - h / 2
            t = w / n
            self.plate(
                paint,
                [(a, b), (a + 0.52 * t, b), (a + t, b + h), (a + 0.48 * t, b + h)],
                y - 0.036,
                0.034,
            )

    def wings(self, x, y, z, s, mat="Edge"):
        # Swept wings identify the airfield on panels too small for text.
        for side in (-1, 1):
            for i in range(3):
                u = 0.18 + i * 0.06
                v = 0.27 - 0.20 * i
                outline = [
                    (u, v),
                    (1 - 0.18 * i, v),
                    (0.85 - 0.18 * i, v - 0.13),
                    (u + 0.04, v - 0.13),
                ]
                self.plate(
                    mat,
                    [(x + side * a * s, z + b * s) for a, b in outline],
                    y,
                    0.035 * s,
                )
        self.plate(
            "Trim",
            [
                (x, z + 0.39 * s),
                (x - 0.165 * s, z + 0.12 * s),
                (x, z - 0.32 * s),
                (x + 0.165 * s, z + 0.12 * s),
            ],
            y,
            0.04 * s,
        )

    def finish(self, model, materials):
        for (prefix, mat), (points, polys) in self.groups.items():
            label = (prefix or model) + "_" + mat if mat not in SCREENS else mat
            origin = Vector(self.origins.get(prefix, (0, 0, 0)))
            tilt = self.tilts.get(mat, 0)
            inv = Euler((-tilt, 0, 0)).to_matrix()
            mesh = bpy.data.meshes.new(label)
            mesh.from_pydata([inv @ (p - origin) for p in points], [], polys)
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            bmesh.ops.triangulate(bm, faces=list(bm.faces))
            bm.to_mesh(mesh)
            bm.free()
            mesh.update()
            obj = bpy.data.objects.new(label, mesh)
            obj.location = origin
            obj.rotation_euler.x = tilt
            mesh.materials.append(materials[mat])
            bpy.context.collection.objects.link(obj)


SCREENS = {"NameSign", "ConsoleScreen", "LeaderboardScreen"}
FRONT = (pi / 2, 0, 0)
SIDES = (-1, 1)
