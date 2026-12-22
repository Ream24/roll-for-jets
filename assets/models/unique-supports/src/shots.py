"""What each weapon fires: one small model per weapon, in that weapon's own colours. Nose -Y, centred on the
origin. Lasers have no bullet: theirs is the charm that rides along the beam. FX are the one-colour shapes
that muzzle blasts and hits throw around (the game tints them)."""
from designs import *
import lineup

SHOTS, FX = {}, {}


def shot(id):
    def deco(fn):
        SHOTS[id] = fn
        return fn
    return deco


def fx(name):
    def deco(fn):
        FX[name] = fn
        return fn
    return deco


def star(n, R, r, turn=90):
    return [(q * cos(a), q * sin(a)) for i in range(2 * n) for q, a in [((R, r)[i % 2], (turn + 180 * i / n) * pi / 180)]]


HEART = [(0, -0.5), (0.3, -0.2), (0.52, 0.1), (0.46, 0.38), (0.24, 0.46), (0, 0.28), (-0.24, 0.46), (-0.46, 0.38), (-0.52, 0.1), (-0.3, -0.2)]
BOLT = [(-0.12, 0.7), (0.26, 0.7), (0.08, 0.16), (0.32, 0.16), (-0.18, -0.7), (-0.02, -0.06), (-0.28, -0.06)]
FLAT = dict(x=(1, 0, 0), y=(0, 0, 1))  # a plate facing down the line of fire
SIDE = dict(x=(0, -1, 0), y=(0, 0, 1))  # a plate seen from the side, u pointing forward
TOP = dict(x=(1, 0, 0), y=(0, -1, 0))  # a plate lying flat, v pointing forward


def spikes(k, c, R, r, w, n=5, dirs=None):
    for d in dirs or [V(p).normalized() for p in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0), (1, 1, 1), (1, 1, -1), (1, -1, 1), (1, -1, -1), (-1, 1, 1), (-1, 1, -1), (-1, -1, 1), (-1, -1, -1))]:
        k.sweep(c, [d * r, d * R], [w, 0], n)


def wings(k, c, y, span, chord, z=0.0, rise=0.15, t=0.06):
    for s in (-1, 1):
        k.hull(c, [(s * 0.1, y - chord / 2, z), (s * 0.1, y + chord / 2, z), (s * span, y + chord * 0.7, z + rise), (s * span * 0.8, y - chord * 0.05, z + rise), (s * 0.1, y, z + t), (s * span * 0.6, y + chord * 0.3, z + rise * 0.6 + t)])


def fins(k, c, y, R, l, n=4, r=0.12):
    for i in range(n):
        d = polar(1, 45 + 360 * i / n)
        k.hull(c, [d * r + V((0, y - l, 0)), d * r + V((0, y + l * 0.4, 0)), d * R + V((0, y + l * 0.6, 0)), d * R + V((0, y, 0)), d * r + V((0, y, 0)) + d.cross(V((0, 1, 0))) * 0.06, d * r + V((0, y, 0)) - d.cross(V((0, 1, 0))) * 0.06])


# Autocannons ------------------------------------------------------------------------------
@shot("Autocannon_Wooden")
def _(k):
    k.ball("stone", (0, 0, 0), 0.4, 1, 0.12)
    k.sweep("band", [(0, 0.3, 0), (0.12, 0.7, 0.06), (-0.08, 1.1, 0)], [0.12, 0.08, 0], 5)


@shot("Autocannon_Common")
def _(k):
    k.ball("pea", (0, 0, 0), 0.4, 2)
    k.sweep("stalk", [(0, 0.34, 0), (0, 0.6, 0.12), (0, 0.8, 0.34)], [0.09, 0.07, 0.05], 5)
    k.gem("pod", (0, 0.45, 0.1), (0.42, 0.85, 0.22), 0.14, 4, squash=1.6)


@shot("Autocannon_Uncommon")
def _(k):  # a typewriter key, letter first
    k.lathe("cream", [(-0.2, 0.36), (0.16, 0.42)], z=0, n=12)
    k.ring("brass", (0, -0.02, 0), 0.5, 0.38, 0.34, 12)
    k.box("dark", (0, -0.24, 0.13), (0.4, 0.1, 0.1), 0.02)
    k.box("dark", (0, -0.24, -0.05), (0.11, 0.1, 0.36), 0.02)
    k.lathe("dark", [(0.14, 0.1), (0.7, 0.07)], z=0, n=6)


@shot("Autocannon_Rare")
def _(k):  # a baby shark
    k.sweep("blue", [(0, -0.75, 0), (0, -0.35, 0.02), (0, 0.15, 0), (0, 0.65, 0)], [0.06, 0.3, 0.27, 0.08], 8)
    k.sweep("belly", [(0, -0.6, -0.12), (0, -0.2, -0.16), (0, 0.4, -0.08)], [0.08, 0.22, 0.05], 7)
    k.plate("blue", [(-0.25, 0.2), (0.12, 0.22), (-0.28, 0.58)], 0.1, **SIDE)
    k.plate("blue", [(-0.5, 0), (-0.95, 0.42), (-0.8, 0), (-0.95, -0.36)], 0.1, **SIDE)
    wings(k, "blue", 0, 0.55, 0.32, -0.05, -0.12)
    k.eyes("tooth", "dark", 0.2, -0.45, 0.12, 0.09, (0.8, -0.6, 0))


@shot("Autocannon_Epic")
def _(k):  # a drill bit
    k.lathe("steel", [(-0.9, 0), (-0.1, 0.24), (0.45, 0.3)], z=0, n=8)
    k.sweep("glow", [polar(0.05 + 0.29 * t, 1080 * t, -0.85 + 1.25 * t) for t in [i / 26 for i in range(27)]], [0.03 + 0.06 * i / 26 for i in range(27)], 4)
    k.lathe("brass", [(0.42, 0.37), (0.62, 0.37)], z=0, n=8)


@shot("Autocannon_Legendary")
def _(k):  # a rail slug inside its magnetic rings
    k.lathe("iron", [(-1.2, 0), (-0.7, 0.16), (0.8, 0.16)], z=0, n=6)
    for y, r in ((-0.35, 0.3), (0.1, 0.38), (0.55, 0.46)):
        k.ring("glow", (0, y, 0), r, r - 0.09, 0.1, 10)
    fins(k, "orange", 0.7, 0.38, 0.3)


