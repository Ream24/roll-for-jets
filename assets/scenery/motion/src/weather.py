"""Native 3D weather and effect meshes for timeline playback, plus reusable event data."""

from functools import lru_cache
from math import cos, exp, pi, sin, tau

import bpy
import numpy as np
from breach import CONTACTS
from build import make
from keyframes import FPS, LAST, XYZ, keyed
from solids import Kit
from trajectories import missile


@lru_cache(None)
def specs(i, n):
    return np.random.default_rng(i).uniform(size=(8, n))


def body(c, label, mesh):
    o = bpy.data.objects.new(label, mesh)
    c.objects.link(o)
    return o


def cloudmat(label, col, density):
    m = bpy.data.materials.new(label)
    m.diffuse_color = (*col, 1)
    m.use_nodes = True
    n = m.node_tree.nodes
    n.clear()
    out = n.new("ShaderNodeOutputMaterial")
    vol = n.new("ShaderNodeVolumePrincipled")
    vol.inputs["Color"].default_value = (*col, 1)
    vol.inputs["Density"].default_value = density
    vol.location = (-260, 0)
    m.node_tree.links.new(vol.outputs[0], out.inputs["Volume"])
    return m


def prop(o, name, value, f):
    setattr(o, name, value)
    o.keyframe_insert(data_path=name, frame=f)


def mist(c, i, events):
    sources = []

    def add(name, p, r, col, density=0.005):
        sources.append((name, p, r, col, density))

    if i == 0:
        for j in range(4):
            add(
                "PassThrough",
                (
                    [-149, 114, 42, -26][j] - 48,
                    [630, 760, 664, 702][j],
                    [147, 155, 134, 115][j],
                ),
                (116, 84, 53 + j * 6),
                (0.87, 0.94, 1),
                0.006,
            )
        for j in range(6):
            add("Steam", (25, -954, 116), (13, 14, 16), (0.72, 0.81, 0.89), 0.013)
    if i == 1:
        for j in range(10):
            add(
                "Sand",
                (-553 + j * 354 % 1100, 328 + 145 * j, 26 + 37 * sin(j * 55) ** 2),
                (249, 114, 36 + 39 * abs(sin(j))),
                (1, 0.49, 0.21),
                0.0035,
            )
        for x, y in [(154, 624), (-166, 1088)]:
            for j in range(6):
                add(
                    "Vortex",
                    (x + 4 * j - 42, y, 22 + j * 30),
                    (29 + j * 10, 26 + j * 9, 51),
                    (1, 0.51, 0.19),
                    0.009,
                )
    if i in (2, 3):
        for j in range(8):
            add(
                "Spindrift" if i == 2 else "Spray",
                ((-1) ** j * 225, 287 + 203 * j, 8),
                (125, 81, 39) if i == 2 else (68, 49, 16),
                (0.54, 0.86, 1),
                0.003,
            )
    if i == 4:
        for j in range(10):
            add("Ash", (-551, 969, 399), (57, 57, 57), (0.14, 0.038, 0.071), 0.016)
    if i == 5:
        for j in range(12):
            add(
                "Cloudbank",
                (320 * sin(j * 3.05 + 1.6), 235 + j * 134, 24 + 47 * sin(j + 1)),
                (231, 174, 97),
                (1, 0.71, 0.87),
                0.008,
            )
    mats = {}
    for j, (label, p, r, col, density) in enumerate(sources):
        mesh = Kit(181 + j % 3)
        mesh.tower(
            0,
            0,
            0,
            12,
            [
                (-1, 0.28),
                (-0.74, 0.71),
                (-0.35, 0.93),
                (0, 1),
                (0.48, 0.89),
                (0.81, 0.63),
                (1, 0.29),
            ],
            "ffffff",
            0.1,
            0.08,
        )
        o = body(c, label, make("Volume", mesh))
        if label not in mats:
            mats[label] = cloudmat(label, col, density)
        o.data.materials[0] = mats[label]
        keys = []
        for f in range(1, LAST + 1, 3):
            t = (f - 1) / FPS
            x, y, z = p
            size = np.array(r, dtype=float)
            if label == "Steam":
                q = (t * 0.84 + (j - 4) / 6) % 1
                x += 19 * t - 85 * q
                z += 89 * q
                size *= (1 + 1.43 * q) * max(0.002, sin(q * pi) ** 0.48)
            elif label == "Ash":
                q = (0.18 * t + j / 10) % 1
                x += 329 * q * q
                z += 535 * q
                size *= max(
                    0.002,
                    (1 + 2.03 * q + 0.67 * exp(-(((t - 1.35 - q * 3) * 2) ** 2)))
                    * min(1, q * 14, (1 - q) * 9),
                )
                size[0] *= 1.35
            elif label == "Sand":
                x += 75 * t
            elif label == "Vortex":
                x += 11 * t + 10 * sin(t * 3 + j)
            elif label == "Spray":
                size[2] += 8 * cos(t * 3 + j)
            else:
                x += t * (12 if i == 0 else 9)
            # Collapse a recycling puff before repositioning it.
            if keys and abs(z - keys[-1][2]) > 65:
                prop(o, "scale", (0.0001,) * 3, f - 2)
                prop(o, "scale", (0.0001,) * 3, f - 1)
            prop(o, "location", (-x, -y, z), f)
            prop(o, "scale", size, f)
            keys.append([round(v, 3) for v in [x, z, -y, size[0], size[2], size[1]]])
        events.append({"type": label, "poses": keys, "density": density})


