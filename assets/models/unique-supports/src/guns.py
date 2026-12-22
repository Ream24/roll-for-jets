from designs import *

RAINBOW = ("red", "orange", "yellow", "green", "blue", "violet")
CRAYON = dict(red="ff4d5e", orange="ff9330", yellow="ffdd3c", green="3fd47a", blue="3f9bff", violet="a65bff")


@weapon("Autocannon_Uncommon", "Machine Gun", teal="2fa88f", cream="f6ecd2", dark="24313a", brass="e0a53a", red="e5484d", paper="ffffff")
def typewriter(k):
    shoe(k, "dark", y=0.25)
    k.hull("teal", [(s * x, y, z) for s in (-1, 1) for x, y, z in ((0.7, 1.05, -0.2), (0.7, 1.05, -1.1), (0.62, -0.15, -0.2), (0.74, -0.75, -1.1), (0.68, -0.75, -0.98))])
    k.box("cream", (0, 0.2, -1.14), (1.56, 1.9, 0.14), 0.05)
    for row in range(3):  # keys down the front slope
        for i in range(5):
            y, z = -0.3 - 0.17 * row, -0.42 - 0.22 * row
            k.sweep("cream" if (i + row) % 4 else "red", [(-0.48 + 0.24 * i, y + 0.08, z - 0.02), (-0.48 + 0.24 * i, y - 0.1, z + 0.06)], 0.095, 7)
    k.sweep("dark", [(-0.86, 0.75, -0.3), (0.86, 0.75, -0.3)], 0.2, 9)  # roller
    for s in (-1, 1):
        k.sweep("brass", [(s * 0.84, 0.75, -0.3), (s * 0.98, 0.75, -0.3)], 0.15, 8)
        k.sweep("brass", [(s * 0.3, 0.8, -0.72), (s * 0.3, 1.2, -0.72)], 0.24, 9)  # ribbon spools at the back
    k.sweep("dark", [(0, -0.1, -0.56), (0, -1.5, -0.55)], [0.2, 0.15], 8)
    for y in (-0.8, -1.0, -1.2):
        k.lathe("brass", [(y, 0.2), (y - 0.08, 0.2)], z=-0.55, n=8)
    k.lathe("teal", [(-1.4, 0.17), (-2.1, 0.17), (-2.3, 0.25)], z=-0.55, n=8)
    k.lathe("dark", [(-2.32, 0.14), (-2.2, 0.14)], z=-0.55, n=8)
    k.sweep("dark", [(0.6, 0.2, -0.5), (0.74, 0.2, -0.62)] + [(0.74 + 0.16 * sin(0.36 * i), 0.2, -0.62 - 0.11 * i) for i in range(1, 7)], 0.05, 4)
    for i in range(7):  # the belt it types is made of rounds
        a = 0.36 * i
        k.sweep("brass", [(0.74 + 0.16 * sin(a), 0.1 - 0.28, -0.62 - 0.11 * i), (0.74 + 0.16 * sin(a), 0.3, -0.62 - 0.11 * i)], [0.0, 0.055], 5)