@shot("Autocannon_Mythic")
def _(k):
    k.ball("glowhot", (0, 0, 0), 0.2, 1)
    for i, c in enumerate(("pink", "orange", "glow")):
        a = pi * i / 3
        ax = V((sin(a), 0.35, cos(a)))
        k.torus(c, (0, 0, 0), 0.55, 0.045, 16, 4, axis=ax)
        q = V((0, 0, 1)).rotation_difference(ax)
        k.ball(c, q @ V((0.55 * cos(2 * i), 0.55 * sin(2 * i), 0)), 0.12, 1)


@shot("Autocannon_Exotic")
def _(k):
    k.sweep("tooth", [(0, -1.0, 0.12), (0, -0.4, 0.02), (0, 0.25, 0)], [0, 0.13, 0.24], 6)
    k.ball("flesh", (0, 0.3, 0), 0.26, 1)
    for i in range(3):
        d = polar(1, 90 + 120 * i)
        k.sweep("jade", [d * 0.12 + V((0, 0.3, 0)), d * 0.42 + V((0, 0.6, 0)), d * 0.34 + V((0, 1.0, 0))], [0.1, 0.13, 0], 5, sz=0.4)


@shot("Autocannon_Chromatic")
def _(k):  # a crayon
    k.lathe("tip", [(-0.72, 0.12), (-0.5, 0.26)], z=0, n=8)
    k.lathe("red", [(-0.9, 0.04), (-0.68, 0.14)], z=0, n=8)
    for i, c in enumerate(("orange", "yellow", "green", "blue", "violet")):
        k.lathe(c, [(-0.5 + 0.23 * i, 0.28), (-0.27 + 0.23 * i, 0.28)], z=0, n=8)


@shot("Autocannon_DarkMatter")
def _(k):
    k.ball("void", (0, 0, 0), 0.32, 2)
    k.torus("glow", (0, 0, 0), 0.52, 0.06, 16, 4, axis=(0.3, 1, 0.5))
    k.torus("edge", (0, 0, 0), 0.68, 0.035, 16, 4, axis=(-0.6, 0.6, 1))
    k.sweep("glowhot", [(0, 0.3, 0), (0, 1.0, 0)], [0.12, 0], 5)


@shot("Autocannon_Godly")
def _(k):  # the gavel
    k.lathe("gold", [(-0.55, 0.3), (-0.42, 0.34), (-0.36, 0.26), (0.36, 0.26), (0.42, 0.34), (0.55, 0.3)], z=0, n=10)
    k.lathe("walnut", [(-0.3, 0.29), (0.3, 0.29)], z=0, n=10)
    k.sweep("walnut", [(0, 0, -0.2), (0, 0, -1.05)], [0.08, 0.12], 6)
    k.ball("glow", (0, 0, -1.1), 0.15, 1)


@shot("Autocannon_Astral")
def _(k):
    k.plate("star", star(5, 0.5, 0.22), 0.2, **FLAT)
    k.sweep("glow", [(0, 0.05, 0), (0, 1.3, 0)], [0.22, 0], 5)
    for s in (-1, 1):
        k.sweep("glowhot", [(s * 0.25, 0.1, -0.05), (s * 0.1, 0.9, 0)], [0.07, 0], 4)


@shot("Autocannon_Ethereal")
def _(k):  # a haunted note
    for s in (-1, 1):
        k.ball("ghost", (s * 0.34, 0, -0.34), (0.24, 0.24, 0.18), 1)
        k.box("glow", (s * 0.34 + 0.18, 0, 0.1), (0.08, 0.1, 0.9), 0.02)
        k.ball("dark", (s * 0.34, -0.2, -0.3), 0.07, 1)
    k.hull("glow", [(x + 0.18, y, z + 0.1 * (x > 0)) for x in (-0.38, 0.38) for y in (-0.07, 0.07) for z in (0.42, 0.58)])


@shot("Autocannon_Infinite")
def _(k):
    k.loop("gold", [(0.62 * sin(t), 0.0, 0.36 * sin(2 * t)) for t in [tau * i / 24 for i in range(24)]], 0.09, 5, up=(0, 1, 0))
    k.sweep("glow", [(0, -0.75, 0), (0, -0.2, 0), (0, 0.9, 0)], [0, 0.18, 0], 6)
    for s in (-1, 1):
        k.ball("glowhot", (s * 0.36, 0, 0), 0.13, 1)


# Missiles ---------------------------------------------------------------------------------
@shot("Missiles_Common")
def _(k):
    k.lathe("red", [(-0.6, 0.24), (0.35, 0.24)], z=0, n=8)
    k.lathe("yellow", [(-1.05, 0), (-0.58, 0.32)], z=0, n=8)
    k.lathe("white", [(-0.3, 0.26), (-0.1, 0.26)], z=0, n=8)
    k.sweep("stick", [(0, -0.4, -0.28), (0, 1.8, -0.28)], 0.05, 4)


@shot("Missiles_Uncommon")
def _(k):
    k.lathe("green", [(-0.55, 0.36), (0.7, 0.36), (0.85, 0.24)], z=0, n=10)
    k.lathe("red", [(-1.15, 0.05), (-0.9, 0.24), (-0.55, 0.36)], z=0, n=10)
    k.lathe("brass", [(0.2, 0.4), (0.4, 0.4)], z=0, n=10)
    fins(k, "green", 0.65, 0.68, 0.4, 4, 0.3)


@shot("Missiles_Rare")
def _(k):  # an owl diving
    k.sweep("blue", [(0, -0.7, 0), (0, -0.35, 0), (0, 0.4, 0), (0, 0.9, 0)], [0.2, 0.38, 0.32, 0.12], 8)
    k.lathe("face", [(-0.82, 0.22), (-0.6, 0.34)], z=0.03, n=8)
    k.eyes("glow", "dark", 0.15, -0.8, 0.1, 0.13)
    k.gem("beak", (0, -0.75, -0.04), (0, -1.02, -0.12), 0.08, 4)
    wings(k, "navy", 0.1, 0.95, 0.6, 0.05, 0.22)
    for s in (-1, 1):
        k.sweep("navy", [(s * 0.2, -0.5, 0.25), (s * 0.3, -0.45, 0.52)], [0.1, 0], 4)


@shot("Missiles_Epic")
def _(k):  # an angry hornet, sting first
    k.lathe("amber", [(-0.55, 0.2), (-0.2, 0.36), (0.25, 0.32)], z=0, n=8)
    k.lathe("black", [(-0.3, 0.355), (-0.12, 0.38)], z=0, n=8)
    k.lathe("black", [(0.06, 0.37), (0.2, 0.35)], z=0, n=8)
    k.lathe("glow", [(-1.15, 0), (-0.55, 0.17)], z=0, n=6)
    k.ball("black", (0, 0.45, 0.03), 0.27, 1)
    wings(k, "wing", 0.3, 0.9, 0.36, 0.22, 0.32, 0.03)


