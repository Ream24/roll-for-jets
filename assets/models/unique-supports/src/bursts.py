from designs import *
from guns import RAINBOW, CRAYON


@weapon("Flak_Common", "Popgun Flak", wood="d9a05b", red="e5484d", blue="3f8fe0", cork="c98f5e", dark="6b4226", string="fff3d6", steel="b7bec7")
def popgun(k):
    shoe(k, "dark", y=0.4)
    z = -0.6
    rod(k, "dark", -0.4, 0.4, 0.14)
    k.lathe("steel", [(0.4, 0.3), (-1.55, 0.3)], z=z, n=10)
    for i, c in enumerate(("red", "string", "blue", "string", "red")):
        k.lathe(c, [(0.0 - 0.32 * i, 0.325), (-0.18 - 0.32 * i, 0.325)], z=z, n=10)
    k.lathe("wood", [(-1.45, 0.37), (-1.65, 0.4), (-1.72, 0.34)], z=z, n=10)
    k.lathe("cork", [(-1.6, 0.24), (-2.05, 0.29), (-2.1, 0.25)], z=z, n=9)
    k.sweep("string", [(0, -2.0, z - 0.28), (0.12, -1.8, z - 0.62), (-0.1, -1.35, z - 0.74), (0.1, -0.95, z - 0.62), (0, -0.7, z - 0.3)], 0.03, 5)
    k.hull("wood", [(s * x, y, zz) for s in (-1, 1) for x, y, zz in ((0.2, 0.2, -0.36), (0.22, 0.2, -0.86), (0.2, 0.9, -0.42), (0.2, 0.9, -0.84), (0.17, 1.85, -0.62), (0.17, 1.8, -1.3))])
    k.sweep("dark", [(0, 1.78, -0.6), (0, 1.86, -1.0), (0, 1.8, -1.34)], 0.2, 6, sx=0.95)
    k.sweep("wood", [(-0.3, -0.35, -1.0), (0.3, -0.35, -1.0)], 0.15, 8)  # pump
    for s in (-1, 1):
        k.sweep("steel", [(s * 0.32, -0.35, -1.0), (s * 0.36, 0.3, -0.72)], 0.05, 5)
    k.sweep("steel", arc((0, 0.55, -0.98), 0.2, 180, 360, 7, "yz"), 0.045, 5)
    k.sweep("red", [(0, 0.55, -0.85), (0, 0.5, -1.05)], [0.06, 0.03], 5)


@weapon("Flak_Uncommon", "Flak Gun", brass="e8a93a", wood="8a5230", dark="33251d", hoop="6f7a80", green="3f9d5c", glow="ff9a3d", rope="e6cf9f")
def blunderbuss(k):
    shoe(k, "dark", y=0.6)
    z = -0.68
    k.lathe("wood", [(0.1, 0.42), (0.35, 0.54), (0.8, 0.6), (1.25, 0.54), (1.5, 0.42)], z=z, n=12)  # powder keg
    for y, r in ((0.25, 0.53), (0.55, 0.605), (1.05, 0.605), (1.35, 0.53)):
        k.lathe("hoop", [(y - 0.05, r), (y + 0.05, r)], z=z, n=12)
    k.lathe("green", [(0.72, 0.625), (0.88, 0.625)], z=z, n=12)
    k.lathe("dark", [(1.5, 0.1), (1.64, 0.1)], z=z, n=6)
    k.sweep("rope", [(0, 1.6, z), (0.1, 1.85, z + 0.12), (-0.04, 2.0, z + 0.3)], 0.045, 5)
    k.ball("glow", (-0.04, 2.02, z + 0.33), 0.1, 1)
    k.lathe("dark", [(0.15, 0.36), (-0.1, 0.3)], z=z, n=10)
    k.lathe("brass", [(-0.05, 0.25), (-0.6, 0.2), (-1.1, 0.22), (-1.5, 0.34), (-1.85, 0.56), (-2.0, 0.64), (-2.08, 0.6)], z=z, n=12)
    k.lathe("dark", [(-2.09, 0.5), (-2.0, 0.5)], z=z, n=12)
    k.ball("glow", (0, -2.02, z), (0.26, 0.14, 0.26), 1)
    for y, r in ((-0.35, 0.27), (-0.85, 0.25)):
        k.lathe("green", [(y + 0.05, r), (y - 0.07, r)], z=z, n=10)
    k.sweep("wood", [(0, 0.1, z - 0.26), (0, -1.05, z - 0.27)], [0.17, 0.1], 6)
    k.sweep("hoop", [(0.3, 0.05, z + 0.12), (0.42, 0.0, z + 0.36), (0.4, -0.24, z + 0.42)], [0.08, 0.07, 0.05], 5)  # flintlock
    k.box("glow", (0.4, -0.32, z + 0.4), (0.1, 0.14, 0.1), 0.02)
    for s in (-1, 1):
        for i in range(3):
            k.ball("dark", (s * 0.52, -0.05 - 0.24 * i, z - 0.42 + 0.02 * i), 0.13, 1)
        k.sweep("rope", [(s * 0.52, 0.15, z - 0.36), (s * 0.52, -0.62, z - 0.32)], 0.04, 4)


