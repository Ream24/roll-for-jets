"""Hull-local geometry and animation authoring for the flight auras.
Coordinates everywhere below are Roblox studs. Only finish() changes basis.
"""

import json
import sys
from math import cos, pi, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
VFX = ROOT.parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(VFX.parent / "models" / "src"))
from build import write_palette
from rarity import TIERS
from shapes import Mesh

X, Y, Z = [Vector(v) for v in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]]
O = Vector((0, 0, 0))
WHITE = "ffffff"
T = 4
TURN = tau / T


def unit(axis):
    return Vector(axis).normalized()


def frame(axis):
    n = unit(axis)
    ref = X if abs(n.x) < 0.9 else Z
    v = n.cross(ref).normalized()
    return v.cross(n), v


def circle(axis, r, a, c=O):
    u, v = frame(axis)
    return c + r * (u * cos(a) + v * sin(a))


def encode(v):
    return [round(x, 5) for x in v]


def to_blender(v):
    # Studio imports these centimeter FBXs at (-Bx, Bz, By).
    # Negating X here gives JSON coordinates and imported geometry the same sign.
    return (-v[0], v[2], v[1])


def rgb(h):
    return list(bytes.fromhex(h))


def ring(mesh, path, width, n=36, sides=5, axis=Y):
    """Watertight swept tube, with no duplicated end cap."""
    pts = [Vector(path(i * tau / n)) for i in range(n)]
    base = len(mesh.verts)
    for i, p in enumerate(pts):
        d = unit(pts[(i + 1) % n] - pts[i - 1])
        u = unit(d.cross(axis))
        v = d.cross(u)
        r = width(i * tau / n) if callable(width) else width
        for j in range(sides):
            a = tau * j / sides
            mesh.verts.append(p + r * (u * cos(a) + v * sin(a)))
    for i in range(n):
        for j in range(sides):
            a = base + i * sides
            b = base + ((i + 1) % n) * sides
            k = (j + 1) % sides
            mesh.face((a + j, b + j, b + k, a + k), mesh.colors[0])


def gem(m, a, b, w, aspect=0.66):
    a, b = Vector(a), Vector(b)
    u, v = frame(b - a)
    m.loft(
        [
            [a.lerp(b, t) + w * r * d for d in (u, v * aspect, -u, -v * aspect)]
            for t, r in [(0, 0.032), (0.36, 1), (0.73, 0.51), (1, 0.013)]
        ],
        m.colors[0],
    )


def spark(m, p, r):
    for d, f in [(X, 1), (Y, 1.3), (Z, 0.65)]:
        gem(m, p - d * r * f, p + d * r * f, 0.14 * r)


def sweep(m, points, widths, normal, aspect=0.4):
    pts = list(map(Vector, points))
    sections = []
    for i, p in enumerate(pts):
        d = unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
        u = unit(d.cross(normal))
        v = d.cross(u)
        sections.append([p + widths[i] * q for q in (u, v * aspect, -u, -v * aspect)])
    m.loft(sections, m.colors[0])


def thunder(m, p, axis, tangent, r):
    marks = [(-1, 0), (-0.56, 0.23), (-0.23, -0.14), (0.09, 0.29), (0.24, -0.39), (0.63, 0.12), (1, -0.04)]
    pts = [p + r * (x * axis + y * tangent) for x, y in marks]
    sweep(m, pts, [0.018, 0.155, 0.087, 0.24, 0.14, 0.12, 0.02], axis.cross(tangent), 0.83)
    sweep(
        m,
        [pts[3], pts[3] + r * (0.34 * axis + 0.25 * tangent), pts[3] + axis * r * 0.65],
        [0.105, 0.075, 0.011],
        axis.cross(tangent),
    )
    gem(m, p + axis * r * 0.7, p + axis * r * 1.52, 0.23)