@shot("Missiles_Legendary")
def _(k):  # a flying cobra
    P = [(0.26 * sin(5 * t), -0.6 + 2.1 * t, 0) for t in [i / 12 for i in range(13)]]
    k.sweep("snake", P, [0.17 * (1 - 0.9 * i / 12) + 0.02 for i in range(13)], 6)
    k.hull("back", [(0, -0.95, 0.02), (0.3, -0.62, 0), (-0.3, -0.62, 0), (0.2, -0.2, 0), (-0.2, -0.2, 0), (0, -0.55, 0.16), (0, -0.55, -0.1)])
    k.eyes("glow", "dark", 0.13, -0.85, 0.09, 0.07)
    for s in (-1, 1):
        k.sweep("fang", [(s * 0.08, -0.88, -0.05), (s * 0.08, -1.05, -0.26)], [0.05, 0], 4)


@shot("Missiles_Mythic")
def _(k):  # a jellyfish
    k.sweep("bell", [(0, -0.75, 0), (0, -0.6, 0), (0, -0.2, 0), (0, 0.05, 0)], [0.12, 0.36, 0.52, 0.5], 10)
    k.torus("rim", (0, 0.05, 0), 0.48, 0.08, 10, 5)
    k.ball("glowhot", (0, 0.1, 0), 0.24, 1)
    for i in range(6):
        d = polar(0.34, 60 * i)
        k.sweep("glow", [d + V((0, 0.05, 0)), d * 1.2 + V((0, 0.55, 0)), d * 0.7 + V((0, 1.0, 0)), d * 1.0 + V((0, 1.5, 0))], [0.08, 0.07, 0.05, 0], 4)


@shot("Missiles_Exotic")
def _(k):  # a bamboo dart
    for y in (-0.5, -0.02, 0.46):
        k.lathe("bamboo", [(y, 0.2), (y + 0.42, 0.2)], z=0, n=7)
        k.lathe("node", [(y + 0.4, 0.24), (y + 0.5, 0.24)], z=0, n=7)
    k.lathe("jade", [(-1.2, 0), (-0.75, 0.24), (-0.5, 0.16)], z=0, n=5)
    for i in range(3):
        d = polar(1, 90 + 120 * i)
        k.gem("leaf", d * 0.15 + V((0, 0.55, 0)), d * 0.6 + V((0, 1.3, 0)), 0.16, 4, squash=0.3)


@shot("Missiles_Chromatic")
def _(k):  # a paper crane
    k.hull("white", [(0, -0.45, 0), (0, 0.45, 0), (0.18, 0, 0.1), (-0.18, 0, 0.1), (0, 0, -0.28)])
    k.hull("red", [(0, -0.3, 0), (0.05, -0.4, -0.1), (-0.05, -0.4, -0.1), (0, -1.05, 0.5), (0, -0.98, 0.36)])
    k.hull("yellow", [(0, -1.02, 0.5), (0.04, -0.96, 0.4), (-0.04, -0.96, 0.4), (0, -1.25, 0.36)])
    k.hull("violet", [(0, 0.3, 0), (0.05, 0.4, -0.1), (-0.05, 0.4, -0.1), (0, 1.1, 0.5)])
    for s, c in ((-1, "blue"), (1, "green")):
        k.hull(c, [(s * 0.05, -0.3, 0.05), (s * 0.05, 0.35, 0.05), (s * 0.1, 0, 0.16), (s * 1.0, 0.3, 0.55), (s * 0.95, 0.35, 0.5)])


@shot("Missiles_DarkMatter")
def _(k):  # a small anglerfish
    k.sweep("skin", [(0, -0.55, 0), (0, -0.2, 0), (0, 0.4, 0), (0, 0.75, 0)], [0.36, 0.46, 0.28, 0.08], 8)
    k.lathe("gum", [(-0.6, 0.3), (-0.5, 0.3)], z=0, n=8)
    for i in range(8):
        d = polar(0.3, 45 * i)
        k.sweep("tooth", [d + V((0, -0.55, 0)), d * 0.75 + V((0, -0.85, 0))], [0.07, 0], 4)
    k.sweep("fin", [(0, 0, 0.42), (0, -0.5, 0.85), (0, -1.0, 0.65)], [0.06, 0.04, 0.03], 4)
    k.ball("glowhot", (0, -1.05, 0.58), 0.16, 1)
    k.plate("fin", [(-0.65, 0), (-1.2, 0.5), (-1.0, 0), (-1.2, -0.5)], 0.08, **SIDE)
    wings(k, "fin", 0.15, 0.8, 0.35, 0, -0.1)


@shot("Missiles_Godly")
def _(k):  # a javelin
    k.sweep("ivory", [(0, -0.7, 0), (0, 1.7, 0)], [0.09, 0.07], 6)
    k.gem("gold", (0, -1.7, 0), (0, -0.6, 0), 0.24, 4, 0.7)
    k.ball("glow", (0, -0.58, 0), 0.17, 1)
    for i in range(4):
        d = polar(1, 45 + 90 * i)
        feather(k, "blue" if i % 2 else "ivory", d * 0.06 + V((0, 0.9, 0)), d * 0.42 + V((0, 1.9, 0)), 0.14)


@shot("Missiles_Astral")
def _(k):  # a comet
    k.ball("ice", (0, -0.4, 0), 0.42, 1, 0.14, 3)
    k.sweep("glow", [(0, -0.35, 0), (0, 0.1, 0), (0, 1.8, 0)], [0.4, 0.34, 0], 7)
    for i in range(5):
        d = polar(0.36, 72 * i)
        k.sweep("glowhot", [d + V((0, -0.3, 0)), d * 1.15 + V((0, 1.0, 0))], [0.1, 0], 4)


@shot("Missiles_Ethereal")
def _(k):  # a screaming spirit
    k.sweep("ghost", [(0, -0.75, 0), (0, -0.5, 0), (0, 0, 0), (0.1, 0.6, 0.05), (-0.1, 1.1, 0), (0.05, 1.7, 0.05)], [0.18, 0.4, 0.42, 0.3, 0.16, 0], 8)
    for s in (-1, 1):
        k.ball("dark", (s * 0.17, -0.72, 0.1), (0.1, 0.08, 0.13), 1)
        k.sweep("veil", [(s * 0.35, -0.1, -0.1), (s * 0.7, -0.45, -0.05), (s * 0.75, -0.75, 0.05)], [0.12, 0.09, 0.04], 5)
    k.ball("dark", (0, -0.76, -0.17), (0.09, 0.08, 0.14), 1)