@weapon("Flak_Rare", "Burst Cannon", yellow="ffd23f", back="2f86e8", belly="fff7dc", spike="f28a2e", fin="1f5fc4", dark="16202e", white="ffffff", lip="ff8a8a")
def pufferfish(k):
    shoe(k, "fin", y=0.15)
    c = V((0, 0.15, -0.76))
    k.ball("yellow", c, (0.66, 0.72, 0.58), 2)
    k.ball("back", c + V((0, 0.06, 0.09)), (0.63, 0.7, 0.54), 2)
    k.ball("belly", c + V((0, -0.02, -0.09)), (0.6, 0.66, 0.54), 2)
    for i in range(34):  # evenly spread quills
        zz = 1 - 2 * (i + 0.5) / 34
        a = i * 2.39996
        d = V((sin(a) * (1 - zz * zz) ** 0.5, cos(a) * (1 - zz * zz) ** 0.5, zz))
        if d.y < -0.72 or d.y > 0.86 or d.z > 0.8:
            continue
        p = c + V((d.x * 0.62, d.y * 0.7, d.z * 0.57))
        k.sweep("spike", [p - d * 0.08, p + d * 0.17 + V((0, 0.05, 0))], [0.075, 0], 4)
    k.lathe("lip", [(-0.42, 0.34), (-0.62, 0.36), (-0.74, 0.28)], z=-0.74, n=9)
    k.lathe("back", [(-0.65, 0.23), (-1.5, 0.23), (-1.75, 0.33), (-2.05, 0.35)], z=-0.71, n=9)
    k.ring("lip", (0, -2.06, -0.71), 0.38, 0.24, 0.12, 9)
    k.lathe("dark", [(-2.07, 0.25), (-1.95, 0.25)], z=-0.71, n=9)
    k.lathe("yellow", [(-1.1, 0.27), (-1.25, 0.27)], z=-0.71, n=9)
    k.eyes("white", "dark", 0.36, -0.4, -0.45, 0.17, (0.45, -1, 0.1))
    for s in (-1, 1):
        k.plate("fin", [(0, 0.14), (0.36, 0.28), (0.5, 0.1), (0.42, 0), (0.5, -0.12), (0.34, -0.24), (0, -0.12)], 0.08, (s * 0.6, 0.1, -0.78), x=(s * 0.55, 1, 0.1))
    k.sweep("yellow", [(0, 0.7, -0.74), (0, 1.15, -0.68)], [0.28, 0.13], 7)
    k.plate("fin", [(0, 0.08), (0.55, 0.42), (0.42, 0.14), (0.62, 0.0), (0.42, -0.14), (0.55, -0.42), (0, -0.08)], 0.09, (0, 1.05, -0.68))