def shower(c, label, col, count, func, seed=0):
    # Closed, individually tapered drops. One shared mesh and a constant vertex order.
    abc = specs(seed, count)

    def sample(t):
        p, v, w = func(abc, t)
        v = np.broadcast_to(v, p.shape)
        u = np.cross(v, [0.2, 0.37, 1.0])
        u /= np.maximum(1e-8, np.linalg.norm(u, axis=1, keepdims=True))
        b = np.cross(u, v)
        b /= np.maximum(1e-8, np.linalg.norm(b, axis=1, keepdims=True))
        w = np.broadcast_to(w, count).reshape(-1, 1)
        u *= w
        b *= w
        return np.stack((p + v, p - v, p + u, p - u, p + b, p - b), 1).reshape(-1, 3)

    m = Kit()
    m.v = sample(0).tolist()
    for j in range(count):
        for tri in [
            (0, 2, 4),
            (0, 4, 3),
            (0, 3, 5),
            (0, 5, 2),
            (1, 4, 2),
            (1, 3, 4),
            (1, 2, 5),
            (1, 5, 3),
        ]:
            m.face([j * 6 + v for v in tri], col)
    ob = body(c, label, make(label, m))
    keyed(ob, ((f, sample((f - 1) / FPS) * XYZ) for f in range(1, LAST + 1, 3)))
    return ob