@weapon("Autocannon_Rare", "Twin Cannons", blue="3b7fd9", navy="1c3a6e", belly="eaf3fb", gum="ff7d8c", tooth="ffffff", dark="161c28")
def sharks(k):
    shoe(k, "navy", y=0.2, w=0.8)
    k.box("navy", (0, 0.2, -0.3), (0.9, 0.7, 0.24), 0.08)
    for s in (-1, 1):
        x = s * 0.45
        P = [(x, -1.0, -0.62), (x, -0.5, -0.66), (x, 0.2, -0.68), (x, 0.9, -0.66), (x * 1.12, 1.5, -0.62)]
        k.sweep("blue", P, [0.33, 0.42, 0.42, 0.28, 0.12], 8)
        k.sweep("belly", [(p[0], p[1], p[2] - 0.09) for p in P], [0.29, 0.37, 0.37, 0.23, 0.09], 8)
        k.hull("blue", [(x + a, y, z) for y, w, z0, z1 in ((-0.95, 0.33, -0.5, -0.3), (-1.45, 0.26, -0.42, -0.3), (-1.85, 0.07, -0.38, -0.34)) for a in (-w, w) for z in (z0, z1)])
        k.hull("belly", [(x + a, y, z) for y, w, z0, z1 in ((-0.9, 0.3, -1.02, -0.88), (-1.35, 0.23, -0.96, -0.88), (-1.6, 0.08, -0.93, -0.89)) for a in (-w, w) for z in (z0, z1)])
        k.lathe("gum", [(-0.9, 0.3), (-1.05, 0.24)], x=x, z=-0.65, n=8)
        for i in range(5):
            t = -1 + i / 2
            k.sweep("tooth", [(x + 0.23 * t, -1.52 + 0.3 * t * t, -0.4), (x + 0.23 * t, -1.52 + 0.3 * t * t, -0.58)], [0.06, 0], 4)
            k.sweep("tooth", [(x + 0.2 * t, -1.36 + 0.28 * t * t, -0.9), (x + 0.2 * t, -1.36 + 0.28 * t * t, -0.74)], [0.055, 0], 4)
        k.lathe("dark", [(-0.9, 0.13), (-2.1, 0.12), (-2.3, 0.17)], x=x, z=-0.66, n=8)
        k.ball("tooth", (x + s * 0.27, -1.05, -0.42), 0.08, 1)
        k.ball("dark", (x + s * 0.31, -1.09, -0.41), 0.05, 1)
        for i in range(3):
            k.box("navy", (x + s * 0.38, -0.5 + 0.15 * i, -0.62), (0.08, 0.05, 0.3), 0.02, rot=(0.3, 0, 0))
        k.plate("navy", [(-0.3, 0), (0.3, 0), (0.45, 0.38)], 0.09, (x + s * 0.3, 0.1, -0.85), y=(s * 0.8, 0, -0.75))
        k.plate("navy", [(0, 0.05), (0.62, 0.42), (0.38, 0), (0.58, -0.36), (0, -0.05)], 0.09, (x * 1.1, 1.35, -0.62))
        k.plate("navy", [(-0.25, 0), (0.25, 0), (0.42, 0.42)], 0.09, (x, 0.75, -0.42), y=(s * 0.5, 0, 1))


@weapon("Autocannon_Epic", "Rotary Cannon", steel="b9c3d4", dark="272238", violet="8c46f5", brass="f0a92e", glow="e08bff")
def drill(k):
    shoe(k, "dark", y=0.6)
    z = -0.7
    k.box("dark", (0, 0.65, -0.42), (0.6, 0.9, 0.6), 0.1)
    k.lathe("violet", [(0.05, 0.4), (0.3, 0.56), (1.0, 0.56), (1.3, 0.38)], z=z, n=8)
    k.lathe("dark", [(1.3, 0.3), (1.75, 0.24)], z=z, n=8)
    k.lathe("glow", [(1.7, 0.15), (1.8, 0.15)], z=z, n=8)
    for y in (0.5, 0.75):
        k.lathe("glow", [(y, 0.59), (y + 0.09, 0.59)], z=z, n=8)
    k.gear("brass", (0, -0.12, z), 0.72, 0.22, 10)
    k.gear("steel", (0, -0.4, z), 0.6, 0.16, 8)
    for s in (-1, 1):  # drive gears on the flanks
        k.gear("brass", (s * 0.64, 0.72, z - 0.12), 0.4, 0.16, 8, axis=(1, 0, 0))
        k.sweep("dark", [(s * 0.5, 0.72, z - 0.12), (s * 0.78, 0.72, z - 0.12)], 0.12, 6)
    k.lathe("dark", [(-0.3, 0.4), (-2.1, 0.06)], z=z + 0.03, n=8)
    n = 26  # one screw thread wound to the point
    k.sweep("steel", [polar(0.47 * (1 - i / n) + 0.04, 62 * i, -0.52 - 1.72 * i / n, z + 0.03) for i in range(n)], [0.13 * (1 - 0.7 * i / n) for i in range(n)], 5)
    k.lathe("glow", [(-2.05, 0.09), (-2.42, 0)], z=z + 0.03, n=6)


