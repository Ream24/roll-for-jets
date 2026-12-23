"""One idea per weapon. Nothing here is a recolour: no two weapons share a body."""
from kitlib import *

WEAPONS = {}


def weapon(id, title, **palette):
    def deco(fn):
        WEAPONS[id] = (title, palette, fn)
        return fn
    return deco


def shoe(k, c, y=0.1, w=0.6, l=1.1, drop=0.16):
    a, b = min(-0.5, y - l / 2), max(0.5, y + l / 2)  # always reaches the seat at the origin
    k.box(c, (0, (a + b) / 2, -drop / 2), (max(w, 0.6), b - a, drop), 0.05)
    k.fixed.add((k.layer + c, len(k.solids[k.layer + c]) - 1))


def rod(k, c, z, y=0.1, r=0.14):
    """From the mount plate down to z."""
    k.sweep(c, [(0, y, -0.08), (0, y, z)], r, 7)


def rack(k, c, z=-0.5, y=0.0):
    """The part of a docked drone that stays on the plane; everything after it flies."""
    k.layer = "Rack_"
    shoe(k, c, y=y, w=0.5, l=0.7)
    rod(k, c, z, y, 0.1)
    k.layer = "Flyer_"


def feather(k, c, root, tip, w, bow=(0, 0, 0), flat=0.25):
    a, b = V(root), V(tip)
    k.sweep(c, [a, a.lerp(b, 0.45) + V(bow), b], [w * 0.7, w, 0], 6, sz=flat)


def polar(r, deg, y=0.0, z=0.0, x=0.0):
    """A point r from the axis along Y, deg counted from +X up."""
    a = deg * pi / 180
    return V((x + r * cos(a), y, z + r * sin(a)))


def arc(at, R, a0, a1, n, plane="xz", squash=1.0):
    """Points on part of a circle, angles in degrees."""
    x, y, z = at
    out = []
    for i in range(n + 1):
        a = pi / 180 * (a0 + (a1 - a0) * i / n)
        u, v = R * cos(a), R * sin(a) * squash
        out.append({"xz": (x + u, y, z + v), "yz": (x, y + u, z + v), "xy": (x + u, y + v, z)}[plane])
    return out


@weapon("Autocannon_Wooden", "Slingshot", bark="7a4b2a", wood="b8793f", band="d8452f", hide="4a2c1c", rope="e2c48d", stone="9aa3ab")
def slingshot(k):
    shoe(k, "bark")
    k.box("wood", (0, 0.1, -0.5), (0.24, 0.42, 0.75), 0.05)
    k.sweep("wood", [(0, 1.55, -0.86), (0, 0.4, -0.92), (0, -1.7, -0.98)], [0.13, 0.2, 0.2], 7)
    k.lathe("rope", [(-1.35, 0.27), (-1.05, 0.27)], z=-0.96, n=8)
    k.sweep("bark", [(0, -1.55, -1.5), (0, -1.55, -1.0), (0, -1.57, -0.82)], [0.17, 0.21, 0.23], 7)
    for s in (-1, 1):
        k.sweep("bark", [(0, -1.55, -0.95), (s * 0.4, -1.58, -0.72), (s * 0.66, -1.62, -0.4), (s * 0.7, -1.66, -0.02)], [0.2, 0.17, 0.15, 0.13], 7)
        k.sweep("rope", [(s * 0.695, -1.64, -0.3), (s * 0.7, -1.655, -0.14)], 0.185, 7)
        k.sweep("band", [(s * 0.68, -1.62, -0.22), (s * 0.17, 0.62, -0.56)], [0.075, 0.055], 5)
    k.box("hide", (0, 0.72, -0.56), (0.46, 0.16, 0.36), 0.06)
    k.ball("stone", (0, 0.5, -0.56), 0.24, 1, 0.08)


@weapon("Autocannon_Common", "Pea Shooter", pod="4f9d3a", rind="2f6b2b", pea="b9e35a", stalk="8ac24a", tip="f3e7b0", dark="26331f")
def pea_shooter(k):
    shoe(k, "rind")
    for i, y in enumerate((-0.72, -0.12, 0.48, 1.0)):
        k.ball("pea", (0, y, -0.68 + 0.03 * i), (0.4, 0.44, 0.4, 0.3)[i], 2)
    for s in (-1, 1):  # the two halves of the split pod
        k.sweep("pod", [(s * 0.05, -1.3, -0.62), (s * 0.3, -0.95, -0.66), (s * 0.47, -0.2, -0.7), (s * 0.42, 0.6, -0.66), (s * 0.2, 1.25, -0.56), (0, 1.7, -0.36)], [0.14, 0.26, 0.33, 0.3, 0.2, 0], 8, sx=0.42)
        k.sweep("rind", [(s * 0.12, -1.2, -0.5), (s * 0.5, -0.2, -0.42), (s * 0.18, 1.35, -0.42)], [0.05, 0.08, 0.04], 5)
    k.box("rind", (0, 0.1, -0.24), (0.34, 1.1, 0.2), 0.05)
    k.lathe("stalk", [(-0.95, 0.3), (-1.35, 0.2), (-1.9, 0.2), (-2.12, 0.34), (-2.3, 0.36)], z=-0.58, n=9)
    k.lathe("dark", [(-2.32, 0.24), (-2.2, 0.24)], z=-0.58, n=9)
    for a in range(5):  # calyx leaves around the neck
        w = tau * a / 5 + 0.3
        d = V((cos(w), 0, sin(w)))
        b = V((0, -1.12, -0.58))
        k.sweep("rind", [b + d * 0.16 - V((0, 0.12, 0)), b + d * 0.4 + V((0, 0.12, 0)), b + d * 0.6 + V((0, 0.5, 0))], [0.12, 0.17, 0], 5, sz=0.4)
    k.sweep("stalk", [(0, 1.5, -0.45), (0, 1.8, -0.3), (0, 1.98, -0.46), (0, 1.86, -0.62), (0, 1.74, -0.54)], [0.09, 0.075, 0.065, 0.05, 0.03], 5)