def particles(c, i):
    def flecks(abc, t):
        a, b, d, e, _f, _g, _h, _k = abc
        w, s, hgt = [
            (820, 44, 174),
            (810, 151, 185),
            (840, 36, 353),
            (601, 13, 35),
            (855, 23, 340),
            (883, 39, 414),
        ][i]
        x = (a * w + t * s) % w - w / 2
        y = b * 1830
        z = (d * hgt + t * [1, 1, -37, 0, 33, -24][i]) % hgt
        if i == 0:
            z += 55
        if i == 3:
            z = 0.75 + d * 1.04
        v = [
            (2.4, 0.4, 1.1),
            (5, 0, -0.8),
            (0.86, 0.05, -1.16),
            (4, 0.3, 0.1),
            (0.6, 0.2, 1.8),
            (1.6, 0.41, 2),
        ][i]
        return np.column_stack((x, y, z)), v, 0.31 + e * 0.93

    shower(
        c,
        ["Chaff", "Sand grains", "Snow", "Crests", "Embers", "Petals"][i],
        ["ffe385", "ffc652", "!dcffff", "!99f8ff", "!ff6314", "!ff86b4"][i],
        [225, 450, 890, 136, 380, 500][i],
        flecks,
        12 + i,
    )
    if i in [0, 1, 5]:

        def wind(abc, t):
            a = abc[0]
            j = np.arange(len(a)) // 12
            u = np.arange(len(a)) % 12 / 12
            p = t * 1.4 + j * 2 + u * 3.8
            x = -414 + (j * 234 + (140 if i == 1 else 97) * t) % 730 + u * 115
            y = 153 + j * 103 + 10 * np.sin(p)
            z = (175 if i == 5 else 83) + 36 * np.sin(j * 5) + 6 * np.cos(p)
            return (
                np.column_stack((x, y, z)),
                np.column_stack((a * 0 + 6, -1.68 * np.sin(p), 1.2 * np.cos(p))),
                0.19 + 0.57 * np.sin(u * pi),
            )

        shower(c, "Breeze", ["f3ffff", "ffd987", "", "", "", "ffd6ec"][i], 156, wind)
    if i == 1:
        for j, (x, y) in enumerate([(154, 624), (-166, 1088)]):

            def grit(abc, t, x=x, y=y):
                a, _b, d, e, _f, g, _h, _k = abc
                z = (a * 192 + t * 55) % 192
                ang = g * tau - t * 5 + z * 0.02
                r = (z * 0.29 + 10) * (0.65 + 0.64 * d)
                p = np.stack(
                    [
                        x + t * 11 - 42 + r * np.cos(ang) + z * 0.14,
                        y + r * np.sin(ang),
                        z,
                    ],
                    1,
                )
                return (
                    p,
                    np.stack([6 * np.sin(ang), -6 * np.cos(ang), 1 + e], 1),
                    0.44 + e * 0.71,
                )

            shower(c, "Dust devil", "!ffad52", 213, grit, 66 + j)
    if i in [2, 4]:
        for j in range(5):

            def jet(abc, t, j=j):
                a, b, d, e, _f, g, h, _k = abc
                q = (a + 1.26 * t) % 1
                h = sin(pi * ((t * 0.49 + j * 0.37) % 1)) ** 4
                x = (
                    (-118 + 211 * (j % 2))
                    if i == 2
                    else (-1) ** j * (79 + 23 * sin(5 * j))
                )
                y = (337 + 312 * j) if i == 2 else (203 + 234 * j)
                p = np.stack(
                    [
                        x + (b - 0.5) * (q * 34 + 5),
                        y + (d - 0.5) * (q * 34 + 5),
                        -7
                        + h
                        * (133 if i == 2 else 88)
                        * 4
                        * q
                        * (1 - q)
                        * (0.57 + 0.43 * e),
                    ],
                    1,
                )
                return p, (0, 0.2, 5.0), 0.48 + g * 1.56

            shower(c, "Geyser", "!74f7ff" if i == 2 else "!ff8217", 68, jet, j + 20)
    if i == 3:
        for j, land, t0, x, y in CONTACTS:

            def droplets(abc, t, t0=t0, x=x, y=y):
                a, b, d, e, _f, g, h, _k = abc
                q = np.clip(t - t0 - 0.19 * a, -0.12, 0.8)
                r = 2 + q * (14 + 25 * d)
                return (
                    np.stack(
                        [
                            x + np.cos(tau * e) * r,
                            y + np.sin(tau * e) * r,
                            -2.0 + q * (0.42 + 0.26 * b - q) * 166 * (0.61 + 0.39 * g),
                        ],
                        1,
                    ),
                    (0.1, 0.2, 1.55),
                    0.32 + 0.51 * h,
                )

            ob = shower(c, "Splash", "!c1f7ff", 49, droplets, j + 170)
            for fr, val in [
                (1, True),
                (int(t0 * 30) + 1, False),
                (int((t0 + 0.88) * 30) + 1, True),
            ]:
                prop(ob, "hide_render", val, fr)
    if i == 4:

        def sparks(abc, t):
            a, b, d, e, _f, g, _h, _k = abc
            u = (a * 2.7 + t) % 2.7
            power = 0.5 + 0.61 * np.exp(-(((t - 1.35 - u) * 2) ** 2))
            return (
                np.stack(
                    [
                        -551 + np.cos(d * tau) * (u * 144 + 20) * g,
                        969 + np.sin(d * tau) * (u * 154 + 20) * g,
                        414 + u * (207 + 226 * b) * power - 158 * u * u,
                    ],
                    1,
                ),
                np.stack([3 * np.cos(d * tau), 3 * np.sin(d * tau), 12 - 11 * u], 1),
                0.84 + 5.25 * e,
            )

        shower(c, "Crater sparks", "!ff9f15", 274, sparks, 41)
    if i == 5:
        for j, (x, y, z) in enumerate(
            [
                (-315, 445, 72),
                (322, 718, 128),
                (-353, 991, 18),
                (282, 1264, 231),
                (-320, 1537, 96),
            ]
        ):

            def falls(abc, t, x=x, y=y, z=z):
                a, b, d, _e, _f, _g, _h, _k = abc
                q = (t * 0.72 + a) % 1
                p = np.stack(
                    [
                        x + (b - 0.5) * 106 + 45 * q,
                        y - 135 - 41 * q + 18 * d,
                        z - 201 * q * q,
                    ],
                    axis=1,
                )
                return p, (0.3, -1.7, -5.0), 0.5 + 1.62 * d

            shower(c, "Falls", "!b8eeff", 63, falls, 341 + j)