class Set:
    def __init__(self):
        self.parts = {}
        self.tracks = []
        self.emitters = []

    def part(self, key):
        assert key not in self.parts
        self.parts[key] = Mesh(key)
        return self.parts[key]

    def track(self, kind, key, **fields):
        target = "mesh" if key in self.parts else "chain"
        self.tracks.append({"type": kind, target: "Aura_" + key, **fields})

    def turn(self, key, axis, factor=1, pivot=O, kind="spin"):
        self.track(kind, key, pivot=encode(pivot), axis=encode(unit(axis)), speed=round(TURN * factor, 7))

    def rock(self, key, axis, amp, pivot=O, phase=0, factor=1):
        self.track(
            "rock",
            key,
            pivot=encode(pivot),
            axis=encode(unit(axis)),
            amplitude=amp,
            speed=round(factor * TURN, 7),
            phase=phase,
        )

    def glow(self, key, lo, hi=WHITE, cycles=2, phase=0, **params):
        self.track(
            "pulse", key, colors=[rgb(lo), rgb(hi)], speed=round(TURN * cycles, 7), phase=phase, **params
        )

    def mount(self, p, tex, rate, size, life):
        self.emitters.append({"at": encode(p), "texture": tex, "rate": rate, "size": size, "lifetime": life})

    def finish(self):
        for key, m in self.parts.items():
            m.verts = [to_blender(p) for p in m.verts]
            m.finish("Aura_" + key)
        for i, e in enumerate(self.emitters):
            empty = bpy.data.objects.new(f"Emitter{i + 1:02}", None)
            empty.empty_display_size = 0.22
            empty.location = to_blender(e["at"])
            bpy.context.collection.objects.link(empty)
        bpy.context.view_layer.update()
        return {"tracks": self.tracks, "emitters": self.emitters}


def common(a):
    a.mount((0, 0.3, 6.1), "AuraCommon", 2, 4.7, 0.74)


def uncommon(a):
    for i, s in enumerate((-1, 1)):
        pts = [
            Vector((s * (8 + 2.35 * sin(t * pi)), 0.31 + 1.6 * sin(t * pi * 1.24 - 0.35), -5 + 12 * t))
            for t in (j / 14 for j in range(15))
        ]
        widths = [0.02 + 0.72 * sin(j * pi / 14) ** 0.9 for j in range(15)]
        core = f"LeafCore{i + 1:02}"
        line = f"LeafEdge{i + 1:02}"
        sweep(a.part(core), pts, widths, X)
        sweep(
            a.part(line),
            [p + Y * w * 0.9 for p, w in zip(pts, widths, strict=True)],
            [w * 0.28 for w in widths],
            X,
        )
        for k in (core, line):
            a.track("bob", k, offset=[0, 0.58, 0.34], speed=TURN, phase=i * pi)
        a.glow(line, "049638", "95ff58", 1, i * pi)


def rare(a):
    for i in range(6):
        s = (-1, 1)[i % 2]
        j = i // 2
        k = f"ArcBlue{i + 1:02}"
        m = a.part(k)
        pos = Vector((s * (7.43 + 0.58 * j), 1.08 + 0.39 * j, 0.43 + 1.74 * j))
        thunder(m, pos, unit(s * X + 0.32 * Z), unit(Y + 0.27 * Z), 2.42)
        a.glow(k, "041c69", "61edff", 7, 1.82 * i, beats=[0, 0.24])
        a.track("bob", k, offset=[0, 0.23, 0.09], speed=3 * TURN, phase=i * 1.2)
    for s in (-1, 1):
        a.mount((s * 8.6, 0.6, 3.8), "HitSpark", 2, 0.82, 0.22)


def epic(a):
    for i in range(6):
        k = f"StormViolet{i + 1:02}"
        axis = unit((0.32 * sin(i * 1.8), 0.54 * cos(i * 2.08), 1))
        p = circle(axis, 10.6, i * tau / 6)
        d = unit(axis.cross(p))
        m = a.part(k)
        thunder(m, p + Z * 1.5, d, unit(p), 2.68)
        gem(m, p + Z * 1.5 - unit(p) * 1.14 - d * 2.15, p + Z * 1.5 + unit(p) * 0.37 + d * 2.94, 0.39)
        gem(m, p + Z * 1.5 + unit(p) * 0.54 - d * 1.67, p + Z * 1.5 + unit(p) * 1.21 + d * 2.67, 0.17)
        a.turn(k, axis, 1 if i % 2 else -1, 1.5 * Z, "orbit")
        a.glow(k, "5000c1", "f489ff", 3, i * 1.34)
    for s in (-1, 1):
        a.mount((s * 9.2, 0, 4), "AuraEpic", 2, 1.46, 0.46)


