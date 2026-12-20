"""Solid, flat-shaded airframe primitives. All dimensions in hull space."""

from math import cos, sin, tau

import bmesh
import bpy
from mathutils import Vector

COLORS = {
    "Paint": "248cd4",
    "Glow": "51edff",
    "Ice": "a2efff",
    "Glass": "126589",
    "Sky": "28afd1",
    "Cloud": "f0f7ff",
    "Pearl": "d0e3f2",
    "Trim": "607997",
    "Steel": "374459",
    "Rubber": "1a2233",
    "Intake": "0b1325",
    "Cedar": "a85427",
    "Honey": "ed9b42",
    "Ash": "ffc570",
    "Oak": "c57431",
    "Walnut": "693522",
    "Brass": "ffb42c",
    "Ivory": "fff3cc",
    "Cherry": "e03825",
    "Coral": "ff6041",
    "Plum": "402454",
    "Violet": "844ed9",
    "Lilac": "be85ff",
    "Scarlet": "dc263f",
    "Signal": "ff841e",
    "Lemon": "ffdd52",
    "Ember": "ff3735",
    "Moss": "3c7169",
    "Mint": "7cc1a4",
    "Wine": "842642",
    "Slate": "43506b",
    "Chrome": "cbddf5",
    "Void": "0c0817",
    "Crystal": "8ee9ff",
    "Gold": "f6ac21",
    "StarPanel": "11205c",
    "Fuchsia": "f71f98",
    "FloatJade": "48ffc6",
    "FloatChrome": "c1e7ff",
    "FloatCore": "ce47ff",
    "FloatGold": "ffe06c",
    "FloatOrbit": "88baff",
    "FloatPrism": "d2ffff",
    "FloatLight": "ffffff",
    "FloatEclipse": "f8ffff",
}


NEON = {
    "Glow",
    "Ember",
    "Ice",
    "Fuchsia",
    "FloatJade",
    "FloatCore",
    "FloatGold",
    "FloatOrbit",
    "FloatPrism",
    "FloatLight",
    "FloatEclipse",
}
METAL = {"Brass", "Steel", "Trim", "Chrome", "FloatChrome", "Gold"}


DETAILS = {
    "SpineLeft": "16bb92",
    "SpineRight": "16bb92",
    "ThornLeft": "ff208e",
    "ThornRight": "ff208e",
    "FinJadeLeft": "0dffe6",
    "FinJadeRight": "0dffe6",
    "VeinLeft": "27ffb0",
    "VeinRight": "27ffb0",
    "VaneLeft": "99eaff",
    "VaneRight": "99eaff",
    "ClawLeft": "21073d",
    "ClawRight": "21073d",
    "RiftLeft": "bc30ff",
    "RiftRight": "bc30ff",
    "CrackLeft": "b945ff",
    "CrackRight": "b945ff",
    "FeatherLeft": "fff5bf",
    "FeatherRight": "fff5bf",
    "EdgeLeft": "ffbf22",
    "EdgeRight": "ffbf22",
    "StarLeft": "edfdff",
    "StarRight": "edfdff",
    "TraceLeft": "4ebdff",
    "TraceRight": "4ebdff",
    "WispLeft": "3be8ff",
    "WispRight": "3be8ff",
    "SpireLeftA": "91edff",
    "SpireRightA": "91edff",
    "BeamA": "11e6ff",
    "SeamA": "88deff",
    "SpireLeftB": "91edff",
    "SpireRightB": "91edff",
    "BeamB": "11e6ff",
    "SeamB": "88deff",
    "SpireLeftC": "91edff",
    "SpireRightC": "91edff",
    "BeamC": "11e6ff",
    "SeamC": "88deff",
    "SpireLeftD": "91edff",
    "SpireRightD": "91edff",
    "BeamD": "11e6ff",
    "SeamD": "88deff",
    "SpireLeftE": "91edff",
    "SpireRightE": "91edff",
    "BeamE": "11e6ff",
    "BandScarlet": "ff1531",
    "BandSignal": "ff7310",
    "BandLemon": "ffd916",
    "BandMint": "00fa80",
    "BandSky": "00acff",
    "BandViolet": "7223ff",
    "BandFuchsia": "ff1494",
    "PrismA": "fa1064",
    "PrismB": "1deaff",
    "PrismC": "ffad2a",
    "Sun": "ffcc31",
    "FloatDisk": "ee4aff",
    "Ray": "ffdf56",
    "Moon": "e5ffff",
    "FloatFrost": "93ffff",
    "FloatDawn": "41b8ff",
    "LoopInfinite": "68c3ff",
}
from fx_palette import GLASS, LIGHTS