@weapon("Drone_Uncommon", "Scout Drone", shell="f2efe4", mint="35c98f", dark="243038", brass="e59a35", glow="8dfcff", white="ffffff")
def scout_drone(k):
    rack(k, "dark", -0.44)
    c = (0, -0.1, -0.86)
    k.ball("shell", c, 0.52, 2)
    k.ring("mint", (0, -0.42, -0.86), 0.5, 0.3, 0.16, 12)
    k.lathe("dark", [(-0.62, 0.35), (-0.3, 0.4)], z=-0.86, n=12)
    k.lathe("glow", [(-0.68, 0.2), (-0.6, 0.27)], z=-0.86, n=10)
    k.lathe("dark", [(-0.71, 0.11), (-0.66, 0.11)], z=-0.86, n=8)
    k.ball("white", (0.14, -0.7, -0.74), 0.06, 1)
    k.sweep("mint", arc((0, -0.12, -0.86), 0.55, 20, 160, 6), 0.12, 5)  # brow
    for s in (-1, 1):
        k.sweep("brass", [(s * 0.45, 0, -0.86), (s * 0.66, 0.02, -0.78)], 0.09, 6)
        k.ring("shell", (s * 0.93, 0.04, -0.7), 0.37, 0.28, 0.2, 10, axis=(s * 0.35, 0, 1))
        k.sweep("dark", [(s * 0.9, 0.04, -0.78), (s * 0.95, 0.04, -0.62)], 0.07, 6)
        for a in (0.4, 0.4 + pi / 2):
            d = V((cos(a), sin(a), 0)) * 0.27
            k.sweep("mint", [V((s * 0.93, 0.04, -0.7)) - d, V((s * 0.93, 0.04, -0.7)) + d], 0.06, 4, sz=0.35)
        k.sweep("dark", [(s * 0.22, 0.05, -1.25), (s * 0.34, -0.1, -1.42), (s * 0.34, -0.36, -1.44)], [0.06, 0.05, 0.05], 5)
    k.sweep("mint", [(0, 0.35, -0.86), (0, 0.8, -0.82), (0, 1.15, -0.62)], [0.2, 0.12, 0.05], 6)
    k.plate("brass", [(0, 0), (0.38, 0.34), (0.5, 0.3), (0.3, -0.22)], 0.09, (0, 0.85, -0.74))
    k.sweep("dark", [(0.24, -0.02, -1.3), (0.24, -0.62, -1.24)], 0.075, 6)