@weapon("Flak_Epic", "Shrapnel Battery", fur="5b3a8c", face="d9b8ff", nail="c4ccda", head="8d98aa", nose="ff7ac0", dark="1d1530", glow="ff8bf0")
def porcupine(k):
    shoe(k, "dark", y=0.2)
    c = V((0, 0.3, -0.72))
    k.ball("fur", c, (0.56, 0.86, 0.48), 2)
    for i in range(46):  # nails for quills, raked back
        zz = 1 - 2 * (i + 0.5) / 46
        a = i * 2.39996
        d = V((sin(a) * (1 - zz * zz) ** 0.5, cos(a) * (1 - zz * zz) ** 0.5, zz))
        if d.y < -0.5 or d.z > 0.66:
            continue
        p = c + V((d.x * 0.5, d.y * 0.78, d.z * 0.42))
        t = (d + V((0, 0.95, 0))).normalized()
        l = 0.46 + 0.12 * (i % 3)
        k.sweep("nail", [p, p + t * l], [0.05, 0.04], 4)
        k.sweep("head", [p + t * l, p + t * (l + 0.05)], 0.09, 6)
    k.sweep("face", [(0, -0.3, -0.7), (0, -0.62, -0.68), (0, -0.95, -0.68)], [0.42, 0.36, 0.24], 8)
    k.lathe("head", [(-0.85, 0.24), (-1.75, 0.24), (-1.9, 0.33), (-2.05, 0.33)], z=-0.68, n=8)
    k.lathe("glow", [(-2.08, 0.18), (-1.98, 0.23)], z=-0.68, n=8)
    for y in (-1.15, -1.45):
        k.lathe("fur", [(y, 0.29), (y - 0.12, 0.29)], z=-0.68, n=8)
    k.ball("nose", (0, -0.98, -0.42), (0.1, 0.1, 0.08), 1)
    k.eyes("glow", "dark", 0.24, -0.72, -0.48, 0.11, (0.4, -1, 0.2))
    for s in (-1, 1):
        k.ball("fur", (s * 0.34, -0.42, -0.36), (0.15, 0.08, 0.14), 1)
        for y in (-0.15, 0.75):
            k.sweep("dark", [(s * 0.34, y, -1.0), (s * 0.38, y - 0.08, -1.24), (s * 0.38, y - 0.24, -1.28)], [0.13, 0.1, 0.07], 6)


@weapon("Flak_Legendary", "Thunder Flak", red="d9382e", gold="ffbf2e", hide="fff0cf", dark="3a1d18", glow="fff27a", wood="a8642f")
def war_drum(k):
    shoe(k, "dark", y=0.2)
    z = -0.7
    k.lathe("red", [(1.05, 0.52), (0.6, 0.62), (-0.1, 0.64), (-0.75, 0.54)], z=z, n=14)
    for y in (1.08, -0.8):
        k.ring("gold", (0, y, z), 0.66, 0.46, 0.18, 14)
    k.lathe("hide", [(-0.8, 0.52), (-0.92, 0.46)], z=z, n=14)
    k.lathe("hide", [(1.08, 0.52), (1.2, 0.44)], z=z, n=14)
    for i in range(7):  # lacing, and studs round the rim
        a = 360 * i / 7
        for o in (-1, 1):
            k.sweep("hide", [polar(0.59, a, -0.72, z), polar(0.67, a + o * 13, 0.2, z), polar(0.57, a + o * 25.7, 1.0, z)], 0.03, 4)
        k.ball("gold", polar(0.55, a + 25, -0.93, z), 0.065, 1)
    k.lathe("gold", [(-0.88, 0.32), (-1.05, 0.28)], z=z, n=10)
    k.lathe("dark", [(-1.0, 0.24), (-1.7, 0.24), (-1.9, 0.38), (-2.1, 0.4)], z=z, n=10)
    k.ring("gold", (0, -2.08, z), 0.44, 0.3, 0.14, 10)
    k.lathe("glow", [(-2.12, 0.2), (-2.0, 0.3)], z=z, n=10)
    k.lathe("gold", [(-1.3, 0.3), (-1.44, 0.3)], z=z, n=10)
    bolt = [(0.5, 0.26), (0.02, 0.2), (0.12, 0.04), (-0.55, -0.26), (-0.06, -0.12), (-0.12, 0.05)]
    for s in (-1, 1):
        k.plate("glow", bolt, 0.1, (s * 0.665, 0.15, z), edge=0.8)
        k.sweep("wood", [(s * 0.5, 1.75, z - 0.3), (-s * 0.35, -1.35, z - 0.62 - 0.05 * s)], 0.07, 6)  # crossed beaters under it
        k.ball("hide", (-s * 0.37, -1.42, z - 0.63 - 0.05 * s), 0.17, 1)