@weapon("Autocannon_Mythic", "Ion Repeater", dark="2a1630", pink="ff2f74", rose="ff9ab8", orange="ff9238", glow="ff8fd6", glowhot="fff0fa")
def atom(k):
    shoe(k, "dark", y=0.2)
    c = V((0, -0.1, -0.7))
    rod(k, "dark", -0.4, 0.2, 0.16)
    k.ball("glowhot", c, 0.2, 1)
    rng = [(1, 0, 0), (-1, 0.2, 0.1), (0.1, 1, 0.3), (0, -1, 0.2), (0.2, 0.1, 1), (-0.1, 0.1, -1), (0.6, 0.6, -0.5), (-0.6, -0.6, 0.6), (-0.6, 0.6, -0.5), (0.6, -0.6, 0.6)]
    for i, d in enumerate(rng):
        k.ball("pink" if i % 2 else "rose", c + V(d).normalized() * 0.23, 0.17, 1)
    for i, ax in enumerate(((0.95, 0.25, 0.45), (-0.95, 0.25, 0.45), (0, 0.35, 1))):
        q = V((0, 0, 1)).rotation_difference(V(ax))
        P = [c + q @ V((0.95 * cos(tau * j / 22), 0.95 * sin(tau * j / 22), 0)) for j in range(22)]
        P = [V((max(-0.88, min(0.88, p.x)), p.y * 1.5, -0.7 + (p.z + 0.7) * 0.68)) for p in P]
        k.sweep("orange" if i < 2 else "pink", P, 0.05, 5, closed=True, up=ax)
        for j in (3 + 4 * i, 14 + 3 * i):
            k.ball("glow", P[j], 0.12, 1)
    k.lathe("dark", [(-0.35, 0.18), (-1.5, 0.13)], z=-0.58, n=7)
    for i in range(4):
        k.lathe("pink", [(-0.75 - 0.22 * i, 0.22 - 0.015 * i), (-0.85 - 0.22 * i, 0.22 - 0.015 * i)], z=-0.58, n=8)
    k.lathe("orange", [(-1.5, 0.15), (-1.8, 0.25), (-2.0, 0.22)], z=-0.57, n=8)
    k.lathe("glow", [(-1.95, 0.15), (-2.35, 0)], z=-0.56, n=6)
    k.lathe("dark", [(0.3, 0.2), (0.9, 0.3), (1.2, 0.18)], z=-0.7, n=7)
    k.lathe("glow", [(1.15, 0.14), (1.6, 0)], z=-0.7, n=6)


@weapon("Autocannon_Chromatic", "Spectrum Gatling", box="fff6e6", dark="33304a", glow="ffffff", tip="f5dcb8", **CRAYON)
def crayons(k):
    shoe(k, "dark", y=0.6)
    z = -0.68
    k.lathe("box", [(1.45, 0.4), (1.3, 0.6), (0.0, 0.64), (-0.15, 0.6)], z=z, n=6, turn=0)
    for i, c in enumerate(RAINBOW):  # crayon box stripes
        k.lathe(c, [(0.2 + 0.17 * i, 0.67), (0.31 + 0.17 * i, 0.67)], z=z, n=6, turn=0)
        a = 60 * i + 30
        p = polar(0.33, a, 0, z)
        k.lathe(c, [(0.0, 0.155), (-1.62, 0.155)], x=p.x, z=p.z, n=8)
        k.lathe("dark", [(-0.5, 0.165), (-0.56, 0.165)], x=p.x, z=p.z, n=8)
        k.lathe("dark", [(-1.3, 0.165), (-1.36, 0.165)], x=p.x, z=p.z, n=8)
        k.lathe(c, [(-1.6, 0.125), (-1.72, 0.12), (-2.12, 0.035), (-2.14, 0.0)], x=p.x, z=p.z, n=8)
    k.lathe("dark", [(-0.05, 0.12), (-1.5, 0.12)], z=z, n=6)
    k.lathe("glow", [(-1.45, 0.12), (-1.9, 0)], z=z, n=6)
    k.ring("box", (0, -0.95, z), 0.58, 0.43, 0.2, 12)
    k.lathe("dark", [(1.4, 0.25), (1.7, 0.2)], z=z, n=6)