@weapon("PointDefense_Rare", "CIWS Turret", white="eef2f7", navy="1f3a7a", blue="3f8cff", steel="8b97a6", dark="20262f", glow="7fd6ff", red="ff5a4d")
def ciws(k):
    shoe(k, "dark", w=0.8)
    k.sweep("navy", [(0, 0, -0.08), (0, 0, -0.2)], [0.56, 0.62], 12, up=(0, 1, 0))
    k.sweep("steel", [(0, 0, -0.13), (0, 0, -0.26)], 0.46, 12, up=(0, 1, 0))
    k.box("navy", (0, 0.05, -0.33), (1.46, 0.66, 0.2), 0.07)
    for s in (-1, 1):
        k.box("white", (s * 0.66, 0.02, -0.74), (0.22, 0.72, 0.86), 0.09)
        k.sweep("blue", [(s * 0.7, 0, -0.9), (s * 0.82, 0, -0.9)], 0.22, 8)
        k.sweep("glow", [(s * 0.8, 0, -0.9), (s * 0.845, 0, -0.9)], 0.11, 8)
    k.box("navy", (0, 0.18, -0.9), (0.84, 1.1, 0.6), 0.12)
    # the radar dome that makes it look like a robot's head, set over the gun
    k.sweep("white", [(0, 0.78, -0.5), (0, 0.78, -0.86), (0, 0.78, -1.14), (0, 0.78, -1.34), (0, 0.78, -1.43)], [0.42, 0.44, 0.4, 0.26, 0], 10, up=(0, 1, 0))
    k.sweep("blue", [(0, 0.78, -0.7), (0, 0.78, -0.82)], 0.465, 10, up=(0, 1, 0))
    k.sweep("red", [(0, 1.2, -1.0), (0, 1.27, -1.0)], 0.1, 8)
    for i in range(6):
        a = tau * i / 6
        k.lathe("steel", [(-0.3, 0.085), (-1.78, 0.085)], x=0.2 * cos(a), z=-0.9 + 0.2 * sin(a), n=6)
        k.lathe("dark", [(-1.7, 0.1), (-1.86, 0.1)], x=0.2 * cos(a), z=-0.9 + 0.2 * sin(a), n=6)
    k.lathe("white", [(-0.36, 0.38), (-0.6, 0.34)], z=-0.9, n=10)
    k.lathe("blue", [(-1.05, 0.33), (-1.2, 0.33)], z=-0.9, n=10)
    k.lathe("white", [(-1.5, 0.32), (-1.62, 0.32)], z=-0.9, n=10)
    k.sweep("steel", [(-0.38, 0.1, -1.22), (0.38, 0.1, -1.22)], 0.24, 10)  # ammunition drum
    k.sweep("blue", [(-0.44, 0.1, -1.22), (-0.36, 0.1, -1.22)], 0.17, 8)
    k.sweep("blue", [(0.36, 0.1, -1.22), (0.44, 0.1, -1.22)], 0.17, 8)


@weapon("Missiles_Epic", "Hornet Rack", amber="ffb92e", black="241a33", violet="8a3ffc", wing="cdbcff", glow="ff6bf2", wax="d98a1c")
def hornet(k):
    shoe(k, "black", w=0.5)
    z = -0.7
    k.lathe("violet", [(0.1, 0.62), (-0.5, 0.66), (-0.85, 0.6)], z=z, n=6, turn=0)
    prof = [(0.05, 0.6), (0.4, 0.66), (0.75, 0.62), (1.1, 0.5), (1.42, 0.34), (1.68, 0.2)]
    for i in range(5):  # striped abdomen
        (a, ra), (b, rb) = prof[i], prof[i + 1]
        k.lathe("amber" if i % 2 else "black", [(a, ra), (a + 0.06, ra + 0.05), (b - 0.03, rb + 0.04), (b + 0.02, rb)], z=z - 0.03 * i, n=9)
    k.sweep("glow", [(0, 1.62, z - 0.14), (0, 1.9, z - 0.2), (0, 2.25, z - 0.42)], [0.17, 0.12, 0], 6)
    cells = [(0, 0)] + [(0.4 * cos(tau * i / 6 + pi / 6), 0.4 * sin(tau * i / 6 + pi / 6)) for i in range(6)]
    for x, dz in cells:  # honeycomb launch tubes with a stinger in each
        k.ring("wax", (x, -0.95, z + dz), 0.235, 0.165, 0.5, 6, turn=0)
        k.lathe("black", [(-0.8, 0.17), (-0.9, 0.17)], x=x, z=z + dz, n=6)
        k.lathe("amber", [(-0.85, 0.12), (-1.36, 0.12)], x=x, z=z + dz, n=6)
        k.lathe("glow", [(-1.3, 0.13), (-1.46, 0.1), (-1.86, 0)], x=x, z=z + dz, n=6)
    for s in (-1, 1):
        k.plate("wing", [(0, 0), (0.1, 0.4), (0.7, 0.7), (1.5, 0.62), (1.75, 0.36), (0.9, 0.02)], 0.08, (s * 0.42, -0.1, -0.36), x=(s * 0.22, 1, 0), y=(s * 1, 0.1, 0.35))
        k.plate("wing", [(0, 0), (0.1, 0.32), (0.7, 0.46), (1.25, 0.34), (0.7, -0.02)], 0.08, (s * 0.48, 0.05, -0.68), x=(s * 0.2, 1, -0.1), y=(s * 1, 0.1, -0.25))
        k.sweep("black", [(s * 0.55, -0.7, z - 0.35), (s * 0.84, -1.15, z - 0.4), (s * 0.72, -1.7, z - 0.32), (s * 0.4, -2.0, z - 0.26)], [0.15, 0.14, 0.1, 0], 6)
        k.ball("glow", (s * 0.52, -0.45, z + 0.36), (0.16, 0.3, 0.18), 1)