COLORS.update(GLASS)
COLORS.update(LIGHTS)
NEON.update(LIGHTS)
COLORS.update(DETAILS)
for key in DETAILS:
    if key.startswith("Vane"):
        METAL.add(key)
    elif not key.startswith(("Spire", "Claw", "Spine", "Feather")):
        NEON.add(key)


# Task 40 shares this palette with aircraft. Keep the two dark silhouettes
# opaque against Glacier snow. Vapor and the leaf cores use translucent glass.
AURA_COLORS = {
    "LeafEdge": "33ff74",
    "LeafCore": "097738",
    "ArcBlue": "37adff",
    "StormViolet": "b431ff",
    "Cinder": "ff4306",
    "FlareAmber": "ffac04",
    "SolarWhite": "fff7b0",
    "BladeRose": "ff0879",
    "BladeBlush": "ff8bc7",
    "BladeRuby": "eb0744",
    "Petal": "00fabc",
    "Briar": "0db677",
    "Bud": "ff127e",
    "Facet": "ffc233",
    "PrismFlash": "fffaea",
    "Singularity": "080315",
    "EventRim": "8710ff",
    "VoidFlame": "ed39ff",
    "VoidShard": "5500c9",
    "Corona": "ffbc14",
    "DawnSun": "ffec84",
    "OrbitBlue": "248dff",
    "OrbitPink": "ff37b1",
    "OrbitIris": "8152ff",
    "Nova": "fffaff",
    "Wraith": "20f6ff",
    "Vapor": "7fe5ff",
    "Infinity": "f4ffff",
    "NightEdge": "080826",
    "PolarFlash": "c9faff",
}
AURA_GLASS = {"Vapor": 0.55, "LeafCore": 0.34}
COLORS.update(AURA_COLORS)
NEON.update(AURA_COLORS.keys() - AURA_GLASS.keys() - {"NightEdge", "Singularity"})


from premium_palette import register

register(COLORS, METAL, NEON, AURA_GLASS)


def base_key(name):
    return name.rstrip("0123456789")


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    key = base_key(name)
    rgb = tuple((v / 255) ** 2.2 for v in bytes.fromhex(COLORS[key])) + (1,)
    mat.diffuse_color = rgb
    mat.use_nodes = True
    node = mat.node_tree.nodes.get("Principled BSDF")
    node.inputs["Base Color"].default_value = rgb
    node.inputs["Roughness"].default_value = 0.23 if name in ("Glass", "Sky") else 0.43
    node.inputs["Metallic"].default_value = 0.4 if name in ("Trim", "Steel", "Brass") else 0.08
    if key in {"Chrome", "FloatChrome", "Gold"} or key.startswith("Vane") or (key.startswith("Jet") and key in METAL):
        node.inputs["Metallic"].default_value = 0.92
        node.inputs["Roughness"].default_value = 0.16
    if key == "Crystal" or key.startswith("Spire"):
        node.inputs["Alpha"].default_value = 0.48
        node.inputs["Roughness"].default_value = 0.14
    if key in AURA_GLASS:
        node.inputs["Alpha"].default_value = 1 - AURA_GLASS[key]
    if key in NEON:
        node.inputs["Emission Color"].default_value = rgb
        node.inputs["Emission Strength"].default_value = 1.6
    return mat


