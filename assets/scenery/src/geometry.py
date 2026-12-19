"""Indexed geometry for the scenery kit. Blender Z is up and -Y is the facade."""

from collections import defaultdict
from math import cos, sin, tau

import bmesh
import bpy
from mathutils import Euler, Vector


class Mesh:
    def __init__(self):
        self.groups = defaultdict(lambda: ([], []))
        self.prefix = ""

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

    def box(self, mat, pos, size, rot=(0, 0, 0), bevel=0):
        x, y, z = [d / 2 for d in size]
        b = min(bevel, x * 0.8, y * 0.8)
        xy = [(-x, -y), (x, -y), (x, y), (-x, y)]
        if b:
            xy = [
                (-x + b, -y),
                (x - b, -y),
                (x, -y + b),
                (x, y - b),
                (x - b, y),
                (-x + b, y),
                (-x, y - b),
                (-x, -y + b),
            ]
        matrix = Euler(rot).to_matrix()
        self.loft(mat, [[Vector(pos) + matrix @ Vector((u, v, h)) for u, v in xy] for h in (-z, z)])

    def post(self, mat, a, b, r, sides=8, tip=None):
        axis = Vector(b) - Vector(a)
        rot = axis.to_track_quat("Z", "Y")
        self.loft(
            mat,
            [
                [
                    Vector(point)
                    + rot @ Vector((size * cos(i * tau / sides), size * sin(i * tau / sides), 0))
                    for i in range(sides)
                ]
                for point, size in [(a, r), (b, tip if tip else r)]
            ],
        )

    def ball(self, mat, p, scale, detail=2, seed=0):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        bm.verts.index_update()
        self.add(
            mat,
            [
                Vector(p)
                + Vector([v.co[j] * scale[j] * (1 + 0.115 * sin(v.index * 42 + seed)) for j in range(3)])
                for v in bm.verts
            ],
            [[v.index for v in f.verts] for f in bm.faces],
        )
        bm.free()

    def finish(self, name, dims, materials):
        allverts = [v for verts, _ in self.groups.values() for v in verts]
        lo = Vector([min(p[i] for p in allverts) for i in range(3)])
        hi = Vector([max(p[i] for p in allverts) for i in range(3)])
        center = (lo + hi) * 0.5
        center.z = lo.z
        scale = Vector([dims[i] / (hi[i] - lo[i]) for i in range(3)])
        for (prefix, mat), (points, polys) in self.groups.items():
            label = (prefix or name) + "_" + mat
            mesh = bpy.data.meshes.new(label)
            origin = Vector((0, 0, 0))
            if prefix == "Blades":
                origin = (Vector((0, -3.3, 10)) - center) * scale
            mesh.from_pydata([(p - center) * scale - origin for p in points], [], polys)
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
            bmesh.ops.triangulate(bm, faces=list(bm.faces))
            bm.to_mesh(mesh)
            bm.free()
            mesh.update()
            obj = bpy.data.objects.new(label, mesh)
            obj.location = origin
            mesh.materials.append(materials[mat])
            bpy.context.collection.objects.link(obj)