@weapon("Autocannon_Legendary", "Rail Gun", gold="ffb400", orange="ff6a13", iron="2b2f3a", steel="7d8796", glow="fff27a", white="fff3dc")
def rail_gun(k):
    shoe(k, "iron", y=0.5, l=1.2)
    k.box("iron", (0, 0.75, -0.6), (0.96, 1.2, 0.86), 0.16)
    k.box("orange", (0, 0.72, -0.24), (0.74, 0.96, 0.2), 0.07)
    for i in range(3):  # capacitors lying across the breech
        y = 0.4 + 0.38 * i
        k.sweep("glow", [(-0.66, y, -0.68), (0.66, y, -0.68)], 0.13, 8)
        for s in (-1, 1):
            k.sweep("gold", [(s * 0.6, y, -0.68), (s * 0.78, y, -0.68)], 0.17, 8)
    for i in range(4):
        k.box("steel", (0, 1.42 + 0.14 * i, -0.6), (0.86 - 0.12 * i, 0.07, 0.8 - 0.12 * i), 0.03)
    k.box("iron", (0, 1.6, -0.6), (0.3, 0.6, 0.3), 0.06)
    for s in (-1, 1):  # two open rails with nothing between them but light
        k.hull("steel", [(s * x, y, -0.55 + dz) for y, x0, x1, h in ((0.25, 0.17, 0.42, 0.3), (-1.7, 0.17, 0.36, 0.2), (-2.35, 0.17, 0.24, 0.1)) for x in (x0, x1) for dz in (-h, h)])
        k.box("glow", (s * 0.165, -0.95, -0.55), (0.05, 2.3, 0.1), 0.02)
        k.hull("gold", [(s * x, y, -0.55 + dz) for y, x, h in ((-1.55, 0.37, 0.12), (-2.3, 0.27, 0.05), (-1.0, 0.47, 0.05)) for dz in (-h, h)] + [(s * 0.2, -1.6, -0.55), (s * 0.3, -1.2, -0.4)])
    for i in range(4):  # coils shrink towards the muzzle
        y, r = -0.08 - 0.42 * i, 0.58 - 0.055 * i
        k.ring("orange" if i % 2 else "gold", (0, y, -0.55), r, r - 0.14, 0.17, 6, turn=0)
        k.box("iron", (0, y, -0.55 + r * 0.86), (0.26, 0.22, 0.14), 0.04)
    k.gem("white", (0, -1.25, -0.55), (0, -2.2, -0.55), 0.1, 6, 0.4)


@weapon("Laser_Mythic", "Plasma Ray", copper="ff9a3d", dark="2a1430", pink="ff2f7e", glow="ff7ad9", white="ffe9fb", glass="6b2a78")
def plasma_ray(k):
    shoe(k, "dark", y=0.35)
    c, z = (0, 0.35, -0.68), -0.68
    k.ball("glow", c, 0.36, 2, 0.06)
    for i in range(6):  # sparks frozen inside the globe
        d = V((cos(1.1 * i), sin(1.9 * i), sin(1.1 * i + 0.6))).normalized()
        k.sweep("white", [V(c) + d * 0.3, V(c) + d * 0.42 + V((0.06, 0.05, 0)), V(c) + d * 0.54], [0.07, 0.05, 0], 4)
    for i in range(6):  # cage ribs, pole to pole
        w = tau * i / 6 + pi / 6
        d = V((cos(w), 0, sin(w)))
        k.sweep("copper", [V((0, 0.35 - 0.62 * cos(t), z)) + d * (0.62 * sin(t)) for t in (0.45, 0.9, pi / 2, pi - 0.9, pi - 0.45)], 0.065, 5)
    k.lathe("dark", [(-0.38, 0.34), (-0.16, 0.36)], z=z, n=10)
    k.lathe("dark", [(0.86, 0.36), (1.12, 0.26)], z=z, n=10)
    for i, (y, r) in enumerate(((-0.5, 0.42), (-0.76, 0.36), (-1.0, 0.3), (-1.22, 0.24))):  # insulator stack
        k.lathe("pink", [(y + 0.09, r * 0.7), (y, r), (y - 0.07, r * 0.8)], z=z + 0.04 * i, n=10)
    k.sweep("dark", [(0, -0.3, z), (0, -1.4, z + 0.16)], 0.16, 8)
    k.sweep("white", [(0, -1.35, z + 0.16), (0, -2.5, -0.5)], [0.09, 0], 6)
    k.ball("glow", (0, -1.95, -0.5), (0.15, 0.22, 0.15), 1)
    for i in range(3):  # lightning claws
        w = tau * i / 3 + pi / 2
        d = V((cos(w), 0, sin(w)))
        k.sweep("copper", [V((0, -1.18, -0.52)) + d * 0.2, V((0, -1.5, -0.5)) + d * 0.48, V((0, -1.95, -0.5)) + d * 0.44, V((0, -2.45, -0.5)) + d * 0.13], [0.1, 0.09, 0.075, 0], 5)
    k.sweep("copper", [(0.3 * cos(1.1 * i), 1.1 + 0.055 * i, z + 0.3 * sin(1.1 * i)) for i in range(17)], 0.055, 5)
    k.lathe("dark", [(1.05, 0.2), (2.05, 0.14)], z=z, n=8)
    k.ball("pink", (0, 2.1, z), 0.2, 1)