@weapon("Autocannon_DarkMatter", "Graviton Gun", void="0d0918", hull="33265c", edge="7a55e6", glow="b77bff", glowhot="f3d5ff")
def gyroscope(k):
    shoe(k, "hull", y=0.1)
    c = (0, 0.1, -0.72)
    k.gem("glowhot", (0, 0.1, -1.05), (0, 0.1, -0.39), 0.2, 6, 0.5)
    k.torus("hull", c, 0.7, 0.085, 16, 5, axis=(0, 1, 0))
    k.torus("edge", c, 0.55, 0.07, 14, 5, axis=(1, 0.5, 0.25))
    k.torus("glow", c, 0.42, 0.05, 14, 4, axis=(0.3, -0.5, 1))
    for d in ((0.7, 0, 0), (-0.7, 0, 0), (0, 0, -0.68)):
        k.box("void", V(c) + V(d), (0.24, 0.3, 0.24), 0.05)
    k.box("void", (0, 0.1, -0.12), (0.3, 0.5, 0.24), 0.05)
    for s in (-1, 1):  # split barrel fed from the ring
        k.sweep("hull", [(s * 0.66, 0.0, -0.72), (s * 0.6, -0.7, -0.66), (s * 0.3, -1.3, -0.58), (s * 0.17, -2.3, -0.55)], [0.13, 0.16, 0.13, 0.05], 5)
        k.sweep("edge", [(s * 0.74, -0.3, -0.7), (s * 0.7, -0.75, -0.66), (s * 0.42, -1.25, -0.58)], [0, 0.07, 0], 4)
        k.sweep("hull", [(s * 0.6, 0.25, -0.72), (s * 0.46, 0.9, -0.72), (s * 0.12, 1.5, -0.7)], [0.12, 0.14, 0.06], 5)
        k.sweep("glow", [(s * 0.66, 0.35, -0.72), (s * 0.54, 0.9, -0.72), (s * 0.24, 1.4, -0.7)], [0, 0.07, 0], 4)
    for i in range(5):  # rounds floating between the rails
        k.ball("void" if i % 2 else "glow", (0, -0.55 - 0.36 * i, -0.68 + 0.03 * i), 0.15 - 0.017 * i, 1)
    k.gem("glowhot", (0, 1.2, -0.7), (0, 1.95, -0.7), 0.14, 5, 0.3)


@weapon("Autocannon_Godly", "Judgement Gun", ivory="fff8e8", gold="ffc42e", walnut="7a4325", dark="4d2a18", glow="fff3a0", blue="58b8ff")
def judgement(k):
    shoe(k, "gold", y=0.3)
    z = -0.6
    rod(k, "gold", -0.3, 0.3, 0.16)
    # a gavel head is the gun, its handle the tail
    k.lathe("walnut", [(0.75, 0.3), (0.65, 0.44), (0.3, 0.44), (0.2, 0.34), (-0.6, 0.34), (-0.7, 0.44), (-1.05, 0.44), (-1.15, 0.34)], z=z, n=10)
    for y in (0.48, -0.88):
        k.lathe("gold", [(y + 0.09, 0.475), (y - 0.09, 0.475)], z=z, n=10)
    k.lathe("gold", [(-0.1, 0.4), (-0.34, 0.4)], z=z, n=10)
    k.lathe("ivory", [(-1.1, 0.24), (-1.75, 0.2), (-2.05, 0.3), (-2.2, 0.3)], z=z + 0.03, n=10)
    k.ring("gold", (0, -2.18, z + 0.03), 0.34, 0.2, 0.16, 10)
    k.lathe("glow", [(-2.24, 0.12), (-2.1, 0.21)], z=z + 0.03, n=8)
    k.sweep("walnut", [(0, 0.7, z), (0, 1.9, z)], [0.13, 0.1], 7)
    k.ball("gold", (0, 1.95, z), 0.18, 1)
    # the scales hang either side
    k.sweep("gold", [(-0.8, -0.22, -0.66), (0, -0.22, -0.34), (0.8, -0.22, -0.66)], 0.07, 5)
    for s in (-1, 1):
        t = V((s * 0.74, -0.22, -0.66))
        k.ball("gold", t, 0.1, 1)
        for i in range(3):
            w = tau * i / 3
            k.sweep("gold", [t, V((s * 0.7 + 0.24 * cos(w), -0.22 + 0.24 * sin(w), -1.16))], 0.022, 4)
        k.sweep("ivory", [(s * 0.7, -0.22, -1.12), (s * 0.7, -0.22, -1.2), (s * 0.7, -0.22, -1.34)], [0.3, 0.3, 0.12], 9, up=(0, 1, 0))
        k.gem("glow" if s > 0 else "blue", (s * 0.7, -0.22, -1.14), (s * 0.7, -0.22, -0.84), 0.13, 5, 0.4)