def tilt(m, axis, pivot):
    mat = Y.rotation_difference(unit(axis))
    m.verts = [pivot + mat @ (Vector(v) - pivot) for v in m.verts]


def legendary(a):
    pivot = Vector((0, 0.63, 1.81))
    normal = unit((0, 1, 0.73))
    for j, key in enumerate(["Cinder", "FlareAmber", "SolarWhite"]):

        def path(t, j=j):
            w = t * 5 + j * tau / 3
            return pivot + (11.61 + cos(w) * 0.66) * (X * cos(t) + Z * sin(t)) + Y * 0.89 * sin(w)

        ring(a.part(key), path, [0.47, 0.31, 0.16][j], 44, 4)
        tilt(a.parts[key], normal, pivot)
        a.turn(key, normal, 1, pivot)
    m = a.part("FlareAmber01")
    for j in range(11):
        t = tau * j / 11
        p = pivot + 11.6 * (X * cos(t) + Z * sin(t))
        gem(m, p - 1.3 * Y, p + Y * 1.88 + 2.03 * (Z * cos(t) - X * sin(t)), 0.34)
    tilt(m, normal, pivot)
    a.turn("FlareAmber01", normal, 1, pivot, "orbit")
    a.glow("Cinder", "a61100", "ff4300", 3)
    for s in (-1, 1):
        a.mount((s * 10.4, -0.48, 5.3), "HitSpark", 6, 1.21, 0.34)


def mythic(a):
    p = Z * 2 + Y * 0.71
    normals = [(0, 1, 0.43), (0.91, 1, 0.93), (-0.91, 1, 0.93)]
    for i, key in enumerate(["BladeRose", "BladeBlush", "BladeRuby"]):
        axis = unit(normals[i])
        r = 13.17 + 0.47 * i
        m = a.part(key)
        ring(
            m,
            lambda t, r=r, axis=axis: circle(axis, r, t, p),
            lambda t: 0.167 + 0.095 * cos(3 * t),
            64,
            5,
            axis,
        )
        for j in range(3):
            start = tau * j / 3
            sweep(
                m,
                [circle(axis, r + 0.6 * sin(q * pi / 10), start + q * 0.087, p) for q in range(11)],
                [0.025 + 0.53 * sin(q * pi / 10) for q in range(11)],
                axis,
                0.41,
            )
        a.turn(key, axis, 1 if i != 1 else -1, p)
        a.glow(key, ["a00341", "fd1b86", "900029"][i], ["ff298a", "ffeaff", "ff0771"][i], 2, i * 2)
        other = unit(normals[i - 1])
        for j, s in enumerate((-1, 1)):
            star = a.part(f"Nova{2 * i + j + 1:02}")
            spark(star, p + unit(other.cross(axis)) * r * s, 0.83)
    a.track("twinkle", "Nova", colors=[rgb("fc117e"), rgb(WHITE)], rate=2.5)
    for s in (-1, 1):
        a.mount((s * 8, -2, 11), "AuraMythic", 3, 1.37, 0.37)


def exotic(a):
    for j in range(3):
        key = f"Briar{j + 1:02}"
        m = a.part(key)

        def helix(t, j=j):
            angle = t * 3.74 + j * tau / 3
            return (13.81 + 1.03 * sin(t * pi)) * (X * cos(angle) + Y * sin(angle)) + Z * (-6.2 + t * 15)

        sweep(m, [helix(i / 31) for i in range(32)], [0.034 + 0.31 * sin(i * pi / 31) for i in range(32)], Z)
        leaf = a.part(f"Petal{j + 1:02}")
        tip = a.part(f"Bud{j + 1:02}")
        for i in range(8):
            t = 0.035 + 0.122 * i
            root = helix(t)
            v = unit(Vector((root.x, root.y, 0)))
            end = helix(t + 0.083) + v * 1.67 + Z * 0.8
            gem(leaf, root, end, 0.72)
            gem(tip, end - v * 0.46, end + v * 0.54 + Z * 0.38, 0.237)
        for tag in ("Briar", "Petal", "Bud"):
            a.turn(f"{tag}{j + 1:02}", Z, 1, O, "orbit")
    a.glow("Petal", "047958", "34ffbe", 2)
    a.glow("Bud", "a30755", "ff4fbe", 3)
    for s in (-1, 1):
        a.mount((s * 12, 2, 6), "AuraMythic", 6, 1.12, 0.4)