@weapon("Autocannon_Exotic", "Thorn Spitter", leaf="1f8f5a", jade="3fe08a", flesh="e83e6b", tooth="fff6d8", vine="14553c", glow="d8ff5e")
def thorn_spitter(k):
    shoe(k, "vine", y=0.35, l=0.9)
    k.sweep("vine", [(0, 0.35, -0.1), (0, 0.4, -0.45)], [0.2, 0.26], 7)
    k.ball("leaf", (0, 0.3, -0.72), (0.52, 0.62, 0.46), 2)
    # two jaws, gaping forwards
    for s, a in ((1, 0.34), (-1, -0.42)):
        hinge = V((0, -0.05, -0.64 + 0.08 * s))
        f = V((0, -cos(a), sin(a)))
        n = V((0, sin(a), cos(a))) * s
        for c, lift, w, l0 in (("jade", 0.12, 0.54, 0.94), ("flesh", 0.0, 0.44, 0.87)):
            rim = [(-0.1, 0.55), (0.3, 0.95), (0.75, 1.0), (1.15, 0.72), (1.4, 0.3)]
            pts = []
            for u, r in rim:
                for sx in (-1, 1):
                    pts += [hinge + f * u * l0 + V((sx * w * r, 0, 0)) + n * lift, hinge + f * u * l0 * 0.92 + V((sx * w * r * 0.55, 0, 0)) + n * (lift + (0.2 if c == "jade" else 0.05))]
            k.hull(c, pts)
        for i in range(7):  # teeth along the lip
            t = -1 + 2 * i / 6
            u, x = 1.27 - 0.75 * t * t, t * 0.52
            b = hinge + f * u + V((x, 0, 0)) + n * 0.1
            k.sweep("tooth", [b, b - n * 0.1 + f * 0.1, b - n * 0.34 + f * 0.2], [0.085, 0.07, 0], 5)
    k.lathe("vine", [(-0.1, 0.24), (-1.15, 0.17), (-1.3, 0.24)], z=-0.62, n=8)  # the tongue is the barrel
    k.sweep("glow", [(0, -1.2, -0.62), (0, -1.5, -0.6), (0, -2.3, -0.55)], [0.15, 0.13, 0], 6)
    k.sweep("vine", [(0, 0.8, -0.76), (0.14, 1.15, -0.9), (-0.1, 1.5, -0.72), (0.1, 1.85, -0.5), (0.02, 2.1, -0.72), (-0.02, 1.9, -0.9)], [0.24, 0.19, 0.15, 0.11, 0.08, 0.03], 7)
    for x, y, z, dx, dz in ((0.3, 1.1, -0.85, 1, 0.2), (-0.24, 1.35, -0.78, -1, 0.3), (0.0, 1.2, -1.02, 0.1, -1), (0.16, 1.75, -0.5, 0.7, 0.7), (0.48, 0.3, -0.95, 0.8, -0.7), (-0.48, 0.3, -0.95, -0.8, -0.7), (0, 0.45, -1.14, 0, -1)):
        d = V((dx, 0.25, dz)).normalized()
        k.sweep("tooth", [V((x, y, z)) - d * 0.12, V((x, y, z)) + d * 0.26], [0.1, 0], 5)
    for s in (-1, 1):
        k.sweep("jade", [(s * 0.3, 0.55, -0.6), (s * 0.56, 0.85, -0.42), (s * 0.7, 1.25, -0.5), (s * 0.72, 1.65, -0.78)], [0.1, 0.3, 0.24, 0], 6, sz=0.28)


@weapon("Laser_Chromatic", "Spectrum Ray", white="f7f7ff", dark="2b2d45", glowred="ff4d5e", gloworange="ff9f2e", glowyellow="ffe94a", glowgreen="4dff88", glowblue="4aa8ff", glowviolet="b45cff", glowcore="ffffff", glass="bfe6ff")
def spectrum_ray(k):
    shoe(k, "dark", y=0.4)
    k.box("white", (0, 0.4, -0.28), (0.44, 1.0, 0.3), 0.08)
    # white light in at the back
    k.sweep("dark", [(0, 1.95, -0.62), (0, 0.5, -0.62)], [0.16, 0.28], 8)
    for y, r in ((1.7, 0.36), (1.35, 0.42), (1.0, 0.48)):
        k.ring("white", (0, y, -0.62), r, r - 0.13, 0.15, 8)
    k.lathe("glowcore", [(2.05, 0), (1.93, 0.13), (1.8, 0.13)], n=8, z=-0.62)
    # the prism: one big upright triangle
    tri = [(0.75, -0.18), (-0.62, -0.18), (0.06, -1.42)]
    k.hull("glass", [(s * 0.42, y, z) for s in (-1, 1) for y, z in tri])
    for s in (-1, 1):
        for (a, b), (c, d) in zip(tri, tri[1:] + tri[:1]):
            k.sweep("dark", [(s * 0.44, a, b), (s * 0.44, c, d)], 0.075, 5)
        k.gem("glowcore", (s * 0.4, 0.06, -0.52), (s * 0.54, 0.06, -0.52), 0.2, 3, 0.5)
    # six colours out of the front, fanned
    for i, c in enumerate(("glowred", "gloworange", "glowyellow", "glowgreen", "glowblue", "glowviolet")):
        t = (i - 2.5) / 2.5
        a = V((t * 0.3, -0.42, -0.56 - 0.05 * (1 - t * t)))
        b = V((t * 0.86, -2.6 + 0.62 * t * t, -0.5 + 0.1 * t * t))
        k.gem(c, a, b, 0.15, 5, 0.3)
        k.box("white", a + (b - a) * 0.2 + V((0, 0, 0.0)), (0.27, 0.12, 0.34), 0.05, rot=(0, 0, t * 0.27))


