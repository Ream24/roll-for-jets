from designs import *
from guns import RAINBOW, CRAYON


def rocket(k, body, tip, at, l, r, fin=None, n=7, tail=None):
    """A small missile, nose at `at`, l long."""
    x, y, z = at
    k.lathe(body, [(y + l * 0.3, r), (y + l, r)], x=x, z=z, n=n)
    k.lathe(tip, [(y, 0), (y + l * 0.14, r * 0.75), (y + l * 0.32, r * 1.08)], x=x, z=z, n=n)
    if fin:
        for i in range(4):
            d = polar(1, 45 + 90 * i)
            k.plate(fin, [(0, 0), (l * 0.3, r * 1.3), (l * 0.36, r * 1.3), (l * 0.3, 0)], 0.04, (x + d.x * r * 0.8, y + l * 0.7, z + d.z * r * 0.8), y=d)
    if tail:
        k.lathe(tail, [(y + l - 0.02, r * 0.7), (y + l * 1.25, 0)], x=x, z=z, n=5)


@weapon("Missiles_Common", "Bottle Rockets", slat="d2463c", dark="5b2a22", stick="e6c48b", red="ff5a4d", blue="3f8fe0", yellow="ffd23f", white="fff7e8", green="59c26a")
def bottle_rockets(k):
    shoe(k, "dark", y=0.2)
    for z in (-0.3, -0.62, -0.94):  # a milk crate on its side
        for s in (-1, 1):
            k.box("slat", (s * 0.66, 0.2, z), (0.12, 1.5, 0.2), 0.03)
    for x in (-0.42, 0, 0.42):
        k.box("slat", (x, 0.2, -0.2), (0.3, 1.5, 0.1), 0.03)
        k.box("slat", (x, 0.2, -1.08), (0.3, 1.5, 0.1), 0.03)
    for s in (-1, 1):
        for y in (-0.45, 0.85):
            k.box("dark", (s * 0.64, y, -0.64), (0.2, 0.2, 1.02), 0.04)
    k.box("dark", (0, 0.85, -0.64), (1.2, 0.1, 0.8), 0.03)
    cs = ("red", "blue", "yellow", "green", "red", "blue")
    for i in range(6):
        x, z = -0.4 + 0.4 * (i % 3), -0.44 - 0.4 * (i // 3)
        l = (0.0, 0.25, 0.1, 0.15, 0.0, 0.28)[i]
        k.lathe("white", [(-0.9 - l, 0.15), (-0.2, 0.15)], x=x, z=z, n=7)
        k.lathe(cs[i], [(-1.0 - l, 0.16), (-1.18 - l, 0.16)], x=x, z=z, n=7)
        k.lathe(cs[i], [(-0.7 - l, 0.165), (-0.85 - l, 0.165)], x=x, z=z, n=7)
        k.lathe(cs[i], [(-1.18 - l, 0.23), (-1.55 - l, 0)], x=x, z=z, n=7)
        k.sweep("stick", [(x + 0.1, -0.6, z - 0.12), (x + 0.1, 1.5 + l, z - 0.12)], 0.035, 4)


@weapon("Missiles_Uncommon", "Rocket Pod", steel="8fa3a0", green="3da35d", dark="27352f", grip="a86a3a", brass="e8b04a", red="ff5f45")
def revolver(k):
    shoe(k, "dark", y=0.2)
    z = -0.72
    k.box("green", (0, 0.2, -0.2), (0.4, 2.3, 0.22), 0.07)
    k.lathe("steel", [(0.6, 0.5), (0.5, 0.6), (-0.7, 0.6), (-0.8, 0.54)], z=z, n=12)
    for i in range(6):
        a = 60 * i + 30
        p, q = polar(0.36, a, 0, z), polar(0.61, a + 30, 0, z)
        k.lathe("dark", [(-0.76, 0.17), (-0.84, 0.17)], x=p.x, z=p.z, n=8)
        rocket(k, "brass", "red", (p.x, -1.5, p.z), 0.95, 0.125, n=8)
        k.lathe("dark", [(0.35, 0.02), (0.2, 0.1), (-0.72, 0.1), (-0.84, 0.06)], x=q.x, z=q.z, n=6)  # flutes
    k.lathe("green", [(-0.8, 0.12), (-1.0, 0.12)], z=z, n=6)
    k.hull("green", [(s * x, y, z1) for s in (-1, 1) for x, y, z1 in ((0.24, 0.62, -0.2), (0.3, 0.62, -1.15), (0.24, 1.15, -0.25), (0.2, 1.05, -1.1))])
    k.sweep("grip", [(0, 1.0, -0.85), (0, 1.4, -1.0), (0, 1.75, -1.3)], [0.25, 0.27, 0.32], 6, sx=0.75)
    k.sweep("steel", [(0, 1.05, -0.4), (0, 1.35, -0.2), (0, 1.55, -0.22)], [0.13, 0.1, 0.06], 5)  # hammer
    k.sweep("steel", arc((0, 0.85, -1.22), 0.2, 170, 370, 7, "yz"), 0.045, 5)
    k.plate("brass", [(0.17 * r * cos(tau * i / 10), 0.17 * r * sin(tau * i / 10)) for i in range(10) for r in ((1, 0.45)[i % 2],)], 0.62, (0, 0.88, -0.65))


@weapon("Missiles_Rare", "Seeker Pod", blue="3f78d8", navy="203a73", face="eaf1fb", beak="ffb02e", glow="ffe66b", dark="131a2b", red="ff5a5f")
def owl(k):
    shoe(k, "navy", y=0.2)
    z = -0.7
    k.sweep("blue", [(0, -0.75, z), (0, -0.3, z), (0, 0.5, z), (0, 1.1, z + 0.06), (0, 1.4, z + 0.12)], [0.46, 0.55, 0.54, 0.34, 0.18], 9)
    for s in (-1, 1):
        k.sweep("face", [(s * 0.23, -0.7, -0.6), (s * 0.23, -0.9, -0.6)], [0.33, 0.3], 9)
        k.sweep("navy", [(s * 0.23, -0.86, -0.6), (s * 0.23, -0.96, -0.6)], 0.22, 9)
        k.sweep("glow", [(s * 0.23, -0.92, -0.6), (s * 0.23, -1.02, -0.6)], 0.165, 9)
        k.sweep("dark", [(s * 0.23, -1.0, -0.6), (s * 0.23, -1.06, -0.6)], 0.085, 7)
        k.sweep("navy", [(s * 0.2, -0.78, -0.36), (s * 0.42, -0.72, -0.2), (s * 0.62, -0.6, -0.02)], [0.15, 0.13, 0], 5)
        for i in range(3):  # wing feathers are the missiles
            x, zz = s * (0.64 + 0.07 * i), -0.42 - 0.3 * i
            rocket(k, "face", "red", (x, -1.35 + 0.34 * i, zz), 1.7, 0.12, "navy", tail="glow")
            k.box("navy", (s * 0.52, 0.1 + 0.1 * i, zz), (0.24, 0.4, 0.14), 0.04)
        k.sweep("beak", [(s * 0.2, -0.3, -1.14), (s * 0.2, -0.55, -1.3)], [0.1, 0.04], 5)
    k.sweep("beak", [(0, -0.84, -0.68), (0, -1.12, -0.78), (0, -1.14, -0.98)], [0.13, 0.1, 0], 5)
    for j in range(2):
        for i in range(3 - j):
            k.gem("navy", (0.22 * (i - 1 + j / 2), -0.5 + 0.35 * j, -1.2), (0.22 * (i - 1 + j / 2), -0.2 + 0.35 * j, -1.22), 0.08, 4, 0.5)
    for x in (-0.24, 0, 0.24):
        feather(k, "navy", (x * 0.6, 1.2, z + 0.1), (x * 1.7, 2.0, z + 0.14), 0.18)


@weapon("Missiles_Legendary", "Viper Swarm", wicker="c98634", rim="8a4f1c", snake="ffb21e", back="d9480f", belly="fff0c2", glow="c8ff3d", dark="2a1a12", fang="ffffff")
def cobras(k):
    shoe(k, "rim", y=0.45)
    z = -0.68
    for i in range(6):  # a woven basket on its side
        r = (0.36, 0.48, 0.56, 0.6, 0.6, 0.55)[i]
        k.ring("wicker" if i % 2 else "rim", (0, 1.2 - 0.24 * i, z), r + (0.03 if i % 2 else 0), r - 0.2, 0.23, 10, turn=(pi / 10) * (i % 2))
    k.lathe("rim", [(1.38, 0.3), (1.1, 0.34)], z=z, n=10)
    k.lathe("dark", [(0.9, 0.4), (0.1, 0.4)], z=z, n=10)
    k.torus("wicker", (0, -0.12, z), 0.52, 0.1, 14, 5)
    for x, y, zz, bx in ((0, -1.6, -0.6, 0), (0.52, -1.15, -0.42, 0.25), (-0.52, -1.15, -0.42, -0.25), (0.42, -1.3, -1.02, 0.2), (-0.42, -1.3, -1.02, -0.2)):
        k.sweep("snake", [(bx * 0.6, 0.6, z), (bx, 0.0, z - 0.08), (x * 1.08, y + 0.75, zz - 0.12), (x, y + 0.3, zz)], [0.13, 0.13, 0.12, 0.13], 6)
        k.hull("back", [(x + a, y + b, zz + c) for a, b, c in ((-0.3, 0.42, 0.03), (0.3, 0.42, 0.03), (-0.2, 0.2, 0.02), (0.2, 0.2, 0.02), (0, 0.72, 0), (0, 0.4, 0.12), (0, 0.4, -0.08))])  # hood
        k.hull("snake", [(x + a, y + b, zz + c) for a, b, c in ((-0.14, 0.2, 0.08), (0.14, 0.2, 0.08), (-0.14, 0.2, -0.05), (0.14, 0.2, -0.05), (-0.07, -0.18, 0.03), (0.07, -0.18, 0.03), (0, 0.05, 0.14))])
        k.hull("belly", [(x + a, y + b, zz + c) for a, b, c in ((-0.1, 0.24, -0.08), (0.1, 0.24, -0.08), (-0.1, 0.24, -0.16), (0.1, 0.24, -0.16), (0, -0.1, -0.19), (0, -0.1, -0.15))])
        for s in (-1, 1):
            k.ball("glow", (x + s * 0.11, y + 0.02, zz + 0.075), 0.045, 1)
            k.sweep("fang", [(x + s * 0.06, y - 0.1, zz + 0.01), (x + s * 0.06, y - 0.12, zz - 0.14)], [0.03, 0], 4)


@weapon("Missiles_Mythic", "Plasma Seekers", bell="ff4f96", rim="ffa0c8", dark="3a1440", glow="ff9be6", glowhot="fff0fb", orange="ffab5c")
def jellyfish(k):
    shoe(k, "dark", y=0.0)
    z = -0.7
    rod(k, "dark", -0.3, 0.0, 0.15)
    k.lathe("bell", [(-0.75, 0), (-0.68, 0.3), (-0.45, 0.52), (-0.1, 0.63), (0.2, 0.62), (0.28, 0.5)], z=z, n=12)
    for i in range(12):
        p = polar(0.6, 30 * i, 0, z)
        k.ball("rim" if i % 2 else "orange", (p.x, 0.26, p.z), 0.14, 1)
        if i % 2 == 0:
            k.sweep("rim", [polar(0.2, 30 * i, -0.76, z), polar(0.46, 30 * i, -0.56, z), polar(0.645, 30 * i, -0.1, z), polar(0.64, 30 * i, 0.15, z)], [0.03, 0.05, 0.05, 0.04], 4)
    k.lathe("glowhot", [(0.2, 0.36), (0.45, 0.3), (0.6, 0.12)], z=z, n=9)
    for i in range(6):  # trailing arms
        a = 60 * i + 15
        P = [polar(0.36 + 0.09 * sin(1.7 * j + i), a + 10 * sin(1.3 * j + i), 0.3 + 0.3 * j, z) for j in range(7)]
        k.sweep("glow" if i % 2 else "bell", P, [0.1, 0.1, 0.09, 0.08, 0.065, 0.05, 0], 5)
    k.sweep("rim", [(0.08 * sin(1.8 * j), 0.5 + 0.28 * j, z + 0.08 * cos(1.8 * j)) for j in range(6)], [0.2, 0.18, 0.16, 0.12, 0.08, 0], 6)
    for i in range(5):  # seekers swimming ahead of it
        p = polar(0.46 if i else 0, 72 * i + 90, 0, z + 0.04) if i else V((0, 0, z + 0.04))
        y = -1.95 if not i else -1.5
        p = polar(0.52, 90 * i + 45, 0, z + 0.04) if i else p
        k.gem("glowhot" if not i else "glow", (p.x, y, p.z), (p.x, y + 0.72, p.z), 0.14, 6, 0.3)
        for j in range(3):
            q = polar(0.12, 120 * j + 90)
            k.sweep("orange", [(p.x + q.x * 0.5, y + 0.4, p.z + q.z * 0.5), (p.x + q.x * 1.3, y + 0.8, p.z + q.z * 1.3)], [0.05, 0], 4)


@weapon("Missiles_Exotic", "Jade Wasps", bamboo="7fc25a", node="4a8a3a", rope="e6c98f", dark="1e3b28", jade="2fd69a", glow="d6ff6b", leaf="2f9b5a")
def bamboo(k):
    shoe(k, "dark", y=0.3)
    z = -0.68
    for i in range(7):
        p = polar(0.4 if i else 0, 60 * i, 0, z)
        off = (0.0, 0.2, 0.05, 0.28, 0.12, 0.24, 0.02)[i]
        k.lathe("bamboo", [(-1.0 - off, 0.19), (1.25 - off, 0.19)], x=p.x, z=p.z, n=8)
        for y in (-0.95, -0.4, 0.2, 0.8):
            k.lathe("node", [(y - off + 0.05, 0.215), (y - off - 0.05, 0.215)], x=p.x, z=p.z, n=8)
        k.lathe("dark", [(-1.01 - off, 0.14), (-1.03 - off, 0.14)], x=p.x, z=p.z, n=8)
        y = -1.72 - off * 0.5
        k.gem("jade", (p.x, y, p.z), (p.x, y + 0.9, p.z), 0.11, 6, 0.4)
        k.lathe("glow", [(y - 0.05, 0), (y + 0.16, 0.07)], x=p.x, z=p.z, n=5)
        for s in (-1, 1):
            feather(k, "glow", (p.x, y + 0.42, p.z), (p.x + s * 0.18, y + 0.68, p.z + 0.12), 0.07)
    for y in (-0.62, 0.52):
        for d in (-0.08, 0.08):
            k.loop("rope", [polar(0.6, 30 * i, y + d, z) for i in range(12)], 0.06, 5, up=(0, 1, 0))
    k.ball("rope", (0.3, 0.52, -0.16), 0.13, 1)
    for a, b in (((0.4, 1.0, -0.4), (0.86, 1.7, -0.2)), ((-0.4, 0.9, -0.5), (-0.88, 1.5, -0.42)), ((0.2, 1.1, -1.0), (0.5, 1.9, -1.14)), ((-0.1, 1.1, -0.3), (-0.3, 1.95, -0.2)), ((-0.3, 1.0, -0.95), (-0.72, 1.7, -1.1))):
        feather(k, "leaf", a, b, 0.15)


@weapon("Missiles_Chromatic", "Prism Seekers", white="ffffff", dark="35324f", glow="fff4ff", **CRAYON)
def cranes(k):
    shoe(k, "dark", y=0.2)
    k.box("white", (0, 0.2, -0.24), (0.3, 1.6, 0.2), 0.06)

    def crane(at, f, wing, body, up=1):
        at = V(at)
        p = lambda x, y, z: at + V((x, y, z)) * f
        k.hull(body, [p(0, -0.35, 0), p(0, 0.4, 0), p(0.16, 0, 0.04), p(-0.16, 0, 0.04), p(0, 0, -0.24), p(0, 0, 0.14)])
        k.sweep(body, [p(0, -0.22, 0), p(0, -0.72, 0.3)], [0.1 * f, 0.05 * f], 4)
        k.sweep("white", [p(0, -0.68, 0.3), p(0, -1.0, 0.16)], [0.075 * f, 0], 4)
        k.sweep(body, [p(0, 0.25, 0), p(0, 0.95, 0.32)], [0.12 * f, 0], 4)
        for s in (-1, 1):
            k.hull(wing, [p(s * 0.05, -0.28, 0.06), p(s * 0.05, 0.28, 0.06), p(s * 0.62, 0.12, 0.42), p(s * 0.3, 0, 0.3), p(s * 0.2, 0, 0.06)])
            k.hull(body, [p(s * 0.42, -0.02, 0.36), p(s * 0.62, 0.12, 0.4), p(s * 0.95, 0.2, 0.3), p(s * 0.6, 0.04, 0.46)])

    crane((0, -0.98, -0.66), 0.92, "red", "orange")
    crane((-0.45, -0.2, -1.0), 0.72, "yellow", "green")
    crane((0.45, 0.0, -1.0), 0.72, "blue", "violet")
    crane((0, 0.95, -0.8), 0.8, "violet", "blue")
    for a, b in (((0, -0.4, -0.3), (0, -0.98, -0.6)), ((0, 0, -0.3), (-0.45, -0.2, -0.9)), ((0, 0.2, -0.3), (0.45, 0, -0.9)), ((0, 0.8, -0.3), (0, 0.95, -0.72))):
        k.sweep("white", [a, b], 0.035, 4)
    k.gem("glow", (0, -0.7, -0.24), (0, -1.0, -0.24), 0.12, 5, 0.3)


@weapon("Missiles_DarkMatter", "Void Hunters", skin="241b40", fin="6f4bd8", gum="4a1a5c", tooth="efe6ff", glow="b77bff", glowhot="fbe2ff", dark="0b0814")
def angler(k):
    shoe(k, "skin", y=0.4)
    z = -0.72
    k.sweep("skin", [(0, 0.0, z), (0, 0.35, z), (0, 0.9, z + 0.05), (0, 1.35, z + 0.12)], [0.6, 0.62, 0.42, 0.16], 9)
    k.hull("skin", [(s * x, y, zz) for s in (-1, 1) for x, y, zz in ((0.56, 0.1, -0.62), (0.5, 0.1, -0.16), (0.5, -0.55, -0.44), (0.36, -0.5, -0.18), (0.2, -0.95, -0.4), (0.16, -0.85, -0.26))])
    k.hull("skin", [(s * x, y, zz) for s in (-1, 1) for x, y, zz in ((0.56, 0.1, -0.82), (0.44, 0.1, -1.34), (0.54, -0.65, -1.16), (0.4, -0.6, -1.4), (0.24, -1.2, -1.2), (0.18, -1.1, -1.34))])
    k.lathe("gum", [(0.1, 0.5), (-0.1, 0.44)], z=-0.74, n=9)
    for i in range(7):
        t = -1 + i / 3
        k.sweep("tooth", [(0.44 * t, -0.82 + 0.5 * t * t, -0.4), (0.44 * t, -0.94 + 0.5 * t * t, -0.4 - 0.36 + 0.1 * (i % 2))], [0.07, 0], 4)
        k.sweep("tooth", [(0.47 * t, -1.08 + 0.6 * t * t, -1.18), (0.47 * t, -1.18 + 0.6 * t * t, -1.18 + 0.36 - 0.1 * (i % 2))], [0.07, 0], 4)
    for i in range(3):  # what it hunts with, down its throat
        x, zz = 0.24 * (i - 1), -0.8 + 0.09 * (i % 2)
        rocket(k, "fin", "glow", (x, -1.6 + 0.2 * (i % 2 == 0), zz), 1.4, 0.105, n=6)
    k.sweep("fin", [(0, 0.1, -0.16), (0, -0.4, -0.02), (0, -1.1, -0.0), (0, -1.55, -0.16), (0, -1.7, -0.36)], [0.08, 0.06, 0.05, 0.04, 0.035], 5)
    k.ball("glowhot", (0, -1.72, -0.46), 0.15, 1)
    for s in (-1, 1):
        k.ball("glow", (s * 0.5, -0.24, -0.34), 0.12, 1)
        k.ball("dark", (s * 0.56, -0.32, -0.34), 0.06, 1)
        k.plate("fin", [(0, 0.05), (0.5, 0.34), (0.42, 0.12), (0.6, 0), (0.4, -0.1), (0.46, -0.3), (0, -0.05)], 0.07, (s * 0.56, 0.35, z - 0.05), x=(s * 0.45, 1, 0))
    k.plate("fin", [(0, 0.08), (0.6, 0.5), (0.42, 0.16), (0.66, 0), (0.42, -0.16), (0.6, -0.5), (0, -0.08)], 0.08, (0, 1.25, z + 0.12))
    k.plate("fin", [(0, 0), (0.12, -0.24), (0.3, -0.08), (0.45, -0.22), (0.6, 0)], 0.07, (0, 0.2, -1.26))


@weapon("Missiles_Godly", "Seraph Javelins", gold="ffc42e", ivory="fff8e8", string="ffeeb0", blue="58b8ff", glow="fff3a0", shade="d8c8a8")
def harp(k):
    shoe(k, "gold", y=0.2)
    # the harp: soundboard at the back, neck above, curved pillar in front
    k.sweep("ivory", [(0, 0.9, -0.2), (0, 0.6, -0.8), (0, -0.1, -1.36)], [0.16, 0.2, 0.16], 6)
    k.sweep("gold", [(0, 0.95, -0.2), (0, 0.4, -0.3), (0, -0.2, -0.2), (0, -0.75, -0.3)], [0.17, 0.15, 0.14, 0.17], 6)
    k.sweep("gold", [(0, -0.75, -0.3), (0, -0.78, -0.75), (0, -0.55, -1.1), (0, -0.12, -1.36)], [0.16, 0.12, 0.12, 0.16], 6)
    k.torus("gold", (0, -0.88, -0.3), 0.15, 0.07, 10, 5, axis=(1, 0, 0))
    for i in range(6):
        t = i / 5
        k.sweep("string", [(0, 0.62 - 1.1 * t, -0.3), (0, 0.62 - 0.62 * t, -0.78 - 0.44 * t)], 0.025, 4)
    for s in (-1, 1):  # javelins slung either side
        for i in range(3):
            x, y, z = s * (0.34 + 0.12 * i), -1.95 + 0.34 * i, -0.42 - 0.27 * i
            k.sweep("ivory", [(x, y + 0.4, z), (x, y + 2.75, z)], 0.055, 6)
            k.gem("glow", (x, y, z), (x, y + 0.56, z), 0.14, 4, 0.6)
            k.lathe("gold", [(y + 0.48, 0.1), (y + 0.62, 0.1)], x=x, z=z, n=6)
            k.gem("blue", (x, y + 2.6, z), (x, y + 3.0, z), 0.09, 4, 0.4)
            for q in (-1, 1):
                feather(k, "ivory", (x, y + 2.1, z), (x + q * 0.13, y + 2.65, z + 0.13), 0.09)
        k.sweep("gold", [(0, -0.05, -0.32), (s * 0.4, -0.05, -0.42), (s * 0.68, 0.0, -0.95)], 0.07, 5)
        k.sweep("gold", [(0, 0.55, -0.32), (s * 0.4, 0.55, -0.42), (s * 0.68, 0.6, -0.95)], 0.07, 5)
        for i in range(3):
            feather(k, "ivory" if i != 1 else "gold", (s * 0.1, 0.85, -0.3), (s * (0.75 - 0.12 * i), 1.75 + 0.1 * i, -0.02 - 0.22 * i), 0.16)


@weapon("Missiles_Astral", "Comet Swarm", brass="e8b04a", navy="26356f", glow="ffd35c", glowhot="fff6c8", blue="4f9dff", red="ff7a4d", ice="b5e8ff", violet="8a6cf0", green="58d6a4")
def orrery(k):
    shoe(k, "navy", y=0.2)
    c = V((0, 0.2, -0.72))
    rod(k, "brass", -0.45, 0.2, 0.09)
    k.ball("glow", c, 0.3, 2, 0.05)
    for i in range(8):
        p = polar(1, 45 * i)
        k.sweep("glowhot", [c + V((p.x, p.z, 0)) * 0.26, c + V((p.x, p.z, 0)) * 0.44], [0.09, 0], 4)
    for R, r, a in ((0.55, 0.035, 0.3), (0.8, 0.035, 0), (1.05, 0.03, 0)):
        k.sweep("brass", [c + V((min(0.87, max(-0.87, R * cos(tau * i / 24))), R * 1.35 * sin(tau * i / 24), 0.1 * a * cos(tau * i / 24))) for i in range(24)], r, 4, closed=True)
    planets = ((-0.45, -0.72, 0.17, "red"), (0.5, -0.95, 0.2, "blue"), (-0.62, -1.2, 0.18, "violet"), (0.0, -1.42, 0.24, "ice"), (0.8, 0.5, 0.17, "green"), (-0.8, 0.6, 0.2, "red"), (0.2, 1.62, 0.22, "blue"))
    for i, (x, y, r, col) in enumerate(planets):  # each planet is a warhead with a comet tail
        p = V((x, y, -0.72))
        k.ball(col, p, r, 1)
        k.lathe("glow", [(y + r * 0.5, r * 0.8), (y + r + 0.55, 0)], x=x, z=-0.72, n=6)
        k.lathe("glowhot", [(y - r * 1.9, 0), (y - r * 0.7, r * 0.6)], x=x, z=-0.72, n=6)
        k.sweep("brass", [p, (x, y, -1.1 - 0.06 * (i % 3))], 0.025, 4)
        k.ball("brass", (x, y, -1.12 - 0.06 * (i % 3)), 0.06, 1)
    k.torus("glowhot", (0, -1.42, -0.72), 0.37, 0.05, 14, 4, axis=(0.3, 0.3, 1))
    k.sweep("brass", [(0, 0.2, -0.95), (0, 0.2, -1.36)], [0.1, 0.16], 7, up=(0, 1, 0))
    k.gear("brass", (0, 0.2, -1.2), 0.36, 0.1, 10, axis=(0, 0, 1))


@weapon("Missiles_Ethereal", "Wraith Seekers", wood="28444c", lid="3b626a", nail="9fc9c4", ghost="c9fff0", veil="7fdcd0", dark="0f2529", glow="6dffd8")
def coffin(k):
    shoe(k, "wood", y=0.45)
    o = [(-0.55, 0.36), (0.1, 0.62), (1.75, 0.34)]
    k.hull("wood", [(s * w, y, z) for y, w in o for s in (-1, 1) for z in (-0.24, -1.0)])
    k.hull("lid", [(s * w * 1.06 + 0.14, y * 1.02 - 0.02, z - 0.1 * (s > 0)) for y, w in o for s in (-1, 1) for z in (-1.04, -1.16)])  # lid slid askew below
    k.box("nail", (0.14, 0.45, -1.24), (0.12, 1.1, 0.08), 0.03)
    k.box("nail", (0.14, 0.2, -1.24), (0.56, 0.12, 0.08), 0.03)
    k.hull("dark", [(s * w * 0.84, y, z) for y, w in ((-0.58, 0.36), (-0.2, 0.46)) for s in (-1, 1) for z in (-0.34, -0.92)])
    for s in (-1, 1):
        for y, w in ((0.1, 0.62), (0.9, 0.5), (1.6, 0.37)):
            k.ball("nail", (s * w, y, -0.62), 0.09, 1)
    for i, (x, y, z, r) in enumerate(((0, -1.72, -0.56, 0.23), (0.45, -1.2, -0.42, 0.18), (-0.45, -1.25, -0.5, 0.19), (0.26, -1.1, -0.95, 0.17), (-0.3, -1.5, -0.98, 0.19))):
        k.sweep("ghost" if i % 2 == 0 else "veil", [(x, y - r * 0.8, z), (x, y - r * 0.2, z), (x, y + r, z), (x * 0.75, y + 2.4 * r, z + 0.06 * (-1) ** i), (x * 0.4, -0.45, z * 0.5 - 0.32)], [r * 0.5, r, r * 1.02, r * 0.66, r * 0.3], 7)
        for s in (-1, 1):
            k.ball("dark", (x + s * r * 0.42, y - r * 0.55, z + r * 0.25), (r * 0.26, r * 0.3, r * 0.36), 1)
        k.ball("dark", (x, y - r * 0.68, z - r * 0.32), (r * 0.22, r * 0.25, r * 0.32), 1)
    k.lathe("glow", [(-0.6, 0.26), (-0.85, 0)], z=-0.62, n=6)
    for s in (-1, 1):
        k.sweep("glow", [(s * 0.3, 1.6, -0.6), (s * 0.34, 1.9, -0.52), (s * 0.24, 2.15, -0.4)], [0.12, 0.09, 0], 5)


@weapon("Missiles_Infinite", "Infinity Barrage", white="fffdf5", gold="ffcf4a", dark="1c1f33", glass="c2f4ff", glow="59f3ff", glowhot="e8ffff")
def hourglass(k):
    shoe(k, "dark", y=0.3)
    z = -0.7
    k.lathe("glass", [(-0.62, 0.5), (-0.3, 0.42), (0.22, 0.1), (0.38, 0.1), (0.9, 0.42), (1.2, 0.5)], z=z, n=10)
    k.lathe("glow", [(-0.6, 0.53), (-0.42, 0.51), (-0.2, 0.42)], z=z, n=10)  # sand still to fall
    k.lathe("glow", [(0.75, 0.38), (0.98, 0.48), (1.18, 0.53)], z=z, n=10)
    k.lathe("glowhot", [(0.18, 0.135), (0.42, 0.135)], z=z, n=8)
    for y in (-0.72, 1.3):
        k.lathe("gold", [(y - 0.1, 0.66), (y + 0.1, 0.66)], z=z, n=6, turn=0)
        k.lathe("white", [(y - 0.16, 0.54), (y + 0.16, 0.54)], z=z, n=6, turn=0)
    for i in range(6):
        p = polar(0.585, 60 * i, 0, z)
        if i % 2:
            k.sweep("white", [(p.x, -0.7, p.z), (p.x, 1.3, p.z)], 0.065, 6)
            k.ball("gold", (p.x, 0.3, p.z), 0.11, 1)
        q = polar(0.38, 60 * i + 30, 0, z)
        rocket(k, "white", "glow", (q.x, -1.75, q.z), 0.95, 0.12, "gold", n=6)
    rocket(k, "gold", "glowhot", (0, -2.0, z), 1.2, 0.13, n=6)
    k.lathe("dark", [(1.4, 0.34), (1.6, 0.2)], z=z, n=6)
    k.lathe("glow", [(1.55, 0.16), (2.0, 0)], z=z, n=6)
    P = []
    for i in range(22):
        t = tau * i / 22
        P.append((0.34 * cos(t), 0.3 + 0.1 * sin(t), z - 0.02 + 0.34 * sin(t) * cos(t) - 0.0))
    k.sweep("gold", [(x * 1.5, y, zz) for x, y, zz in P], 0.045, 5, closed=True, up=(0, 1, 0))