def chromatic(a):
    colors = [
        "ff0823",
        "ff7207",
        "ffe213",
        "71ff16",
        "06e39b",
        "08d6ff",
        "286aff",
        "7131ff",
        "bd13ff",
        "fe137a",
    ]
    axis = unit((0.35, 1, 0.77))
    pivot = Z * 1.35 + Y * 1.4
    gleam = a.part("PrismFlash")
    ring(gleam, lambda t: circle(axis, 15.2, t, pivot), 0.081, 72, 4, axis)
    for i, c in enumerate(colors):
        key = f"Facet{i + 1:02}"
        t = tau * i / len(colors)
        center = circle(axis, 15.2, t, pivot)
        radial = unit(center - pivot)
        d = unit(axis + 0.42 * radial + 0.19 * radial.cross(axis))
        m = a.part(key)
        gem(m, center - 2.63 * d, center + 2.63 * d, 1.05, 0.82)
        gem(m, center + 1.07 * radial - axis * 0.72, center + 1.64 * radial + axis * 1.23, 0.41)
        spark(gleam, center - 1.52 * radial, 0.62)
        # Rotate about the crystal first. Then carry it around the hull.
        a.turn(key, unit(radial + 0.23 * axis), 2 if i % 2 else -1, center)
        a.turn(key, axis, 1, pivot, "orbit")
        a.glow(key, c, colors[(i + 2) % len(colors)], 2, -t)
    a.turn("PrismFlash", axis, 1, pivot, "orbit")
    a.glow("PrismFlash", "5402eb", "fffac3", 2)
    for s in (-1, 1):
        a.mount((s * 14.75, 0, 3.8), "AuraChromatic", 3, 1.56, 0.41)


def dark_matter(a):
    axis = unit((0.52, 1, 0.87))
    p = Y * 0.81 + Z * 1.82
    for j, key in enumerate(["Singularity01", "Singularity02"]):
        m = a.part(key)
        r = 12.89 + 2.37 * j
        ring(m, lambda t, r=r: circle(axis, r, t, p), 1.25, 48, 5, axis)
        fire = f"EventRim{j + 1:02}"
        path = a.part(fire)
        ring(
            path,
            lambda t, r=r: circle(axis, r + 1.14, t, p) + axis * 0.54,
            lambda t: 0.205 + 0.11 * sin(t * 7),
            48,
            5,
            axis,
        )
        for i in range(5):
            angle = tau * i / 5
            pts = [circle(axis, r - 0.61 + 0.127 * q, angle + 0.052 * q, p) + axis * 1.25 for q in range(11)]
            sweep(path, pts, [0.018 + 0.187 * sin(q * pi / 10) for q in range(11)], axis)
        for tag in [key, fire]:
            a.turn(tag, axis, 2 - j, p)
    a.glow("EventRim", "5b08b9", "ff61ff", 4, beats=[0, 0.23])
    for i in range(6):
        k = f"VoidShard{i + 1:02}"
        d = unit(circle(axis, 1, tau * i / 6))
        center = p + 16.47 * d
        gem(a.part(k), center - Y * 0.94, center + Y * 4.23 + d * 1.3, 1.05)
        a.turn(k, axis, -1, p, "orbit")
        a.glow(k, "240233", "9517ff", 4, i * 1.18, beats=[0, 0.23])
    m = a.part("VoidFlame")
    ring(m, lambda t: circle(axis, 11.66, t, p) + axis * 0.44, 0.153, 40, 4, axis)
    a.turn("VoidFlame", axis, 2, p)
    a.glow("VoidFlame", "53008e", "ffbcff", 4, beats=[0, 0.23])
    a.mount((0, -2.36, 12), "AuraDarkMatter", 3, 1.9, 0.54)