@weapon("Laser_DarkMatter", "Graviton Beam", void="0b0814", hull="2c2147", edge="6f4bd8", glow="b77bff", hot="ff8df0", glowhot="ffd0ff")
def graviton(k):
    shoe(k, "hull", y=0.5)
    hole = V((0, -1.25, -0.62))
    k.ball("void", hole, 0.4, 2)
    q = V((0.25, 0.28, 1)).normalized()
    for R, r, c in ((0.55, 0.06, "glowhot"), (0.68, 0.055, "glow"), (0.82, 0.045, "edge")):
        k.sweep(c, [hole + (V((0, 0, 1)).rotation_difference(q) @ V((R * cos(tau * i / 18), R * sin(tau * i / 18), 0))) for i in range(18)], r, 4, closed=True, up=q, sx=1.5, sz=0.6)
    for i in range(3):  # claws that hold the hole without touching it
        w = tau * i / 3 + pi / 2
        d = V((cos(w), 0, sin(w)))
        z = V((0, 0, -0.62))
        k.sweep("hull", [z + V((0, 0.35, 0)) + d * 0.2, z + V((0, -0.35, 0)) + d * 0.62, z + V((0, -1.2, 0)) + d * 0.72, z + V((0, -2.0, 0)) + d * 0.5, z + V((0, -2.6, 0)) + d * 0.12], [0.2, 0.19, 0.15, 0.1, 0], 5)
        k.sweep("glow", [z + V((0, -0.3, 0)) + d * 0.76, z + V((0, -1.2, 0)) + d * 0.84, z + V((0, -1.9, 0)) + d * 0.62], [0, 0.06, 0], 4)
    k.lathe("hull", [(-0.3, 0.2), (0.0, 0.42), (0.7, 0.46), (0.95, 0.3)], z=-0.62, n=6)
    k.lathe("glow", [(0.28, 0.48), (0.4, 0.48)], z=-0.62, n=6)
    k.lathe("glowhot", [(-0.42, 0), (-0.28, 0.17), (-0.2, 0.17)], z=-0.62, n=6)
    # the back end is being pulled apart: loose slabs drifting off a spine of light
    k.lathe("glow", [(0.9, 0.12), (2.0, 0)], z=-0.62, n=5)
    rng = np.random.default_rng(5)
    for i in range(9):
        w, y = 2.4 * i, 1.05 + 0.1 * i
        r = 0.36 - 0.022 * i
        at = (r * cos(w), y, -0.62 + r * sin(w))
        k.box("hull" if i % 3 else "edge", at, (0.26 - 0.015 * i, 0.3, 0.2 - 0.012 * i), 0.05, rot=tuple(rng.uniform(-0.6, 0.6, 3)))


@weapon("Flak_Godly", "Divine Thunder", marble="fff8ea", shade="d9cdb8", gold="ffc42e", glow="fff27d", blue="4fb4ff", glowbolt="9fe4ff")
def divine_thunder(k):
    shoe(k, "gold", y=0.2)
    z = -0.7
    k.box("marble", (0, 0.2, -0.24), (0.5, 0.9, 0.22), 0.05)
    k.lathe("shade", [(-1.3, 0.36), (0.9, 0.42)], z=z, n=12)  # fluted column
    for i in range(10):
        w = tau * i / 10
        k.sweep("marble", [(0.37 * cos(w), -1.3, z + 0.37 * sin(w)), (0.43 * cos(w), 0.9, z + 0.43 * sin(w))], [0.09, 0.105], 5)
    for y, r, c in ((0.95, 0.56, "gold"), (1.12, 0.62, "marble"), (1.3, 0.54, "gold")):
        k.lathe(c, [(y - 0.08, r), (y + 0.08, r)], z=z, n=12)
    k.lathe("marble", [(1.36, 0.42), (1.6, 0.3), (1.8, 0)], z=z, n=8)
    # the capital is the muzzle: two scrolls either side of the bore
    k.box("marble", (0, -1.55, z + 0.38), (1.4, 0.44, 0.17), 0.05)
    k.lathe("marble", [(-1.3, 0.4), (-1.55, 0.52), (-1.8, 0.5)], z=z, n=12)
    k.ring("gold", (0, -1.86, z), 0.5, 0.3, 0.22, 12)
    k.lathe("glow", [(-1.84, 0.31), (-1.7, 0.31)], z=z, n=10)
    for s in (-1, 1):
        k.sweep("gold", [(s * (0.62 + (0.3 - 0.024 * i) * cos(0.62 * i + 1.6)), -1.56, z + 0.1 + (0.3 - 0.024 * i) * sin(0.62 * i + 1.6)) for i in range(12)], [0.1] * 9 + [0.09, 0.08, 0.06], 5)
        bolt = [(0.95, 0.2), (0.1, 0.32), (0.2, 0.1), (-0.95, -0.3), (-0.05, -0.12), (-0.15, 0.06)]
        k.plate("glowbolt", bolt, 0.12, (s * 0.6, -0.2, z), edge=0.8)
        for j, (l, h) in enumerate(((1.15, 0.46), (0.95, 0.24), (0.72, 0.03))):  # feathers
            k.plate("gold" if j == 1 else "marble", [(0, 0), (0.3, 0.16), (l, 0.1), (l * 0.85, -0.06), (0.2, -0.13)], 0.1, (s * 0.56, 1.0, z + 0.2 - 0.17 * j), x=(s * 0.32, 1, h), y=(s * 0.12, -h, 1))


