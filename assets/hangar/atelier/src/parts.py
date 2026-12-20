"""Solid aviation hardware and sheet metal profiles shared by the kits."""

from math import cos, sin, tau

from geometry import FRONT, SIDES
from mathutils import Vector


def plate(m, mat, x, y, z, w, d, h, b=0.15):
    b = min(w * 0.4, h * 0.4, b)
    u = w * 0.5
    v = h * 0.5
    m.plate(
        mat,
        [
            (x + i, z + j)
            for i, j in [
                (-u + b, -v),
                (u - b, -v),
                (u, -v + b),
                (u, v - b),
                (u - b, v),
                (-u + b, v),
                (-u, v - b),
                (-u, -v + b),
            ]
        ],
        y,
        d,
    )


def slab(m, mat, x, y, z, w, d, h, b=0.15):
    b = min(w * 0.4, d * 0.4, b)
    u = w * 0.5
    v = d * 0.5
    m.loft(
        mat,
        [
            [
                (x + i, y + j, z + k)
                for i, j in [
                    (-u + b, -v),
                    (u - b, -v),
                    (u, -v + b),
                    (u, v - b),
                    (u - b, v),
                    (-u + b, v),
                    (-u, v - b),
                    (-u, -v + b),
                ]
            ]
            for k in (-h * 0.5, h * 0.5)
        ],
    )


def line(m, mat, a, b, width, depth=None):
    a = Vector(a)
    b = Vector(b)
    d = b - a
    m.box(
        mat,
        (a + b) * 0.5,
        (width, depth or width, d.length),
        rot=d.to_track_quat("Z", "Y").to_euler(),
    )


def lens(m, x, y, z, r, mat="Glow", n=12):
    m.post("Black", (x, y + 0.05, z), (x, y - 0.08, z), r, n)
    m.post(mat, (x, y - 0.08, z), (x, y - 0.13, z), r * 0.69, n)


def badge(m, x, y, z, s, c="Edge", accent="Trim"):
    # Three swept delta strakes with a central rising dart.
    for sign in SIDES:
        for j in range(3):
            a = 0.21 - 0.17 * j
            w = 1 - 0.19 * j
            m.plate(
                c,
                [
                    (x + sign * u * s, z + v * s)
                    for u, v in [
                        (w, a + 0.15),
                        (0.18, a),
                        (0.24, a - 0.117),
                        (w - 0.15, a - 0.018),
                    ]
                ],
                y,
                0.04 * s,
            )
    m.plate(
        accent,
        [
            (x + u * s, z + v * s)
            for u, v in [(0, 0.46), (0.18, -0.21), (0, -0.12), (-0.18, -0.21)]
        ],
        y,
        0.06 * s,
    )


def fan(m, x, y, z, r, n=10):
    m.post("Black", (x, y, z), (x, y - 0.07 * r, z), r, 20)
    m.ring("Steel", (x, y - 0.09 * r, z), r, 0.09 * r, 0.13 * r, 24, FRONT)
    for k in range(n):
        t = tau * k / n
        m.plate(
            "Slate",
            [
                (x + r * dist * cos(t + a), z + r * dist * sin(t + a))
                for dist, a in [
                    (0.22, 0),
                    (0.87, 0.41),
                    (0.88, 0.41 + 3.1 / n),
                    (0.23, 3.8 / n),
                ]
            ],
            y - 0.104 * r,
            0.08 * r,
        )
    m.post(
        "SteelDark", (x, y - 0.1 * r, z), (x, y - 0.34 * r, z), r * 0.32, 12, r * 0.17
    )
    m.post("Glow", (x, y - 0.34 * r, z), (x, y - 0.36 * r, z), r * 0.15, 10)


def rib(m, x, y, z, s, mat="Trim"):
    m.plate(
        mat,
        [
            (x + s * u, z + s * v)
            for u, v in [
                (-0.5, -0.05),
                (0, 0.2),
                (0.5, -0.05),
                (0.5, -0.22),
                (0, 0.03),
                (-0.5, -0.22),
            ]
        ],
        y,
        s * 0.046,
    )