@weapon("Autocannon_Astral", "Starfall Array", navy="26356f", brass="e8b04a", ivory="eef1ff", glow="8fd9ff", glowhot="ffffff", star="ffe27a")
def telescope(k):
    shoe(k, "brass", y=0.4)
    z = -0.64
    rod(k, "brass", -0.35, 0.4, 0.14)
    for a, b, r in ((1.6, 0.9, 0.2), (0.95, 0.1, 0.29), (0.15, -0.8, 0.39), (-0.75, -1.85, 0.5)):  # draw tubes
        k.lathe("navy", [(a, r), (b, r)], z=z, n=10)
        k.lathe("brass", [(b + 0.06, r + 0.06), (b - 0.08, r + 0.06)], z=z, n=10)
    k.ring("brass", (0, -1.95, z), 0.6, 0.46, 0.3, 10)
    k.lathe("glow", [(-1.98, 0.3), (-1.9, 0.47)], z=z, n=10)
    k.gem("glowhot", (0, -1.9, z), (0, -2.3, z), 0.16, 5, 0.3)
    k.lathe("brass", [(1.55, 0.25), (1.8, 0.28), (1.9, 0.2)], z=z, n=10)
    k.sweep("ivory", [(0.44, 0.5, -0.3), (0.5, -1.0, -0.26)], 0.1, 7)  # finder scope
    k.sweep("brass", [(0.5, -1.0, -0.26), (0.5, -1.16, -0.26)], 0.14, 7)
    for s in (-1, 1):  # painted constellations
        P = [(-1.6, 0.14), (-1.3, -0.08), (-1.02, 0.18), (-0.6, 0.02), (-0.28, -0.12)]
        Q = [V((s * (0.53 if y < -0.8 else 0.42), y, z + dz)) for y, dz in P]
        for a, b in zip(Q, Q[1:]):
            k.sweep("ivory", [a, b], 0.02, 4)
        for q in Q:
            k.gem("star", q - V((s * 0.06, 0, 0)), q + V((s * 0.09, 0, 0)), 0.09, 4, 0.5)
        k.gear("brass", (s * 0.42, 0.5, z), 0.24, 0.12, 8, axis=(1, 0, 0))
    k.plate("star", [(0.3 * r * cos(tau * i / 10), 0.3 * r * sin(tau * i / 10)) for i in range(10) for r in ((1, 0.45)[i % 2],)], 0.1, (0, 0.6, -1.08))


@weapon("Autocannon_Ethereal", "Phantom Repeater", case="24434a", ghost="bff7e8", pipe="6aa7a5", dark="0f2529", glow="6dffd8", glowhot="f0fff9")
def organ(k):
    shoe(k, "case", y=0.5)
    k.box("case", (0, 0.65, -0.72), (1.5, 0.8, 1.05), 0.12)
    k.plate("case", [(-0.85, 0), (0, 0.24), (0.85, 0), (0.7, -0.14), (-0.7, -0.14)], 0.9, (0, 0.65, -0.24), x=(1, 0, 0), y=(0, 0, 1), edge=0.95)
    k.box("ghost", (0, 1.15, -0.86), (1.2, 0.36, 0.1), 0.03)
    for i in range(7):  # black keys, then the pipes: tall in the middle
        t = (i - 3) / 3
        k.box("dark", (0.165 * (i - 3), 1.14, -0.8), (0.07, 0.26, 0.07), 0.02)
        l = -2.2 + 1.05 * abs(t)
        x, z = 0.215 * (i - 3), -0.46 - 0.12 * abs(t)
        k.lathe("pipe", [(0.4, 0.1), (l, 0.1)], x=x, z=z, n=7)
        k.lathe("ghost", [(l + 0.05, 0.125), (l - 0.06, 0.125)], x=x, z=z, n=7)
        k.lathe("glow", [(l - 0.04, 0.085), (l - 0.38, 0)], x=x, z=z, n=5)
    for i in range(5):  # lower rank
        x, l = 0.25 * (i - 2), -1.35 + 0.35 * abs(i - 2)
        k.lathe("pipe", [(0.4, 0.115), (l, 0.115)], x=x, z=-0.82, n=7)
        k.lathe("ghost", [(l + 0.05, 0.14), (l - 0.06, 0.14)], x=x, z=-0.82, n=7)
    for s in (-1, 1):  # something lives in it
        k.gem("glowhot", (s * 0.12, 0.2, -1.04), (s * 0.42, 0.2, -0.98), 0.09, 5, 0.6)
        k.sweep("ghost", [(s * 0.7, 0.9, -0.6), (s * 0.86, 1.3, -0.46), (s * 0.74, 1.7, -0.6), (s * 0.84, 2.0, -0.44)], [0.14, 0.13, 0.08, 0], 6)