def godly(a):
    # The halo floats over the tail. Rays spread sideways behind the wings.
    p = Vector((0, 12.1, 6.85))
    normal = unit((0, 1, 0.41))
    for j, r in enumerate((5.41, 6.76)):
        key = f"Corona{j + 1:02}"
        m = a.part(key)
        ring(m, lambda t, r=r: circle(normal, r, t, p), 0.197, 60, 5, normal)
        for i in range(12):
            d = circle(normal, 1, tau * i / 12)
            gem(m, p + d * r, p + d * (r + 1.86) + normal * (1 if i % 2 else 1.86), 0.44)
        a.turn(key, normal, 1 if j else -1, p)
    m = a.part("DawnSun")
    for j in range(4):
        r = 1.16 + j * 0.37
        ring(m, lambda t, r=r: circle(Z, r, t, p), 0.199, 32, 4, Z)
    spark(m, p, 1.25)
    a.glow("DawnSun", "ff9005", "fffebb", 2)
    for j in range(2):
        k = f"SolarWhite{j + 1:02}"
        m = a.part(k)
        for i in range(9):
            b = 0.86 + i * 0.176
            s = (-1) ** j
            d = unit((s * sin(b), 0.43 * cos(b), 0.17 * cos(b)))
            start = p + 4.13 * d - Z * 2.83 - Y * 1.83
            end = start + d * (11 + 3.45 * cos(i * pi)) + Y * (2.47 * cos(b)) - Z * (0.91 + i * 0.37)
            gem(m, start, end, 0.35)
        a.rock(k, Z, 0.137, p, j * pi)
        a.glow(k, "ef8a00", "fffac0", 2, pi * j)
    for i in range(6):
        anchor = p + circle(normal, 8.7, tau * i / 6)
        spark(a.part(f"Nova{i + 1:02}"), anchor, 0.84)
    a.turn("Nova", normal, -1, p, "orbit")
    a.track("twinkle", "Nova", colors=[rgb("e56a00"), rgb(WHITE)], rate=2)
    for s in (-1, 1):
        a.mount((s * 6, 10, 6), "HitSpark", 4, 1.43, 0.41)


def astral(a):
    p = Z * 1.18 + Y * 0.35
    for i, (tag, axis) in enumerate(
        zip(
            ("OrbitBlue", "OrbitPink", "OrbitIris"),
            [(0, 1, 0.47), (0.75, 1, -0.96), (-0.74, 1, -1.14)],
            strict=True,
        )
    ):
        n = unit(axis)
        r = 15.23 + i * 1.61
        m = a.part(tag)
        ring(m, lambda t, n=n, r=r: circle(n, r, t, p), lambda t: 0.14 + 0.078 * sin(2 * t), 72, 5, n)
        a.turn(tag, n, i + 1, p)
        key = f"{tag}01"
        orb = a.part(key)
        center = circle(n, r, 2.1 * i, p)
        radius = 0.74 + i * 0.33
        orb.body(
            [
                (center.y + d * radius, w * radius, w * radius, center.z)
                for d, w in [(-0.98, 0.16), (-0.69, 0.75), (0, 1), (0.69, 0.75), (0.98, 0.16)]
            ],
            key,
            center.x,
            10,
        )
        ring(
            orb,
            lambda t, center=center, radius=radius: circle(unit((0.47, 1, 0.36)), radius * 1.64, t, center),
            0.1,
            24,
            4,
        )
        speed = 1 if i != 1 else -1
        a.turn(key, n, speed, p, "orbit")
        for j in range(4):
            k = f"Nova{4 * i + j + 1:02}"
            star = circle(n, r, 2.1 * i + 0.9 + 1.32 * j, p)
            spark(a.part(k), star, 0.45 + 0.25 * (j % 3))
            a.turn(k, n, speed, p, "orbit")
    a.track("twinkle", "Nova", colors=[rgb("6423ed"), rgb("fffaff")], rate=2)
    for i in range(2):
        k = f"PrismFlash{i + 1:02}"
        n = unit((0.5 - i, 1, 0.76))
        pts = [circle(n, 16.9, t * 0.057 + pi * i, p) for t in range(19)]
        sweep(a.part(k), pts, [0.015 + 0.025 * j for j in range(19)], n)
        a.turn(k, n, 2, p, "orbit")
    for s in (-1, 1):
        a.mount((s * 15.3, 2, 2.43), "AuraAstral", 4, 2.4, 0.62)