@shot("Missiles_Infinite")
def _(k):  # an hourglass
    k.lathe("glass", [(-0.6, 0.4), (-0.4, 0.38), (0, 0.08), (0.4, 0.38), (0.6, 0.4)], z=0, n=10)
    k.lathe("gold", [(-0.78, 0.36), (-0.6, 0.5)], z=0, n=10)
    k.lathe("gold", [(0.6, 0.5), (0.78, 0.44)], z=0, n=10)
    k.lathe("glow", [(-1.35, 0), (-0.75, 0.24)], z=0, n=6)
    for i in range(3):
        d = polar(0.45, 120 * i)
        k.sweep("gold", [d + V((0, -0.65, 0)), d + V((0, 0.65, 0))], 0.05, 4)


# Lasers: what rides the beam --------------------------------------------------------------
@shot("Laser_Common")
def _(k):  # a moth in the lamplight
    k.sweep("arm", [(0, -0.3, 0), (0, 0, 0), (0, 0.4, 0)], [0.07, 0.13, 0.04], 6)
    wings(k, "white", 0.0, 0.62, 0.42, 0.03, 0.2, 0.03)
    wings(k, "glow", 0.25, 0.42, 0.3, 0.0, 0.05, 0.03)


@shot("Laser_Uncommon")
def _(k):
    k.plate("heart", HEART, 0.34, edge=0.7, **FLAT)
    k.plate("shine", [(u * 0.3 - 0.2, v * 0.3 + 0.2) for u, v in HEART], 0.42, **FLAT)


@shot("Laser_Rare")
def _(k):  # charging chevrons
    for y in (-0.45, 0.0, 0.45):
        for s in (-1, 1):
            k.sweep("glow" if y else "blue", [(0, y - 0.25, 0), (s * 0.5, y + 0.2, 0)], [0.1, 0.05], 4)


@shot("Laser_Epic")
def _(k):  # a snowflake
    for i in range(6):
        d = polar(1, 60 * i + 30)
        k.sweep("frost", [d * 0.05, d * 0.62], [0.07, 0.04], 4)
        for t in (-1, 1):
            e = polar(1, 60 * i + 30 + 50 * t)
            k.sweep("glow", [d * 0.34, d * 0.34 + e * 0.22], [0.05, 0.02], 4)


@shot("Laser_Legendary")
def _(k):  # a small sun
    k.ball("glow", (0, 0, 0), (0.3, 0.2, 0.3), 1)
    for i in range(10):
        d = polar(1, 36 * i)
        k.gem("petal" if i % 2 else "petal2", d * 0.26, d * (0.66 if i % 2 else 0.54), 0.12, 4)


@shot("Laser_Mythic")
def _(k):
    k.ball("glow", (0, 0, 0), 0.26, 1)
    for i in range(5):
        d, e = polar(1, 72 * i), polar(1, 72 * i + 90)
        k.sweep("pink" if i % 2 else "white", [d * 0.2, d * 0.38 + e * 0.12, d * 0.48 - e * 0.06, d * 0.7 + e * 0.04], [0.06, 0.05, 0.04, 0], 4)


@shot("Laser_Exotic")
def _(k):  # the dragon's pearl in flames
    k.ball("jade", (0, -0.1, 0), 0.27, 2)
    for i in range(5):
        d = polar(1, 72 * i + 18)
        k.sweep("glow" if i % 2 else "mane", [d * 0.2, d * 0.42 + V((0, 0.35, 0)), d * 0.3 + V((0, 0.85, 0))], [0.12, 0.1, 0], 5)


@shot("Laser_Chromatic")
def _(k):  # a prism
    k.plate("glass", [(0, 0.5), (0.46, -0.3), (-0.46, -0.3)], 0.5, edge=0.95, **FLAT)
    for i, c in enumerate(("glowred", "glowyellow", "glowgreen", "glowviolet")):
        k.sweep(c, [(-0.24 + 0.16 * i, 0.22, -0.14), (-0.5 + 0.33 * i, 0.9, -0.14)], [0.06, 0.03], 4)


@shot("Laser_DarkMatter")
def _(k):  # a black hole
    k.ball("void", (0, 0, 0), 0.3, 2)
    k.ring("glow", (0, 0, 0), 0.62, 0.38, 0.05, 16, (0.35, 1, 0.35))
    k.torus("hot", (0, 0, 0), 0.36, 0.04, 14, 4, (0.35, 1, 0.35))


@shot("Laser_Godly")
def _(k):  # a halo
    k.torus("gold", (0, 0, 0), 0.52, 0.075, 18, 5)
    k.torus("glowhot", (0, 0, 0), 0.4, 0.03, 18, 4)


@shot("Laser_Astral")
def _(k):  # a crescent holding a star
    out = arc((0, 0, 0), 0.55, 50, 310, 12)
    inn = arc((0.2, 0, 0), 0.42, 62, 298, 12)[::-1]
    for a, b, c, d in zip(out, out[1:], inn[::-1], inn[::-1][1:]):
        k.hull("moon", [(p[0], y, p[2]) for p in (a, b, c, d) for y in (-0.09, 0.09)])
    k.plate("glow", [(u + 0.22, v) for u, v in star(5, 0.27, 0.12)], 0.14, **FLAT)


@shot("Laser_Ethereal")
def _(k):  # a will-o'-the-wisp
    k.sweep("ghost", [(0, -0.4, 0), (0, -0.15, 0), (0.05, 0.3, 0.08), (0, 0.9, 0)], [0.12, 0.3, 0.2, 0], 7)
    for s in (-1, 1):
        k.ball("dark", (s * 0.12, -0.38, 0.04), 0.06, 1)
    k.torus("glow", (0, 0, 0), 0.45, 0.03, 12, 4)


@shot("Laser_Infinite")
def _(k):  # the omega
    k.sweep("gold", arc((0, 0, 0.08), 0.42, -58, 238, 14), 0.075, 5, up=(0, 1, 0))
    for s in (-1, 1):
        k.box("gold", (s * 0.36, 0, -0.3), (0.32, 0.14, 0.12), 0.03)
    k.gem("glow", (0, -0.35, 0.05), (0, 0.35, 0.05), 0.16, 6, 0.5)