@weapon("Flak_Astral", "Meteor Flak", rock="2f3a63", rock2="4a5a92", glow="ffb347", glowhot="fff0a8", star="8fd9ff", metal="c9d6f2")
def meteor(k):
    shoe(k, "metal", y=0.15)
    c = (0, 0.05, -0.72)
    k.sweep("metal", [(0, 0.15, -0.1), (0, 0.15, -0.35)], [0.26, 0.2], 6)
    k.ball("glow", c, (0.6, 0.66, 0.56), 2)
    k.shell("rock", c, (0.76, 0.86, 0.7), 0.2, 0.3, 1, 3, 0.1, lambda d: d.y < -0.85)
    k.lathe("rock2", [(-0.55, 0.5), (-0.86, 0.6), (-1.05, 0.5)], z=-0.72, n=7)
    k.lathe("metal", [(-0.95, 0.36), (-1.5, 0.36), (-1.75, 0.52), (-1.95, 0.52)], z=-0.72, n=9)
    k.ring("glow", (0, -1.97, -0.72), 0.47, 0.32, 0.12, 9)
    k.lathe("glowhot", [(-2.0, 0.2), (-1.9, 0.3)], z=-0.72, n=9)
    for i in range(7):  # burning tail
        w = tau * i / 6
        r = 0.34 if i < 6 else 0
        l = (1.95, 1.6, 2.1, 1.65, 1.9, 1.5, 2.45)[i]
        a = V((r * cos(w), 0.5, -0.72 + r * sin(w)))
        k.sweep("glowhot" if i == 6 else "glow" if i % 2 else "rock2", [a, a * 1 + V((0.1 * cos(w), 0.45, 0.1 * sin(w))), V((r * 0.7 * cos(w), l, -0.72 + r * 0.7 * sin(w)))], [0.2, 0.17, 0], 5)
    ax = V((0.45, 0.3, 1)).normalized()
    q = V((0, 0, 1)).rotation_difference(ax)
    P = [V(c) + q @ V((0.94 * cos(tau * i / 20), 0.94 * sin(tau * i / 20), 0)) for i in range(20)]
    k.sweep("star", P, 0.04, 4, closed=True, up=ax)
    for i in (2, 9, 15):
        k.gem("glowhot", P[i] - V((0, 0, 0.17)), P[i] + V((0, 0, 0.17)), 0.11, 4, 0.5)