@weapon("Flak_Mythic", "Nova Flak", crust="4a1638", pink="ff2f74", glow="ff8a5c", glowhot="fff2c8", rose="ff9ab8", dark="24101f")
def nova(k):
    shoe(k, "dark", y=0.1)
    c = V((0, 0.1, -0.74))
    k.ball("glowhot", c, 0.4, 2)
    k.shell("crust", c, (0.62, 0.66, 0.58), 0.22, 0.25, 1, 8, 0.12, lambda d: d.y < -0.8)
    for i in range(20):  # rays breaking out between the plates
        zz = 1 - 2 * (i + 0.5) / 20
        a = i * 2.39996 + 0.5
        d = V((sin(a) * (1 - zz * zz) ** 0.5, cos(a) * (1 - zz * zz) ** 0.5, zz))
        if d.y < -0.7 or d.z > 0.72:
            continue
        l = 0.98 if i % 2 else 0.84
        t = c + V((max(-0.86, min(0.86, d.x * l)), d.y * l * 1.5, max(-0.72, d.z * l)))
        k.sweep(("pink", "glow", "rose")[i % 3], [c + d * 0.3, t], [0.13, 0], 4)
    k.lathe("dark", [(-0.35, 0.3), (-0.7, 0.36), (-0.95, 0.28)], z=-0.72, n=8)
    for i, (y, r) in enumerate(((-1.0, 0.3), (-1.3, 0.36), (-1.6, 0.42), (-1.9, 0.48))):  # widening shock rings
        k.ring("pink" if i % 2 else "rose", (0, y, -0.71), r, r - 0.12, 0.13, 10)
    k.lathe("glow", [(-0.9, 0.14), (-1.85, 0.32), (-2.02, 0.26)], z=-0.71, n=8)
    k.lathe("glowhot", [(-1.98, 0.2), (-2.3, 0)], z=-0.71, n=6)
    for i in range(4):
        k.sweep("dark", [polar(0.27, 90 * i + 45, -0.85, -0.71), polar(0.42, 90 * i + 45, -1.98, -0.71)], 0.04, 4)