# Flak -------------------------------------------------------------------------------------
@shot("Flak_Common")
def _(k):
    k.lathe("cork", [(-0.42, 0.3), (0.38, 0.4)], z=0, n=9)
    k.lathe("red", [(-0.05, 0.4), (0.12, 0.42)], z=0, n=9)
    k.sweep("string", [(0, 0.36, 0), (0.18, 0.8, 0.05), (-0.16, 1.2, -0.05), (0.08, 1.6, 0)], 0.04, 4)


@shot("Flak_Uncommon")
def _(k):  # a round bomb with a lit fuse
    k.ball("dark", (0, 0, 0), 0.48, 2)
    k.lathe("brass", [(0.4, 0.2), (0.58, 0.18)], z=0, n=8)
    k.sweep("rope", [(0, 0.55, 0), (0.06, 0.8, 0.1), (0, 1.0, 0.2)], 0.05, 4)
    spikes(k, "glow", 0.24, 0.02, 0.05, 4)
    k.solids["glow"] = [([(x, y + 1.05, z + 0.22) for x, y, z in v], f) for v, f in k.solids["glow"]]


@shot("Flak_Rare")
def _(k):  # a pufferfish
    k.ball("yellow", (0, 0, 0), 0.46, 2)
    spikes(k, "spike", 0.68, 0.4, 0.08, 4)
    k.eyes("white", "dark", 0.2, -0.4, 0.17, 0.13)
    k.torus("lip", (0, -0.46, -0.1), 0.1, 0.05, 8, 4)


@shot("Flak_Epic")
def _(k):  # a bundle of nails
    for i in range(7):
        d = polar(0.2, 60 * i) if i else V((0, 0, 0))
        k.sweep("nail", [d * 1.5 + V((0, -0.95, 0)), d * 1.15 + V((0, -0.55, 0)), d + V((0, 0.5, 0))], [0, 0.07, 0.07], 5)
        k.lathe("head", [(0.48, 0.13), (0.58, 0.13)], x=d.x, z=d.z, n=6)
    k.ring("glow", (0, 0.05, 0), 0.36, 0.27, 0.16, 8)


@shot("Flak_Legendary")
def _(k):  # a drum with thunder inside
    k.lathe("red", [(-0.36, 0.42), (0, 0.5), (0.36, 0.42)], z=0, n=10)
    for y in (-0.36, 0.36):
        k.ring("gold", (0, y, 0), 0.48, 0.38, 0.12, 10)
    k.lathe("hide", [(-0.44, 0.39), (0.44, 0.39)], z=0, n=10)
    k.plate("glow", [(u * 0.55, v * 0.45) for u, v in BOLT], 0.12, at=(0, -0.48, 0), **FLAT)


@shot("Flak_Mythic")
def _(k):
    k.ball("glowhot", (0, 0, 0), 0.32, 1)
    spikes(k, "pink", 0.85, 0.2, 0.15, 4)
    k.shell("crust", (0, 0, 0), 0.42, 0.3, 0.2)


@shot("Flak_Exotic")
def _(k):  # a lotus bud
    for r, l, n, c in ((0.3, 1.0, 5, "petal"), (0.42, 0.7, 5, "petal2")):
        for i in range(n):
            d = polar(1, 360 * i / n + (36 if c == "petal2" else 0))
            k.sweep(c, [V((0, 0.4, 0)), d * r + V((0, 0.4 - l * 0.45, 0)), d * r * 0.35 + V((0, 0.4 - l, 0))], [0.1, 0.2, 0], 5, sz=0.4)
    k.ball("glow", (0, 0, 0), 0.24, 1)
    k.sweep("jade", [(0, 0.35, 0), (0, 0.85, 0)], [0.22, 0.05], 6)


@shot("Flak_Chromatic")
def _(k):  # a mirror ball
    k.ball("silver", (0, 0, 0), 0.44, 1)
    cs = ("red", "yellow", "green", "blue", "violet", "orange")
    for i in range(24):
        z = 1 - 2 * (i + 0.5) / 24
        a = i * 2.39996
        d = V((cos(a) * (1 - z * z) ** 0.5, sin(a) * (1 - z * z) ** 0.5, z))
        q = d.to_track_quat("Z", "Y").to_euler()
        k.box(cs[i % 3 * 2], d * 0.44, (0.17, 0.17, 0.1), 0.02, tuple(q))


@shot("Flak_DarkMatter")
def _(k):  # a morning star
    k.ball("iron", (0, 0, 0), 0.4, 1)
    spikes(k, "spike", 0.82, 0.3, 0.12, 4)
    k.torus("glow", (0, 0, 0), 0.44, 0.05, 14, 4, (0.4, 1, 0.2))
    for i in range(3):
        k.torus("edge", (0, 0.6 + 0.24 * i, 0), 0.13, 0.035, 8, 4, (1, 0, 0) if i % 2 else (0, 0, 1))


@shot("Flak_Godly")
def _(k):  # Zeus's bolt
    for a in (0, 90):
        r = a * pi / 180
        k.plate("glow" if a else "gold", [(-v * 1.5, u) for u, v in BOLT], 0.16, x=(0, -1, 0), y=(sin(r), 0, cos(r)))
    k.ring("marble", (0, 0, 0), 0.3, 0.2, 0.2, 8)


@shot("Flak_Astral")
def _(k):
    k.ball("glowhot", (0, 0, 0), 0.38, 1)
    k.shell("rock", (0, 0, 0), 0.5, 0.14, 0.3, 1, 4, 0.12)
    for i in range(4):
        d = polar(0.3, 90 * i + 20)
        k.sweep("glow", [d + V((0, 0.2, 0)), d * 1.2 + V((0, 0.7, 0)), d * 0.5 + V((0, 1.3, 0))], [0.16, 0.12, 0], 5)


@shot("Flak_Ethereal")
def _(k):  # a brewed skull
    k.ball("bone", (0, 0, 0.08), (0.42, 0.44, 0.4), 2)
    k.box("bone", (0, -0.2, -0.32), (0.42, 0.42, 0.3), 0.07, top=1.2)
    for s in (-1, 1):
        k.ball("glow", (s * 0.17, -0.38, 0.06), (0.12, 0.09, 0.14), 1)
        k.sweep("glow", [(s * 0.2, 0.3, 0.1), (s * 0.3, 0.8, 0.2), (s * 0.12, 1.2, 0.1)], [0.16, 0.1, 0], 5)
    for x in (-0.12, 0, 0.12):
        k.box("dark", (x, -0.42, -0.36), (0.03, 0.04, 0.16), 0.01)