def ethereal(a):
    pivots = []
    for i in range(10):
        t = tau * (i + 0.5) / 10
        d = cos(t) * X + sin(t) * Z
        u = -sin(t) * X + cos(t) * Z
        root = 17.15 * d - Y * 3.1 + Z
        pivots.append(encode(root))
        pts = [
            root + Y * (0.64 * q) + u * (0.21 * q + 1.4 * sin(q * 0.46)) + d * (0.133 * q) for q in range(17)
        ]
        widths = [0.025 + 1.62 * sin(q * pi / 16) ** 0.63 * (1.46 - q * 0.06) for q in range(17)]
        m = a.part(f"Vapor{i + 1:02}")
        sweep(m, pts, widths, d, 0.62)
        m = a.part(f"Wraith{i + 1:02}")
        sweep(
            m,
            [p + d * (0.41 * w) for p, w in zip(pts, widths, strict=True)],
            [w * 0.46 for w in widths],
            d,
            0.52,
        )
        gem(m, pts[10] - u * 0.64, pts[-1] + Y * 1.82 - u * 0.87, 0.43)
        inner = [q - u * (1.9 * sin(j * pi / 16)) - d * 1.24 for j, q in enumerate(pts)]
        sweep(m, inner, [w * 0.22 for w in widths], d, 0.68)
        gem(m, inner[6] + u * 1.77, pts[12] + u * 1.43, 0.45)
    normal = unit((0, 1, 0.86))
    rot = Y.rotation_difference(normal)
    for mesh in a.parts.values():
        tilt(mesh, normal, Z)
    pivots = [encode(Z + rot @ (Vector(p) - Z)) for p in pivots]
    for tag in ("Vapor", "Wraith"):
        a.track(
            "wave",
            tag,
            pivot=pivots,
            axis=encode(rot @ unit((0.75, 0, 1))),
            amplitude=0.247,
            speed=round(2 * TURN, 7),
            phaseStep=0.62832,
        )
        a.turn(tag, normal, 1, Z, "orbit")
    a.glow("Wraith", "0369a4", "82ffff", 2)
    for s in (-1, 1):
        a.mount((s * 16, 6.17, 5.21), "AuraEthereal", 4, 2.45, 0.65)


def infinity_path(t):
    # The crossing is separated along depth. From the 30° chase sightline
    # the two lobes meet below the fuselage instead of covering the canopy.
    return Vector((19.67 * sin(t), 6.69 * sin(2 * t) + 5.65 * cos(t) - 1.96, 9.79 * cos(t) + 2.35))


def cross_section(t, width, depth):
    p = infinity_path(t)
    tangent = unit(infinity_path(t + 0.001) - infinity_path(t - 0.001))
    u = unit(tangent.cross(unit((0, 0.54, 1))))
    v = tangent.cross(u)
    # Half a turn per circuit. The final corners meet the opposite first corners.
    w = width * (u * cos(t / 2) + v * sin(t / 2))
    h = depth * (v * cos(t / 2) - u * sin(t / 2))
    return [p + w + h, p - w + h, p - w - h, p + w - h]