@weapon("Flak_Exotic", "Jade Burst", petal="ff9fc4", petal2="ffd6e6", jade="2fc48c", pad="1b7f56", glow="fff27a", seed="ffd23f", dark="0f3b2a")
def lotus(k):
    shoe(k, "dark", y=0.35)
    z = -0.7
    rod(k, "pad", -0.4, 0.35, 0.14)
    k.lathe("jade", [(1.5, 0.08), (0.9, 0.2), (0.3, 0.36), (-0.2, 0.38), (-0.5, 0.3)], z=z, n=8)
    pad = [(0.7 * cos(0.25 + (tau - 0.5) * i / 11), 0.7 * sin(0.25 + (tau - 0.5) * i / 11)) for i in range(12)] + [(0.05, 0)]
    k.plate("pad", pad, 0.1, (0, 0.62, z), x=(0, -0.15, -1), y=(1, 0, 0), edge=0.93)
    for n, c, r, tip, off, w in ((8, "jade", 0.86, -0.75, 0, 0.24), (8, "petal", 0.74, -1.35, 22, 0.26), (7, "petal2", 0.52, -1.75, 5, 0.22)):
        for i in range(n):
            a = 360 * i / n + off
            k.sweep(c, [polar(0.22, a, -0.1, z), polar(r * 0.92, a, tip * 0.5 - 0.15, z), polar(r * 0.8, a, tip, z)], [w * 0.6, w, 0], 6, sz=0.3, up=polar(1, a))
    k.lathe("seed", [(-0.4, 0.3), (-1.2, 0.26), (-1.35, 0.34), (-1.5, 0.32)], z=z, n=9)
    for i in range(6):
        k.ball("glow", polar(0.2, 60 * i, -1.52, z), 0.075, 1)
    k.lathe("glow", [(-1.45, 0.12), (-2.1, 0)], z=z, n=6)
    for i in range(9):
        p = polar(0.36, 40 * i, -1.62, z)
        k.sweep("seed", [polar(0.28, 40 * i, -1.1, z), p], 0.025, 4)
        k.ball("seed", p, 0.05, 1)
    k.sweep("pad", [(0, 1.4, z), (0.1, 1.75, z - 0.1), (0, 2.0, z + 0.1)], [0.1, 0.08, 0.03], 5)


@weapon("Flak_Chromatic", "Prism Burst", silver="e9edf8", dark="2f2c47", glow="ffffff", **CRAYON)
def disco(k):
    shoe(k, "dark", y=0.15)
    c = V((0, 0.2, -0.74))
    rod(k, "silver", -0.3, 0.2, 0.09)
    k.ball("dark", c, 0.56, 2)
    cs = ("silver", "blue", "silver", "violet", "red", "silver", "orange", "yellow", "silver", "green")
    n = 0
    for j in range(-3, 4):  # square mirror tiles in rows
        lat = j * 24 * pi / 180
        m = max(4, round(14 * cos(lat)))
        for i in range(m):
            w = tau * i / m + 0.3 * j
            d = V((cos(w) * cos(lat), sin(w) * cos(lat), sin(lat)))
            n += 1
            if d.y < -0.8:
                continue
            e = V((-sin(w), cos(w), 0))
            u = d.cross(e).normalized()
            k.hull(cs[(n * 7 + j) % len(cs)], [c + d * h + (e * a + u * b) * (0.1 if h > 0.6 else 0.115) for h in (0.54, 0.645) for a in (-1, 1) for b in (-1, 1)])
    k.lathe("silver", [(-0.3, 0.36), (-0.62, 0.36)], z=-0.72, n=10)
    for i, col in enumerate(("red", "orange", "yellow", "green", "blue", "violet")):  # rainbow bell
        k.ring(col, (0, -0.72 - 0.2 * i, -0.71), 0.32 + 0.035 * i, 0.16 + 0.035 * i, 0.19, 12)
    k.lathe("glow", [(-0.6, 0.17), (-1.7, 0.3), (-1.86, 0.2)], z=-0.71, n=8)
    k.gem("glow", (0, -1.75, -0.71), (0, -2.15, -0.71), 0.14, 4, 0.4)
    for i in range(6):  # light beams off the back
        k.sweep(RAINBOW[i], [polar(0.3, 60 * i, 0.65, -0.74), polar(0.55, 60 * i, 1.35 + 0.2 * (i % 2), -0.74)], [0.02, 0.12], 5)


