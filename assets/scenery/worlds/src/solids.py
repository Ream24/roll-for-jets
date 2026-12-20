"""Closed, hard-edged meshes. Artist coordinates are across, along the route, up."""

import random
from math import cos, sin, tau

from mathutils import Vector


class Kit:
    def __init__(self, seed=1):
        self.v = []
        self.f = []
        self.m = []
        self.r = random.Random(seed)

    def face(self, ids, c):
        ids = list(ids)
        for k in range(1, len(ids) - 1):
            self.f.append((ids[0], ids[k], ids[k + 1]))
            self.m.append(c)

    def shell(self, rings, c):
        n = len(rings[0])
        first = len(self.v)
        for ring in rings:
            self.v.extend(ring)
        self.face(reversed(range(first, first + n)), c if isinstance(c, str) else c[0])
        for j in range(len(rings) - 1):
            a = first + j * n
            for i in range(n):
                b = a + (i + 1) % n
                self.face(
                    [a + i, b, b + n, a + i + n], c if isinstance(c, str) else c[j]
                )
        a = first + n * (len(rings) - 1)
        self.face(range(a, a + n), c if isinstance(c, str) else c[-1])

    def tower(self, x, y, z, n, levels, c, phase=0, jitter=0):
        q = [
            (tau * i / n + phase, self.r.uniform(1 - jitter, 1 + jitter))
            for i in range(n)
        ]
        self.shell(
            [
                [
                    (
                        x + cos(t) * r * row[1] + (row[3] if len(row) > 3 else 0),
                        y
                        + sin(t) * r * (row[2] if len(row) > 2 else row[1])
                        + (row[4] if len(row) > 4 else 0),
                        z + row[0],
                    )
                    for t, r in q
                ]
                for row in levels
            ],
            c,
        )

    def stone(self, x, y, z, w, d, h, c, n=7):
        self.tower(
            x,
            y,
            z,
            n,
            [
                (-0.39 * h, 0.76 * w, 0.76 * d),
                (0.15 * h, w, d),
                (0.64 * h, 0.73 * w, 0.73 * d, 0.09 * w),
                (h, 0.25 * w, 0.23 * d, -0.04 * w),
            ],
            c,
            0.21,
            0.17,
        )

    def beam(self, a, b, w, d, c, n=4):
        a = Vector(a)
        b = Vector(b)
        t = (b - a).normalized()
        u = t.cross(Vector((0, 0, 1)))
        if u.length < 0.001:
            u = Vector((1, 0, 0))
        u.normalize()
        v = t.cross(u)
        if n == 4:
            offsets = [
                u * i * w * 0.5 + v * j * d * 0.5
                for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
            ]
        else:
            offsets = [
                (u * cos(tau * i / n) * w + v * sin(tau * i / n) * d) * 0.5
                for i in range(n)
            ]
        self.shell([[tuple(p + q) for q in offsets] for p in (a, b)], c)

    def box(self, x, y, z, w, d, h, c, angle=0):
        self.shell(
            [
                [
                    (
                        x + cos(angle) * i * w * 0.5 - sin(angle) * j * d * 0.5,
                        y + cos(angle) * j * d * 0.5 + sin(angle) * i * w * 0.5,
                        k,
                    )
                    for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
                ]
                for k in (z, z + h)
            ],
            c,
        )

    def band(self, rows, c):
        # Cross sections sweep from the lower bank up across the surface and back down.
        self.shell(rows, c)

    def ribbon(self, pts, w, h, c):
        self.band(
            [
                [(x - w, y, z - h), (x + w, y, z - h), (x + w, y, z), (x - w, y, z)]
                for x, y, z in pts
            ],
            c,
        )

    def spiral(self, x, y, z, r, h, c):
        self.tower(
            x,
            y,
            z,
            8,
            [
                (0, r),
                (0.12 * h, r * 1.1),
                (0.2 * h, r * 0.8),
                (0.79 * h, r * 0.68),
                (0.81 * h, r * 0.86),
                (0.89 * h, r * 0.87),
                (h, r * 0.08),
            ],
            c,
        )
