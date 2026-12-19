"""Faceted Neon silhouettes in aircraft coordinates. Rings lie in XY, exhaust follows +Y."""

from itertools import pairwise
from math import cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Vector


class Shape:
    def __init__(self):
        self.verts = []
        self.faces = []

    def sweep(self, sections, sides=4):
        """Join elliptical cross sections, closing both ends with a point."""
        rings = []
        for center, across, up in sections:
            start = len(self.verts)
            for i in range(sides):
                a = tau * i / sides
                self.verts.append(Vector(center) + Vector(across) * cos(a) + Vector(up) * sin(a))
            rings.append(start)
        for i in range(sides):
            j = (i + 1) % sides
            for a, b in pairwise(rings):
                self.faces.extend([(a + i, a + j, b + i), (a + j, b + j, b + i)])
        for end in (rings[0], rings[-1]):
            self.verts.append(sum(self.verts[end : end + sides], Vector()) / sides)
            for i in range(sides):
                j = (i + 1) % sides
                self.faces.append((len(self.verts) - 1, end + i, end + j))

    def shard(self, start, end, width, depth, peak=0.4):
        a, b = Vector(start), Vector(end)
        side = (b - a).cross(Vector((0, 0, 1))).normalized()
        normal = side.cross(b - a).normalized()
        mid = a.lerp(b, peak)
        n = len(self.verts)
        self.verts.extend(
            [a, b, mid + width * side, mid + depth * normal, mid - width * side, mid - depth * normal]
        )
        for i in range(4):
            j, k = n + 2 + i, n + 2 + (i + 1) % 4
            self.faces.extend([(n, j, k), (n + 1, k, j)])

    def arc(self, angle, span, r, w, rise=0, twist=0, steps=10):
        sections = []
        for i in range(steps + 1):
            t = i / steps
            a = angle + t * span
            radius = r + twist * (t - 0.5)
            width = w * (0.06 + 0.94 * sin(pi * t) ** 0.7) * (0.55 + 0.9 * t)
            sections.append((polar(a, radius, rise * (2 * t - 1)), polar(a, width), (0, 0, width * 0.52)))
        self.sweep(sections)

    def mesh(self, name):
        data = bpy.data.meshes.new(name)
        data.from_pydata(self.verts, [], self.faces)
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
        data.update()
        obj = bpy.data.objects.new(name, data)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(bpy.data.materials.new("Glow"))
        return obj


def polar(a, r, z=0):
    return r * cos(a), r * sin(a), z


def burst(m):
    for i in range(24):
        a = tau * i / 24
        z = (i % 3 - 1) * 0.16
        length = (1, 0.64, 0.78, 0.55)[i % 4]
        m.shard(polar(a, 0.14), polar(a, length, z), 0.06 if i % 2 == 0 else 0.027, 0.036, 0.26)
        if i % 2 == 0:
            b = a + pi / 24
            m.shard(polar(b, 0.66, -z), polar(b, 0.84, -z), 0.025, 0.016)
    for i in range(4):
        m.arc(tau * i / 4, 1.43, 0.5, 0.022, 0.08)


def aura(m, level):
    # Condensation trails, swept tips, three satellites, ion blades, wings, twin helixes.
    count = (2, 2, 3, 4, 2, 3)[level - 1]
    for i in range(count):
        a = tau * i / count
        span = tau / count
        m.arc(a, span * 0.89, 0.72, 0.022 + level * 0.006, 0.036 * level, 0.04 * level, 14)
        if level == 1:
            m.shard(polar(a - 0.17, 0.72), polar(a - 0.17, 0.82), 0.036, 0.02)
        elif level == 2:
            m.arc(a + 0.85, 1.85, 0.87, 0.04, -0.09, 0.13)
        elif level == 3:
            m.shard(polar(a - 0.1, 0.57), polar(a - 0.1, 0.94), 0.09, 0.08)
            m.arc(a + 0.55, 1.18, 0.9, 0.018, -0.08)
        elif level == 4:
            m.arc(a + 0.24, 1.04, 0.82, 0.06, -0.17, 0.3)
            m.shard(polar(a, 0.58, 0.14), polar(a + 0.22, 0.98, 0.26), 0.07, 0.05)
        elif level == 5:
            for j in range(5):
                b = a - 0.48 + j * 0.22
                m.shard(
                    polar(b, 0.73, 0.04),
                    polar(b + 0.11, 1.16 - 0.075 * j, 0.14 + 0.03 * j),
                    0.081,
                    0.047,
                    0.28,
                )
            m.arc(a + 0.82, 1.35, 0.84, 0.031, 0.13)
        else:
            m.arc(-a, -span * 0.91, 0.77, 0.036, 0.24, 0.28, 14)
            m.arc(a + 0.23, 1.54, 0.54, 0.024, -0.1, 0.04)
            b = a + pi / 3
            m.shard(polar(b, 0.72), polar(b, 1.1), 0.08, 0.075)
            m.shard(polar(b - 0.14, 0.92), polar(b + 0.14, 0.92), 0.047, 0.06)


def trail(m):
    # Shock cells and separate streaming fins leave the pivot at the nozzle.
    profile = [(0, 0.42), (0.5, 0.34), (1.2, 0.19), (1.55, 0.24), (2.3, 0.11), (2.6, 0.14), (4, 0.012)]
    m.sweep([((0, y, 0), (r, 0, 0), (0, 0, r)) for y, r in profile], 12)
    for i in range(8):
        a = tau * i / 8
        sections = []
        for y, r, w in [
            (0, 0.46, 0.02),
            (0.42, 0.51, 0.11),
            (1.2, 0.42, 0.052),
            (2.1 + i % 2 * 0.82, 0.24, 0.006),
        ]:
            b = a + y * 0.21
            sections.append(
                (
                    (r * cos(b), y, r * sin(b)),
                    (-w * sin(b), 0, w * cos(b)),
                    (0.38 * w * cos(b), 0, 0.38 * w * sin(b)),
                )
            )
        m.sweep(sections)