@weapon("Laser_Ethereal", "Phantom Beam", ghost="c9fff0", veil="7fdcd0", dark="173038", iron="35505c", glow="6dffd8", glowhot="f2fff9")
def phantom(k):
    shoe(k, "iron", y=0.45)
    k.sweep("iron", [(0, 0.45, -0.1), (0, 0.45, -0.36)], 0.14, 6)
    # a ghost in flight, holding its lantern out in front
    k.sweep("ghost", [(0, -0.72, -0.62), (0, -0.58, -0.6), (0, -0.25, -0.58), (0, 0.2, -0.66), (0, 0.7, -0.76), (0.08, 1.2, -0.66), (-0.05, 1.65, -0.74), (0, 2.1, -0.5)], [0.2, 0.38, 0.5, 0.52, 0.43, 0.29, 0.16, 0], 9)
    for s in (-1, 1):
        k.ball("dark", (s * 0.19, -0.66, -0.5), (0.1, 0.1, 0.15), 1)
        k.ball("glow", (s * 0.19, -0.755, -0.49), (0.045, 0.03, 0.06), 1)
        k.sweep("ghost", [(s * 0.4, -0.05, -0.68), (s * 0.62, -0.5, -0.84), (s * 0.5, -1.05, -0.78), (s * 0.2, -1.42, -0.42)], [0.17, 0.15, 0.12, 0.1], 7)
        k.sweep("veil", [(s * 0.42, 0.25, -0.74), (s * 0.72, 0.8, -0.94), (s * 0.62, 1.3, -0.82), (s * 0.78, 1.8, -0.98)], [0.2, 0.17, 0.1, 0], 6, sz=0.5)
    k.ball("dark", (0, -0.7, -0.76), (0.1, 0.09, 0.12), 1)
    k.sweep("veil", [(0, 0.45, -1.05), (0, 1.0, -1.18), (0, 1.55, -1.02), (0, 1.95, -1.2)], [0.2, 0.17, 0.1, 0], 6, sx=0.6)
    y = -1.85
    k.sweep("iron", arc((0, -1.5, -0.16), 0.17, -60, 240, 8), 0.045, 5)
    k.sweep("iron", [(0, -1.5, -0.32), (0, y + 0.1, -0.3)], 0.06, 5)
    k.sweep("iron", [(0, y, -0.08), (0, y, -0.18), (0, y, -0.3)], [0, 0.2, 0.36], 6, up=(0, 1, 0))
    k.sweep("iron", [(0, y, -0.86), (0, y, -0.98), (0, y, -1.08)], [0.36, 0.3, 0.14], 6, up=(0, 1, 0))
    for i in range(6):
        w = tau * i / 6 + pi / 6
        k.sweep("iron", [(0.31 * cos(w), y + 0.31 * sin(w), -0.28), (0.31 * cos(w), y + 0.31 * sin(w), -0.88)], 0.045, 4)
    k.sweep("glow", [(0, y, -0.8), (0, y, -0.62), (0, y, -0.32)], [0.17, 0.21, 0], 6, up=(0, 1, 0))
    k.sweep("glowhot", [(0, y - 0.06, -0.76), (0, y - 0.08, -0.62), (0, y - 0.06, -0.45)], [0.09, 0.16, 0], 5, up=(0, 1, 0))
    k.ring("iron", (0, y - 0.36, -0.55), 0.24, 0.15, 0.2, 8)
    k.gem("glowhot", (0, y - 0.3, -0.55), (0, y - 0.75, -0.55), 0.14, 6, 0.25)


@weapon("Autocannon_Infinite", "Omega Cannon", white="fffdf5", gold="ffcf4a", dark="1c1f33", glow="59f3ff", glowhot="e8ffff", lilac="b9b4ff")
def omega(k):
    shoe(k, "dark", y=0.35)
    z = -0.68

    def eight(y, a, r, c, sq=1.0, tilt=0.16):  # a figure eight that weaves over itself
        P = []
        for i in range(28):
            t = tau * i / 28
            P.append((a * cos(t), y + tilt * sin(t) * 0.9, z + a * 0.98 * sin(t) * cos(t) * sq))
        k.sweep(c, P, r, 6, closed=True, up=(0, 1, 0))

    eight(-1.25, 0.9, 0.135, "white", 1.25)
    eight(-1.42, 0.9, 0.05, "glow", 1.25)
    eight(-0.35, 0.74, 0.09, "gold", 1.2, -0.12)
    for s in (-1, 1):  # one gun through each loop
        k.lathe("dark", [(0.5, 0.2), (-0.4, 0.2), (-1.7, 0.155)], x=s * 0.5, z=z, n=8)
        k.lathe("white", [(-1.62, 0.17), (-1.8, 0.24), (-2.2, 0.21)], x=s * 0.5, z=z, n=8)
        k.lathe("glow", [(-2.18, 0.15), (-2.3, 0.12), (-2.42, 0)], x=s * 0.5, z=z, n=8)
        for y in (-0.95, -0.5):
            k.lathe("glow", [(y, 0.205), (y - 0.08, 0.205)], x=s * 0.5, z=z, n=8)
        k.sweep("white", [(s * 0.3, 0.6, z + 0.12), (s * 0.74, 0.8, z + 0.22), (s * 0.86, 1.35, z + 0.34), (s * 0.66, 2.05, z + 0.5)], [0.12, 0.2, 0.15, 0], 5, sx=0.45)
        k.sweep("gold", [(s * 0.3, 0.7, z - 0.14), (s * 0.66, 0.95, z - 0.26), (s * 0.7, 1.4, z - 0.42), (s * 0.52, 1.9, z - 0.62)], [0.1, 0.16, 0.12, 0], 5, sx=0.45)
    k.ball("glowhot", (0, -1.3, z), 0.2, 1)
    k.lathe("white", [(0.3, 0.3), (0.55, 0.52), (1.05, 0.5), (1.3, 0.3)], z=z, n=8, sx=1.15)
    k.lathe("gold", [(0.72, 0.55), (0.86, 0.55)], z=z, n=8, sx=1.15)
    k.lathe("lilac", [(1.25, 0.32), (1.5, 0.22)], z=z, n=8)
    k.lathe("glow", [(1.45, 0.2), (1.62, 0.17), (2.1, 0)], z=z, n=8)
    k.sweep("dark", [(0, 0.4, z), (0, -1.15, z)], [0.2, 0.09], 6)