def eruption(c, events):
    for j, (delay, dx, dy, dz) in enumerate(
        [
            (0, 0, 0, 0),
            (0.36, -71, 41, -10),
            (0.91, -109, -38, -61),
            (0.2, -208, -131, 40),
            (0.79, -42, 166, -41),
            (1.3, -142, 79, 31),
        ]
    ):
        start = 1.35 + delay
        radius = 7.6 if j == 0 else 5.3

        def sweep(t, start=start, dx=dx, dy=dy, dz=dz, radius=radius):
            q = np.clip((t - start) / 3.8, 0.024, 1.14)
            u = np.linspace(max(0, q - 0.37), q, 32)
            p = missile(u) + u[:, None] * [dx, dy, dz]
            d = np.gradient(p, axis=0)
            d /= np.linalg.norm(d, axis=1, keepdims=True)
            side = np.cross(d, [0, 0, 1])
            side /= np.linalg.norm(side, axis=1, keepdims=True)
            up = np.cross(side, d)
            a = np.linspace(0, 1, len(p))
            r = (
                radius
                * (0.13 + a * 1.41)
                * (0.92 + 0.106 * np.sin(a * 20 + t * 8) + 0.064 * np.cos(23 * a))
            )
            r[-3:] = [1.49 * radius, 1.14 * radius, 0.26 * radius]
            w = tau * np.arange(10) / 10
            return p[:, None, :] + r[:, None, None] * (
                np.cos(w)[None, :, None] * side[:, None, :]
                + np.sin(w)[None, :, None] * up[:, None, :]
            )

        m = Kit()
        m.shell(sweep(0).tolist(), "!ff6d13")
        for k, f in enumerate(m.f):
            m.m[k] = (
                "!ffde35" if min(f) >= 290 or min(f) % 10 in (0, 1, 6) else "!ff4b11"
            )
        o = body(c, "Lava arc " + str(j + 1), make("Magma", m))
        keyed(
            o,
            (
                (fr, sweep((fr - 1) / 30).reshape(-1, 3) * XYZ)
                for fr in range(1, LAST + 1, 2)
            ),
        )
        for fr, val in [
            (1, True),
            (int(start * 30) + 2, False),
            (int((start + 1.14 * 3.8) * 30) + 2, True),
        ]:
            prop(o, "hide_render", val, fr)
            prop(o, "hide_viewport", val, fr)
        events.append(
            {
                "type": "magma",
                "start": start,
                "seconds": 3.8,
                "untilU": 1.14,
                "headRadius": radius * 1.49,
                "origin": [-551.485, 415.1, -969],
                "linear": [551.485 + dx, 495 + dz, 409 - dy],
                "quadratic": [0, -790.1, 0],
            }
        )
    lamp = bpy.data.lights.new("Crater flash", "POINT")
    lamp.color = (1, 0.15, 0.016)
    lamp.shadow_soft_size = 86
    body(c, "Vent", lamp).location = (551, 969, 479)
    for fr in range(1, LAST + 1, 3):
        prop(
            lamp,
            "energy",
            18000 + 230000 * exp(-((((fr - 1) / 30 - 1.42) * 2) ** 2)),
            fr,
        )


def add_fx(sc, i, events):
    c = bpy.data.collections.new("Weather and events")
    sc.collection.children.link(c)
    mist(c, i, events)
    particles(c, i)
    if i == 4:
        eruption(c, events)