def infinite(a):
    # One dark continuous edge, sixteen independently lit inlays, two
    # counter-orbiting lightning sets and one layer of small white glints.
    m = a.part("NightEdge")
    for j in range(128):
        m.verts.extend(cross_section(j * tau / 128, 1.08, 0.184))
    for j in range(128):
        for i in range(4):
            k = (i + 1) % 4
            base = 4 * ((j + 1) % 128)
            shift = 2 if j == 127 else 0
            m.face((4 * j + i, 4 * j + k, base + (k + shift) % 4, base + (i + shift) % 4), "NightEdge")
    for j in range(16):
        key = f"Infinity{j + 1:02}"
        m = a.part(key)
        m.loft([cross_section((j * 8 + i) * tau / 128, 0.76, 0.237) for i in range(9)], key)
        mid = tau * (j + 0.5) / 16
        corners = cross_section(mid, 1.08, 0.184)
        for q in (0, 2):
            gem(m, corners[q] - 0.31 * Y, corners[q] + 0.34 * Y, 0.22)
    for key in ("NightEdge", "Infinity"):
        a.rock(key, X, 0.087, Z * 2.35)
        a.track("bob", key, offset=[0, 0.45, 0], speed=TURN)
    a.track("chase", "Infinity", colors=[rgb("23416b"), rgb(WHITE)], tail=5, speed=12)
    for i in range(2):
        k = f"PolarFlash{i + 1:02}"
        m = a.part(k)
        n = unit((0.32 * (-1) ** i, 0.52, 1))
        for j in range(5):
            d = circle(n, 1, tau * j / 5)
            thunder(m, 16.7 * d - Y * 1.72, n.cross(d), n, 3.54)
            spark(m, 16.7 * d + 1.86 * Y, 1.13)
            sweep(
                m,
                [circle(n, 16.89, tau * j / 5 - 0.059 * q) - Y * 1.72 for q in range(13)],
                [0.025 + 0.32 * sin(q * pi / 12) for q in range(13)],
                n,
            )
        a.turn(k, n, 1 - 2 * i, -Y * 1.72, "orbit")
        a.glow(k, "244ca8", "eeffff", 4, pi * i)
    bright = a.part("Nova")
    for j in range(16):
        spark(bright, infinity_path(tau * (j + 0.5) / 16) + Y * 1.11, 0.42 + 0.31 * (j % 3))
    a.rock("Nova", X, 0.087, Z * 2.35)
    a.track("bob", "Nova", offset=[0, 0.45, 0], speed=TURN)
    a.glow("Nova", "1254af", WHITE, 4)
    for s in (-1, 1):
        a.mount((s * 18, 1, 6), "HitSpark", 6, 1.93, 0.36)
    a.mount((0, 3.69, 12.14), "AuraInfinite", 2, 1.45, 0.52)


DESIGNS = dict(
    zip(
        TIERS,
        [
            common,
            uncommon,
            rare,
            epic,
            legendary,
            mythic,
            exotic,
            chromatic,
            dark_matter,
            godly,
            astral,
            ethereal,
            infinite,
        ],
        strict=True,
    )
)


def assemble(tier):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    a = Set()
    DESIGNS[tier](a)
    return a.finish()


def build():
    assert bpy.app.background
    write_palette()
    manifest = {}
    for tier in DESIGNS:
        manifest[tier] = assemble(tier)
        base = ROOT / ("Aura_" + tier)
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=str(base.with_suffix(".blend")), compress=True)
        bpy.ops.export_scene.fbx(
            filepath=str(base.with_suffix(".fbx")),
            object_types={"EMPTY", "MESH"},
            axis_forward="-Y",
            axis_up="Z",
            use_triangles=True,
            bake_anim=False,
            add_leaf_bones=False,
            mesh_smooth_type="FACE",
        )
        objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        print(
            "CHECK",
            tier,
            len(objects),
            sum(len(f.vertices) - 2 for o in objects for f in o.data.polygons),
            flush=True,
        )
    with (VFX / "auras.json").open("w", encoding="utf-8", newline="\n") as out:
        out.write("{\n")
        for idx, (tier, data) in enumerate(manifest.items()):
            if idx:
                out.write(",\n")
            out.write(f'  "{tier}": {{\n')
            for field in ("tracks", "emitters"):
                if field == "emitters":
                    out.write(",\n")
                entries = ",\n".join("      " + json.dumps(row) for row in data[field])
                out.write(f'    "{field}": [' + ("\n" + entries + "\n    " if entries else "") + "]")
            out.write("\n  }")
        out.write("\n}\n")


if __name__ == "__main__":
    build()