@weapon("Flak_DarkMatter", "Dark Flak", iron="2b2348", spike="8f86b8", void="0d0918", glow="b77bff", glowhot="f3d5ff", edge="6f4bd8")
def morning_star(k):
    shoe(k, "iron", y=0.2)
    c = V((0, -0.5, -0.72))
    k.box("iron", (0, 0.1, -0.3), (0.3, 0.7, 0.3), 0.06)
    k.ball("iron", c, 0.54, 2)
    k.torus("glow", c, 0.55, 0.05, 16, 4, axis=(0, 0.4, 1))
    for i in range(16):
        zz = 1 - 2 * (i + 0.5) / 16
        a = i * 2.39996 + 0.9
        d = V((sin(a) * (1 - zz * zz) ** 0.5, cos(a) * (1 - zz * zz) ** 0.5, zz))
        if d.y < -0.68 or d.z > 0.7:
            continue
        k.sweep("edge", [c + d * 0.46, c + d * 0.6], [0.17, 0.13], 5)
        k.sweep("spike", [c + d * 0.56, c + d * 0.86], [0.12, 0], 5)
    k.lathe("void", [(-0.9, 0.36), (-1.25, 0.4), (-1.7, 0.3), (-2.05, 0.42)], z=-0.71, n=8)
    k.ring("spike", (0, -2.04, -0.71), 0.46, 0.33, 0.14, 8)
    k.lathe("glow", [(-2.08, 0.18), (-1.96, 0.34)], z=-0.71, n=8)
    k.gem("glowhot", (0, -1.98, -0.71), (0, -2.3, -0.71), 0.12, 5, 0.3)
    k.lathe("edge", [(-1.42, 0.4), (-1.54, 0.37)], z=-0.71, n=8)
    for i in range(5):  # chain back to the grip
        P = [V((0, 0.14 + 0.24 * i, -0.72)) + (V((0.13 * cos(tau * j / 8), 0.18 * sin(tau * j / 8), 0)) if i % 2 else V((0, 0.18 * sin(tau * j / 8), 0.13 * cos(tau * j / 8)))) for j in range(8)]
        k.sweep("spike", P, 0.045, 4, closed=True, up=(0, 0, 1) if i % 2 else (1, 0, 0))
    k.lathe("iron", [(1.22, 0.15), (2.0, 0.12)], z=-0.72, n=7)
    for y in (1.35, 1.6, 1.85):
        k.lathe("edge", [(y, 0.17), (y + 0.08, 0.17)], z=-0.72, n=7)
    k.gem("glow", (0, 1.95, -0.72), (0, 2.25, -0.72), 0.16, 5, 0.4)


@weapon("Flak_Ethereal", "Spirit Burst", iron="233a42", rim="3f6670", brew="7dffcf", glow="6dffd8", glowhot="f0fff9", bone="e6f5ee", dark="0f2529", ghost="bff7e8")
def cauldron(k):
    shoe(k, "iron", y=0.35)
    z = -0.7
    k.lathe("iron", [(1.0, 0.2), (0.8, 0.45), (0.4, 0.64), (-0.1, 0.66), (-0.5, 0.52), (-0.72, 0.5)], z=z, n=12)
    k.ring("rim", (0, -0.8, z), 0.64, 0.44, 0.2, 12)
    k.lathe("brew", [(-0.7, 0.46), (-0.86, 0.42)], z=z, n=12)
    for s in (-1, 1):
        k.torus("rim", (s * 0.68, -0.1, z + 0.1), 0.17, 0.05, 9, 5, axis=(0, 1, 0))
        k.sweep("rim", [(s * 0.3, 0.75, z - 0.35), (s * 0.4, 1.2, z - 0.5)], [0.13, 0.05], 5)
    k.sweep("rim", [(0, 0.75, z + 0.42), (0, 1.25, z + 0.55)], [0.13, 0.05], 5)
    for x, y, zz, r in ((0.1, -1.05, -0.62, 0.3), (-0.22, -1.2, -0.86, 0.24), (0.24, -1.4, -0.82, 0.22), (-0.1, -1.5, -0.6, 0.2), (0.05, -1.8, -0.75, 0.17), (-0.2, -1.95, -0.9, 0.1), (0.16, -2.08, -0.62, 0.09), (-0.32, -1.62, -0.45, 0.1)):  # boiling over
        k.ball("glow" if r > 0.18 else "glowhot", (x, y, zz), r, 1)
    k.ball("bone", (0.3, -0.9, -0.38), (0.19, 0.21, 0.18), 1)  # a skull bobbing in it
    for s in (-1, 1):
        k.ball("dark", (0.3 + s * 0.075, -1.07, -0.38), (0.05, 0.06, 0.06), 1)
    k.box("bone", (0.3, -1.02, -0.53), (0.18, 0.12, 0.1), 0.02)
    k.sweep("bone", [(-0.3, -0.75, -0.55), (-0.62, -1.3, -0.24)], 0.055, 5)
    for o in ((-0.68, -1.32, -0.2), (-0.6, -1.4, -0.26)):
        k.ball("bone", o, 0.08, 1)
    for i in range(3):
        a = (200, 270, 340)[i]
        k.sweep("glow", [polar(0.55, a, 0.6, z), polar(0.66, a, 1.0, z), polar(0.5, a, 1.4, z), polar(0.55, a, 1.75, z)], [0.12, 0.14, 0.09, 0], 5)