@shot("Flak_Infinite")
def _(k):  # a bottled storm
    k.frame("gold", (0, 0, 0), 0.8, 0.055, (0.6, 0.6, 0))
    k.ball("cloud2", (0, 0, 0), 0.3, 1, 0.12)
    k.ball("cloud", (0.16, 0.1, 0.12), 0.22, 1, 0.12)
    k.plate("glow", [(u * 0.8, v * 0.8) for u, v in BOLT], 0.12, **FLAT)


# Drones -----------------------------------------------------------------------------------
@shot("Drone_Common")
def _(k):  # a suction dart
    k.lathe("red", [(-0.75, 0.3), (-0.55, 0.2), (-0.45, 0.08)], z=0, n=9)
    k.lathe("cream", [(-0.5, 0.08), (0.45, 0.08)], z=0, n=6)
    fins(k, "blue", 0.45, 0.28, 0.3, 3, 0.05)


@shot("Drone_Uncommon")
def _(k):  # a glance
    k.sweep("white", [(0, -0.3, 0), (0, 0, 0), (0, 0.8, 0)], [0.2, 0.3, 0], 8)
    k.ring("mint", (0, -0.28, 0), 0.22, 0.1, 0.12, 10)
    k.ball("glow", (0, -0.32, 0), 0.12, 1)


@shot("Drone_Rare")
def _(k):  # a pearl on the half shell
    k.ball("glow", (0, -0.15, 0), 0.22, 1)
    for i in range(7):
        a = (-60 + 20 * i) * pi / 180
        for s in (-1, 1):
            k.sweep("shell" if i % 2 else "stripe", [(0, 0.45, s * 0.06), (0.32 * sin(a), 0.1, s * 0.26), (0.5 * sin(a), -0.2 * cos(a), s * 0.3)], [0.06, 0.09, 0.06], 4)


@shot("Drone_Epic")
def _(k):  # a barbed sting
    k.sweep("glow", [(0, -0.9, 0), (0, -0.3, 0), (0, 0.1, 0)], [0, 0.14, 0.18], 5)
    k.ball("edge", (0, 0.2, 0), 0.24, 1)
    for i in range(3):
        d = polar(1, 90 + 120 * i)
        k.sweep("steel", [d * 0.1 + V((0, -0.3, 0)), d * 0.36 + V((0, 0.05, 0))], [0.07, 0], 4)


@shot("Drone_Legendary")
def _(k):  # a steel feather
    k.plate("gold", [(0, 1.0), (0.2, 0.45), (0.24, -0.1), (0.1, -0.6), (-0.1, -0.6), (-0.24, -0.1), (-0.2, 0.45)], 0.12, **TOP)
    k.sweep("glow", [(0, -0.9, 0.05), (0, 0.95, 0.05)], [0.03, 0.05], 4)
    k.plate("brown", [(0, 0.98), (0.14, 0.6), (-0.14, 0.6)], 0.16, **TOP)


@shot("Drone_Mythic")
def _(k):  # a gliding manta spark
    k.hull("pink", [(0, -0.5, 0), (0.75, 0.15, 0.12), (-0.75, 0.15, 0.12), (0, 0.35, 0), (0, -0.05, 0.16)])
    k.sweep("glow", [(0, 0.25, 0), (0.05, 0.7, 0), (0, 1.15, 0)], [0.08, 0.05, 0], 4)
    for s in (-1, 1):
        k.ball("glowhot", (s * 0.2, -0.22, 0.09), 0.08, 1)


@shot("Drone_Exotic")
def _(k):  # a glowing seed
    k.sweep("glow", [(0, -0.45, 0), (0, -0.15, 0), (0, 0.5, 0)], [0.1, 0.26, 0], 7)
    for s in (-1, 1):
        k.gem("wing", (s * 0.12, 0, 0.06), (s * 0.55, 0.6, 0.24), 0.15, 4, squash=0.3)
    k.sweep("horn", [(0, -0.4, 0), (0, -0.75, 0.12)], [0.09, 0], 5)


@shot("Drone_Chromatic")
def _(k):  # a butterfly
    k.sweep("dark", [(0, -0.35, 0), (0, 0.35, 0)], [0.07, 0.04], 5)
    for s, a, b in ((-1, "red", "yellow"), (1, "blue", "green")):
        k.hull(a, [(s * 0.05, -0.2, 0), (s * 0.6, -0.5, 0.3), (s * 0.65, -0.1, 0.32), (s * 0.05, 0.05, 0), (s * 0.3, -0.2, 0.2)])
        k.hull(b, [(s * 0.05, 0.02, 0), (s * 0.45, 0.1, 0.2), (s * 0.36, 0.45, 0.16), (s * 0.05, 0.15, 0), (s * 0.2, 0.2, 0.15)])


@shot("Drone_DarkMatter")
def _(k):  # a sonic screech
    for i, (r, c) in enumerate(((0.26, "glow"), (0.44, "edge"), (0.62, "glow"))):
        k.sweep(c, [(x, 0.3 * i - 0.3 - 0.25 * sin((a + 10) * pi / 180) * 0, z) for a, (x, _, z) in zip(range(0, 13), arc((0, 0, 0), r, 200, 340, 12))], [0.02 + 0.06 * sin(pi * j / 12) for j in range(13)], 4, up=(0, 1, 0))
        k.sweep(c, [(x, 0.3 * i - 0.3, z) for x, _, z in arc((0, 0, 0), r, 20, 160, 12)], [0.02 + 0.06 * sin(pi * j / 12) for j in range(13)], 4, up=(0, 1, 0))


@shot("Drone_Godly")
def _(k):  # an angel's arrow
    k.sweep("gold", [(0, -0.5, 0), (0, 0.7, 0)], 0.05, 5)
    k.plate("glowhot", [(u * 0.5, v * -0.55) for u, v in HEART], 0.2, at=(0, -0.65, 0), **TOP)
    for s in (-1, 1):
        for y in (0.35, 0.6):
            feather(k, "ivory", (0, y, 0), (s * 0.36, y + 0.4, 0.04), 0.09)


@shot("Drone_Astral")
def _(k):  # a spout of stars
    k.sweep("glow", [(0, -0.5, 0), (0, -0.2, 0), (0, 0.5, 0)], [0.12, 0.26, 0], 7)
    for i in range(3):
        d = polar(0.42, 120 * i + 30)
        k.plate("star", [(u + d.x, v + d.z) for u, v in star(5, 0.18, 0.08)], 0.12, at=(0, 0.15 * i, 0), **FLAT)