class Mesh:
    """Accumulate closed shells in one mesh, preserving material indices."""

    def __init__(self, primary=None):
        self.verts, self.faces, self.indices = [], [], []
        self.colors = [primary] if primary else []

    def face(self, ids, color):
        if color not in self.colors:
            self.colors.append(color)
        self.faces.append(tuple(ids))
        self.indices.append(self.colors.index(color))

    def loft(self, rings, color, caps=None):
        n = len(rings[0])
        base = len(self.verts)
        for ring in rings:
            assert len(ring) == n
            self.verts.extend(ring)
        paint = color if callable(color) else lambda i, j: color
        self.face(reversed(range(base, base + n)), caps or paint(0, 0))
        for i in range(len(rings) - 1):
            for j in range(n):
                a, b = base + j, base + (j + 1) % n
                self.face((a, b, b + n, a + n), paint(i, j))
            base += n
        self.face(range(base, base + n), caps or paint(len(rings) - 2, 0))

    def body(self, stations, color, x=0, n=12, caps=None):
        angles = [tau * (i + 0.5) / n for i in range(n)]
        self.loft(
            [[(x + w * cos(a), y, z + h * sin(a)) for a in angles] for y, w, h, z in stations], color, caps
        )

    def drum(self, x, y, z, radius, length, color, n=12, rear=None):
        self.body(
            [(y - length / 2, radius, radius, z), (y + length / 2, rear or radius, rear or radius, z)],
            color,
            x,
            n,
        )

    def rod(self, a, b, r, color, n=8):
        d = (Vector(b) - Vector(a)).normalized()
        u = d.orthogonal().normalized() * r
        v = d.cross(u)
        self.loft(
            [[Vector(p) + cos(i * tau / n) * u + sin(i * tau / n) * v for i in range(n)] for p in (a, b)],
            color,
        )

    def plate(self, xy, z, t, color):
        self.loft([[(x, y, z + h) for x, y in xy] for h in (-t / 2, t / 2)], color)

    def box(self, x, y, z, w, d, h, color):
        self.plate(
            [(x + i * w / 2, y + j * d / 2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], z, h, color
        )

    def fin(self, x, yz, t, color, lean=0):
        self.loft([[(x + dx + lean * z, y, z) for y, z in yz] for dx in (-t / 2, t / 2)], color)

    def foil(self, sign, stations, colors, edge=None):
        rings = []
        for x, front, back, z, h in stations:
            d = back - front
            rings.append(
                [
                    (sign * x, front + d * y, z + h * k)
                    for y, k in [
                        (0, -0.17),
                        (0.045, -0.45),
                        (0.7, -0.36),
                        (1, -0.12),
                        (1, 0.12),
                        (0.75, 0.41),
                        (0.17, 0.55),
                        (0.035, 0.38),
                        (0, 0.12),
                    ]
                ]
            )
        self.loft(rings, lambda i, j: edge if edge and j in (7, 8) else colors[i])

    def finish(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        for color in self.colors:
            mesh.materials.append(material(color))
        for poly, index in zip(mesh.polygons, self.indices):
            poly.material_index = index
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        assert all(e.is_manifold for e in bm.edges), name
        assert min(f.calc_area() for f in bm.faces) > 1e-8, name
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        assert not mesh.validate(), name
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


def canopy(m, y, z, w, length, h, enemy=False):
    """Framed bubble with sky-facing facets, a windshield and a dorsal spine."""

    def shell(scale, dz):
        return [
            (y + t * length, k * w * scale, r * h * scale, z + dz)
            for t, k, r in [
                (-0.55, 0.4, 0.18),
                (-0.32, 0.93, 0.76),
                (-0.08, 1, 1),
                (0.24, 0.89, 0.92),
                (0.5, 0.46, 0.32),
            ]
        ]

    m.body(shell(1.09, -0.13), "Rubber", n=10)

    def shade(i, j):
        if j == 2:
            return "Lemon" if enemy else "Ice"
        if j in (1, 3):
            return "Coral" if enemy else "Sky"
        return "Wine" if enemy else "Glass"

    m.body(shell(1, 0), shade, n=10)
    for t, k, r in [(-0.32, 0.93, 0.76), (0.24, 0.89, 0.92)]:
        m.body([(y + t * length + d, k * w * 1.04, r * h * 1.04, z) for d in (-0.052, 0.052)], "Steel", n=10)


def flash(m, sign, x, y, z, size, color, sweep=0):
    """Split-chevron squadron mark."""
    for dy in (0, 0.4):
        m.loft(
            [
                [
                    (sign * (x + u * size), y + (v + dy + u * sweep) * size, z + dz - (v + dy) * 0.04)
                    for u, v in [(-0.5, 0.23), (0, -0.28), (0.5, 0.23), (0.5, 0.47), (0, -0.01), (-0.5, 0.47)]
                ]
                for dz in (-0.11, 0.021)
            ],
            color,
        )