@weapon("Flak_Infinite", "Infinity Storm", white="fffdf5", gold="ffcf4a", dark="1c1f33", cloud="8fa2d6", cloud2="d4ddff", glow="59f3ff", glowhot="ffffff")
def storm_cube(k):
    shoe(k, "dark", y=0.2)
    c = V((0, 0.2, -0.76))
    k.frame("white", c, 1.06, 0.065)
    for a in (-1, 1):
        for b in (-1, 1):
            for d in (-1, 1):
                k.box("gold", c + V((a, b, d)) * 0.53, (0.22, 0.22, 0.22), 0.05)
    for i, (x, y, z, r) in enumerate(((0, 0, 0.12, 0.33), (0.24, 0.16, 0.1, 0.24), (-0.26, 0.1, 0.12, 0.25), (0.12, -0.26, 0.08, 0.25), (-0.16, -0.24, 0.16, 0.22), (0.0, 0.3, 0.18, 0.22))):
        k.ball("cloud" if i % 2 else "cloud2", c + V((x, y, z)), r, 1)
    for x, y in ((0.2, -0.1), (-0.22, 0.12), (0.02, 0.28)):  # lightning down to the floor of the box
        P = [c + V(p) for p in ((x, y, 0), (x + 0.09, y, -0.16), (x - 0.05, y, -0.24), (x + 0.05, y, -0.46))]
        k.sweep("glow", P, [0.07, 0.06, 0.05, 0], 4)
    k.lathe("dark", [(-0.3, 0.3), (-0.6, 0.38), (-0.85, 0.28)], z=-0.73, n=8)
    n = 20  # the way out: a tightening whirlwind
    k.sweep("cloud2", [polar(0.24 + 0.24 * i / n, 50 * i, -0.8 - 1.15 * i / n, -0.71) for i in range(n)], 0.075, 5)
    k.lathe("glow", [(-0.8, 0.16), (-1.95, 0.24), (-2.05, 0.18)], z=-0.71, n=7)
    k.ring("gold", (0, -1.98, -0.71), 0.6, 0.48, 0.12, 12)
    k.gem("glowhot", (0, -1.95, -0.71), (0, -2.35, -0.71), 0.15, 5, 0.3)
    k.lathe("dark", [(0.7, 0.34), (1.05, 0.24)], z=-0.74, n=8)
    for s in (-1, 1):
        for h in (0.2, -0.2):
            k.sweep("glow", [(s * 0.12, 1.0, -0.74 + h * 0.5), (s * 0.3, 1.3, -0.74 + h), (s * 0.18, 1.45, -0.74 + h * 1.3), (s * 0.42, 1.95, -0.74 + h * 2)], [0.08, 0.07, 0.05, 0], 4)