@shot("Drone_Ethereal")
def _(k):  # a thrown scythe blade
    o = arc((0, 0, 0), 0.75, 20, 175, 10, "xy")
    i = arc((0, 0.16, 0), 0.6, 20, 175, 10, "xy")
    for n, (a, b, c, d) in enumerate(zip(o, o[1:], i, i[1:])):
        k.hull("steel", [(p[0], -p[1] + 0.35, z * (0.3 + 0.07 * n)) for p in (a, b, c, d) for z in (-0.07, 0.07)])
    k.sweep("glow", [(p[0], -p[1] + 0.33, 0) for p in o], [0.02 + 0.004 * j for j in range(11)], 4)
    k.lathe("bone", [(0.3, 0.1), (0.6, 0.1)], x=0.7, z=0, n=6)


@shot("Drone_Infinite")
def _(k):  # dragon fire biting its own tail
    P = arc((0, 0, 0), 0.45, 100, 430, 16)
    k.sweep("gold", P, [0.03 + 0.09 * j / 16 for j in range(17)], 5, up=(0, 1, 0))
    k.ball("glow", (0, 0, 0), 0.22, 1)
    k.sweep("glowhot", [(0, 0.1, 0), (0, 0.8, 0)], [0.16, 0], 5)


# Point defense ----------------------------------------------------------------------------
@shot("PointDefense_Common")
def _(k):  # a thrown saucepan
    k.sweep("copper", [(0, 0, -0.18), (0, 0, 0.12)], [0.36, 0.42], 10)
    k.ring("tin", (0, 0, 0.14), 0.48, 0.38, 0.08, 10, (0, 0, 1))
    k.sweep("wood", [(0, 0.38, 0.1), (0, 1.1, 0.16)], [0.07, 0.09], 5)


@shot("PointDefense_Uncommon")
def _(k):  # the cuckoo itself
    k.sweep("bird", [(0, -0.4, 0.05), (0, 0, 0), (0, 0.55, 0.05)], [0.2, 0.26, 0.05], 7)
    k.gem("beak", (0, -0.45, 0.06), (0, -0.85, 0.04), 0.1, 4, 0.2)
    wings(k, "bird", 0, 0.65, 0.35, 0.05, 0.3)
    k.eyes("face", "dark", 0.13, -0.48, 0.13, 0.08)
    k.sweep("glow", [(0, 0.4, 0), (0, 1.0, 0)], [0.12, 0], 5)


@shot("PointDefense_Rare")
def _(k):  # a burst of three rounds
    for i in range(3):
        d = polar(0.2, 90 + 120 * i)
        k.lathe("steel", [(-0.5 + 0.2 * i, 0), (-0.2 + 0.2 * i, 0.1), (0.1 + 0.2 * i, 0.1)], x=d.x, z=d.z, n=6)
        k.lathe("glow", [(0.1 + 0.2 * i, 0.08), (0.6 + 0.2 * i, 0)], x=d.x, z=d.z, n=5)


@shot("PointDefense_Epic")
def _(k):  # a Spartan spear
    k.sweep("light", [(0, -0.4, 0), (0, 1.1, 0)], 0.055, 5)
    k.gem("bronze", (0, -1.1, 0), (0, -0.3, 0), 0.18, 4, 0.65)
    k.sweep("plume", [(0, -0.3, 0), (0, -0.1, 0), (0, 0.15, 0)], [0.1, 0.19, 0.05], 7)


@shot("PointDefense_Legendary")
def _(k):  # a tennis ball
    k.ball("glow", (0, 0, 0), 0.38, 2)
    k.loop("white", [V((cos(t) + 0.45 * cos(3 * t), sin(t) - 0.45 * sin(3 * t), 1.34 * sin(2 * t) * 0.72)).normalized() * 0.375 for t in [tau * i / 32 for i in range(32)]], 0.035, 4)


@shot("PointDefense_Mythic")
def _(k):  # a throwing fan
    for i in range(7):
        a = (-66 + 22 * i) * pi / 180
        d = V((sin(a), -cos(a), 0))
        e = V((cos(a), sin(a), 0))
        k.hull("pink" if i % 2 else "rose", [d * 0.15 + V((0, 0.35, 0)), d * 0.85 + e * 0.16 + V((0, 0.35, 0.03)), d * 0.85 - e * 0.16 + V((0, 0.35, -0.03)), d * 0.8 + V((0, 0.35, 0.08))])
    k.ball("glow", (0, 0.35, 0), 0.12, 1)


@shot("PointDefense_Exotic")
def _(k):  # a spinning shell
    k.sweep("shell", [(0, 0, -0.08), (0, 0, 0.1), (0, 0, 0.3)], [0.5, 0.44, 0.18], 6)
    k.ring("rim", (0, 0, -0.04), 0.58, 0.44, 0.12, 6, (0, 0, 1))
    k.sweep("glow", [(0, 0, 0.26), (0, 0, 0.36)], [0.16, 0.12], 6)


@shot("PointDefense_Chromatic")
def _(k):  # a pane of stained glass
    P = star(6, 0.6, 0.52, 0)
    for i, c in enumerate(("glowred", "gloworange", "glowyellow", "glowgreen", "glowblue", "glowviolet")):
        a, b, d = P[2 * i], P[2 * i + 1], P[(2 * i + 2) % 12]
        k.hull(c, [(p[0] * q, y, p[1] * q) for p in (a, b, d) for q in (0.93, 0.25) for y in (-0.05, 0.05)])
    k.ring("lead", (0, 0, 0), 0.65, 0.55, 0.14, 12)


@shot("PointDefense_DarkMatter")
def _(k):  # slivers of mirror
    for i, (x, z, l, c) in enumerate(((0, 0, 0.9, "shard2"), (0.26, 0.16, 0.6, "shard"), (-0.24, 0.12, 0.65, "shard"), (0.05, -0.26, 0.55, "glow"))):
        k.gem(c, (x, -l, z), (x, l * 0.7, z), 0.13, 3, 0.4)


@shot("PointDefense_Godly")
def _(k):  # a thrown round shield
    k.lathe("gold", [(-0.16, 0.16), (-0.08, 0.42), (0.02, 0.54), (0.06, 0.54)], z=0, n=12)
    k.ring("ivory", (0, -0.08, 0), 0.42, 0.32, 0.14, 12)
    k.plate("glow", star(4, 0.3, 0.1), 0.14, at=(0, -0.2, 0), **FLAT)


@shot("PointDefense_Astral")
def _(k):  # an astrolabe wheel
    k.gear("brass", (0, 0, 0), 0.56, 0.12, 8, hole=0.36)
    k.torus("glow", (0, 0, 0), 0.32, 0.035, 14, 4, (0.7, 1, 0))
    k.plate("star", star(5, 0.24, 0.1), 0.14, **FLAT)


@shot("PointDefense_Ethereal")
def _(k):  # the mask
    k.sweep("mask", [(0, -0.2, 0), (0, -0.1, 0), (0, 0.08, 0)], [0.2, 0.36, 0.42], 8, sx=0.8, sz=1.15)
    for s in (-1, 1):
        k.ball("glow", (s * 0.13, -0.2, 0.1), (0.09, 0.05, 0.06), 1)
        k.sweep("ribbon2", [(s * 0.3, 0.06, 0.1), (s * 0.45, 0.6, 0.2), (s * 0.3, 1.1, 0.05)], [0.07, 0.06, 0], 4)
    k.ball("dark", (0, -0.21, -0.18), (0.08, 0.05, 0.1), 1)


@shot("PointDefense_Infinite")
def _(k):  # a cube inside a cube
    k.frame("gold", (0, 0, 0), 0.8, 0.045, (0.5, 0.3, 0.2))
    k.frame("lilac", (0, 0, 0), 0.5, 0.035, (0, 0.8, 0.6))
    k.box("glow", (0, 0, 0), (0.24, 0.24, 0.24), 0.03, (0.4, 0.4, 0.4))


# Effect shapes ----------------------------------------------------------------------------
W = "w"


@fx("Flash")
def _(k):  # a muzzle star, thrown forward
    for i in range(8):
        d = polar(1, 45 * i)
        k.sweep(W, [d * 0.1, d * (0.75 if i % 2 else 0.5) + V((0, -0.35, 0))], [0.16, 0], 4)
    k.sweep(W, [(0, 0.1, 0), (0, -0.2, 0), (0, -1.2, 0)], [0.22, 0.28, 0], 6)


@fx("Ring")
def _(k):
    k.torus(W, (0, 0, 0), 0.46, 0.05, 20, 4)


@fx("Ball")
def _(k):
    k.ball(W, (0, 0, 0), 0.5, 2)


@fx("Star")
def _(k):
    k.plate(W, star(5, 0.5, 0.22), 0.2, **FLAT)


@fx("Petal")
def _(k):
    k.sweep(W, [(0, -0.5, 0), (0, 0, 0.1), (0, 0.5, 0)], [0, 0.26, 0], 6, sz=0.3)


@fx("Leaf")
def _(k):
    k.plate(W, [(0, 0.55), (0.2, 0.2), (0.22, -0.15), (0.06, -0.4), (0.04, -0.6), (-0.04, -0.6), (-0.06, -0.4), (-0.22, -0.15), (-0.2, 0.2)], 0.1, **TOP)


@fx("Shard")
def _(k):
    k.gem(W, (0, -0.5, 0), (0, 0.4, 0), 0.2, 3, 0.4)


@fx("Feather")
def _(k):
    feather(k, W, (0, -0.5, 0), (0, 0.55, 0.12), 0.2)


@fx("Heart")
def _(k):
    k.plate(W, HEART, 0.3, edge=0.7, **FLAT)


@fx("Bolt")
def _(k):
    k.plate(W, BOLT, 0.14, **FLAT)


@fx("Splat")
def _(k):
    k.ball(W, (0, 0, 0), (0.3, 0.3, 0.22), 1)
    for i in range(5):
        k.ball(W, polar(0.38, 72 * i), 0.12 + 0.03 * (i % 2), 1)


@fx("Nail")
def _(k):
    k.sweep(W, [(0, -0.6, 0), (0, -0.4, 0), (0, 0.4, 0)], [0, 0.06, 0.06], 5)
    k.lathe(W, [(0.38, 0.15), (0.48, 0.15)], z=0, n=6)


@fx("Cog")
def _(k):
    k.gear(W, (0, 0, 0), 0.5, 0.18, 8)


@fx("Flake")
def _(k):
    for i in range(3):
        d = polar(0.5, 60 * i)
        k.sweep(W, [-d, d], [0.05, 0.05], 4)


@fx("Note")
def _(k):
    k.ball(W, (-0.1, 0, -0.32), (0.22, 0.14, 0.16), 1)
    k.box(W, (0.08, 0, 0.1), (0.07, 0.08, 0.8), 0.02)
    k.hull(W, [(0.06, -0.04, 0.5), (0.06, 0.04, 0.5), (0.36, 0, 0.22), (0.06, 0, 0.26)])


@fx("Cube")
def _(k):
    k.box(W, (0, 0, 0), (0.6, 0.6, 0.6), 0.06)


@fx("Paper")
def _(k):
    k.hull(W, [(-0.3, -0.4, 0.03), (0.3, -0.4, -0.03), (0.3, 0.4, 0.05), (-0.3, 0.4, 0), (0, 0, 0.08)])


@fx("Flame")
def _(k):
    k.sweep(W, [(0, -0.35, 0), (0, -0.1, 0), (0.08, 0.3, 0), (0, 0.75, 0)], [0.12, 0.28, 0.16, 0], 6)


@fx("Ghost")
def _(k):
    k.sweep(W, [(0, -0.4, 0), (0, -0.2, 0), (0, 0.2, 0), (0.12, 0.6, 0)], [0.14, 0.27, 0.2, 0], 7)


@fx("Rock")
def _(k):
    k.ball(W, (0, 0, 0), 0.4, 1, 0.22, 7)


@fx("Coin")
def _(k):
    k.lathe(W, [(-0.07, 0.36), (0.07, 0.36)], z=0, n=10)


@fx("Scale")
def _(k):
    k.lathe(W, [(-0.12, 0.2), (0.04, 0.4)], z=0, n=6)


@fx("Tooth")
def _(k):
    k.sweep(W, [(0, -0.55, 0.14), (0, -0.1, 0.02), (0, 0.3, 0)], [0, 0.14, 0.2], 6)


@fx("Crescent")
def _(k):
    k.sweep(W, arc((0, 0, 0), 0.45, 20, 160, 10), [0.02 + 0.08 * sin(pi * i / 10) for i in range(11)], 4, up=(0, 1, 0))


def make(id):
    if id.startswith("Fx_"):
        k = Kit(id, {"w": "ffffff"})
        FX[id[3:]](k)
    else:
        k = Kit("Shot" + id, lineup.WEAPONS[id][1])
        SHOTS[id](k)
    k.fitted = True
    return k


ALL = [i for i in lineup.WEAPONS if i in SHOTS] + ["Fx_" + n for n in FX]
if __name__ == "__main__":
    print("missing", [i for i in lineup.WEAPONS if i not in SHOTS])
