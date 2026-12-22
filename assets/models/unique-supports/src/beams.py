from designs import *


@weapon("Laser_Common", "Spot Lamp", shade="e8584a", arm="c9ced6", dark="3a4048", spring="f2c14e", glow="fff0a0", white="ffffff")
def desk_lamp(k):
    shoe(k, "dark", y=0.9)
    k.sweep("dark", [(0, 0.9, -0.1), (0, 0.9, -0.3)], [0.26, 0.2], 8, up=(0, 1, 0))
    for a, b in (((0, 0.9, -0.3), (0, 1.5, -1.1)), ((0, 1.5, -1.1), (0, -0.7, -0.62))):
        for s in (-1, 1):
            k.sweep("arm", [(s * 0.13, a[1], a[2]), (s * 0.13, b[1], b[2])], 0.055, 5)
    for p in ((0, 0.9, -0.3), (0, 1.5, -1.1), (0, -0.7, -0.62)):
        k.sweep("dark", [(-0.24, p[1], p[2]), (0.24, p[1], p[2])], 0.14, 8)
        k.sweep("spring", [(-0.29, p[1], p[2]), (0.29, p[1], p[2])], 0.075, 6)
    n = 26
    k.sweep("spring", [(0.085 * cos(1.6 * i), 1.15 - 1.15 * i / n, -1.0 + 0.25 * i / n + 0.085 * sin(1.6 * i)) for i in range(n)], 0.03, 4)
    k.lathe("dark", [(-0.6, 0.16), (-0.85, 0.22)], z=-0.58, n=8)
    k.lathe("shade", [(-0.8, 0.2), (-1.0, 0.33), (-1.75, 0.7), (-1.85, 0.7)], z=-0.56, n=12)
    k.ring("white", (0, -1.86, -0.56), 0.73, 0.6, 0.1, 12)
    k.lathe("glow", [(-1.8, 0.58), (-1.92, 0.5)], z=-0.56, n=12)
    k.ball("glow", (0, -2.0, -0.56), (0.3, 0.32, 0.3), 1)
    k.sweep("dark", [(0, 1.5, -1.1), (0.1, 1.75, -0.8), (-0.05, 1.8, -0.4), (0, 1.3, -0.14)], 0.04, 5)


@weapon("Laser_Uncommon", "Pulse Laser", heart="e83f5b", deep="a81f3f", pipe="5fa8d8", steel="b9c4c9", dark="2b3238", glow="8dffb0", shine="ffb3c0")
def heart(k):
    shoe(k, "dark", y=0.2)
    z = -0.6
    for s in (-1, 1):
        k.ball("heart", (s * 0.27, 0.35, z), (0.42, 0.5, 0.42), 2)
    k.sweep("heart", [(0, 0.3, z), (0, -0.2, z - 0.02), (0, -0.7, z - 0.03), (0, -1.1, z)], [0.5, 0.52, 0.34, 0.14], 9, sx=1.12, sz=0.86)
    k.ball("shine", (0.42, 0.12, z + 0.26), (0.12, 0.2, 0.09), 1)
    k.sweep("deep", [(0, 0.75, -0.3), (0.05, 0.1, -0.98), (0, -0.7, -0.88)], [0.05, 0.08, 0.04], 5)
    # vessels, plumbed like an engine
    k.sweep("pipe", [(-0.25, 0.55, -0.7), (-0.3, 1.1, -0.66), (-0.66, 1.35, -0.7), (-0.78, 0.9, -0.8), (-0.72, 0.1, -0.86), (-0.35, -0.75, -0.72)], [0.17, 0.17, 0.15, 0.14, 0.13, 0.1], 7)
    k.sweep("deep", [(0.25, 0.55, -0.7), (0.3, 1.1, -0.62), (0.62, 1.4, -0.7), (0.8, 0.95, -0.84), (0.72, 0.1, -0.9), (0.35, -0.75, -0.74)], [0.18, 0.18, 0.15, 0.14, 0.13, 0.1], 7)
    k.sweep("heart", [(0, 0.7, -0.6), (0, 1.3, -0.5), (0, 1.75, -0.62)], [0.18, 0.17, 0.2], 7)
    for s in (-1, 1):
        k.ring("steel", (s * 0.76, 0.5, -0.84), 0.2, 0.12, 0.14, 8)
        k.gear("steel", (s * 0.8, 0.5, -1.06), 0.15, 0.07, 6, axis=(0, 0, 1))
    k.lathe("steel", [(-0.95, 0.24), (-1.25, 0.24)], z=-0.56, n=8)
    k.lathe("dark", [(-1.2, 0.17), (-2.1, 0.13)], z=-0.53, n=8)
    for y in (-1.45, -1.7, -1.95):
        k.lathe("heart", [(y, 0.2), (y - 0.09, 0.2)], z=-0.52, n=8)
    k.lathe("glow", [(-2.08, 0.13), (-2.55, 0)], z=-0.5, n=6)
    P = [(0.0, 0.0), (0.12, 0.0), (0.2, 0.2), (0.32, -0.22), (0.42, 0.1), (0.5, 0.0), (0.66, 0.0)]
    for s in (-1, 1):  # heartbeat
        for (a, b), (c, d) in zip(P, P[1:]):
            k.sweep("glow", [(s * 0.52, -0.28 + a, -0.55 + b), (s * 0.55, -0.28 + c, -0.55 + d)], 0.035, 4)


@weapon("Laser_Rare", "Beam Lance", white="f3f6fb", blue="2f6fe0", steel="aeb9c8", dark="25304a", gold="f2c14e", glow="8fdcff", red="e5484d")
def lance(k):
    shoe(k, "dark", y=0.6)
    z = -0.55
    rod(k, "dark", -0.4, 0.6, 0.15)
    n = 7
    for i in range(n):  # striped jousting lance
        a, b = 0.1 - 2.4 * i / n, 0.1 - 2.4 * (i + 1) / n
        k.lathe("blue" if i % 2 else "white", [(a, 0.26 * (1 - 0.8 * i / n)), (b, 0.26 * (1 - 0.8 * (i + 1) / n))], z=z, n=9)
    k.lathe("glow", [(-2.26, 0.11), (-2.62, 0)], z=z, n=6)
    k.lathe("steel", [(0.05, 0.5), (0.18, 0.4), (0.4, 0.22)], z=z, n=10)  # vamplate
    k.ring("gold", (0, 0.05, z), 0.55, 0.42, 0.1, 10)
    k.lathe("dark", [(0.35, 0.13), (1.0, 0.13)], z=z, n=7)
    k.lathe("white", [(0.95, 0.17), (1.15, 0.24), (1.75, 0.12)], z=z, n=9)
    k.ball("gold", (0, 1.8, z), 0.16, 1)
    # heater shield hung beneath
    o = [(-0.6, 0.0), (-0.35, 0.07), (0.0, 0.0), (0.35, 0.07), (0.6, 0.0), (0.55, -0.42), (0.0, -0.95), (-0.55, -0.42)]
    k.plate("steel", o, 0.12, (0, -0.22, -0.52), x=(1, 0, 0), y=(0, 0.12, 1), edge=0.92)
    k.plate("blue", [(u * 0.84, v * 0.84 - 0.05) for u, v in o], 0.12, (0, -0.28, -0.52), x=(1, 0, 0), y=(0, 0.12, 1), edge=0.92)
    k.box("white", (0, -0.38, -0.94), (0.12, 0.06, 0.62), 0.02)
    k.box("white", (0, -0.38, -0.84), (0.72, 0.06, 0.12), 0.02)
    k.plate("red", [(0, 0), (0, -0.42), (0.35, -0.3), (0.9, -0.44), (0.68, -0.22), (0.95, 0.0)], 0.06, (0, 0.75, -0.66))


@weapon("Laser_Epic", "Ion Lance", ice="b9ecff", frost="ffffff", steel="7f6bd9", dark="2a2350", glow="7fe0ff", violet="a65bff")
def ice_fork(k):
    shoe(k, "dark", y=0.8)
    z = -0.55
    k.box("dark", (0, 0.8, -0.3), (0.3, 0.6, 0.4), 0.06)
    k.sweep("steel", [(0, 1.95, z), (0, 0.3, z)], [0.12, 0.17], 6)
    k.ball("steel", (0, 1.98, z), 0.19, 1)
    for s in (-1, 1):
        k.sweep("steel", [(0, 0.35, z), (s * 0.34, 0.1, z), (s * 0.42, -0.3, z), (s * 0.4, -2.3, z)], [0.17, 0.17, 0.16, 0.12], 4, turn=pi / 4)
        k.gem("ice", (s * 0.4, -2.1, z), (s * 0.36, -2.62, z), 0.15, 5, 0.3)
        for y, l, a in ((-0.5, 0.5, 20), (-0.9, 0.42, -30), (-1.3, 0.36, 35), (-1.7, 0.28, -15)):  # frost growing on the tines
            d = V((s * cos(a * pi / 180), -0.5, sin(a * pi / 180)))
            k.gem("ice" if a > 0 else "frost", (s * 0.36, y, z), V((s * 0.36, y, z)) + d * l, 0.12, 5, 0.35)
    for i in range(5):  # arcs jumping the gap
        y = -0.45 - 0.38 * i
        k.sweep("glow", [(-0.32, y, z), (-0.12, y - 0.1, z + 0.09), (0.1, y + 0.08, z - 0.09), (0.32, y, z)], 0.035, 4)
    k.gem("glow", (0, -0.2, z), (0, -1.2, z), 0.12, 6, 0.4)
    for d, l, r in (((0.5, 0.4, -1), 0.8, 0.2), ((-0.5, 0.7, -0.9), 0.75, 0.19), ((0, -0.35, -1), 0.85, 0.22), ((0.95, 0.3, -0.5), 0.62, 0.16), ((-0.95, 0.1, -0.5), 0.65, 0.17), ((0, 1, -0.75), 0.8, 0.17), ((0.7, 0.9, 0.1), 0.6, 0.13), ((-0.7, 0.9, 0.05), 0.6, 0.13)):
        k.gem("ice" if r > 0.17 else "violet", (0, 0.45, z), V((0, 0.45, z)) + V(d).normalized() * l, r, 6, 0.45)


@weapon("Laser_Legendary", "Solar Lance", petal="ffc21a", petal2="ff8a1f", seed="5a3216", stem="4f9d3a", leaf="7cc24a", glow="fff3a0", dark="2e3b24")
def sunflower(k):
    shoe(k, "dark", y=0.6)
    z = -0.6
    rod(k, "stem", -0.4, 0.6, 0.14)
    k.sweep("stem", [(0, -0.85, z), (0, 0.0, z - 0.06), (0, 0.7, z), (0.06, 1.3, z - 0.14), (0, 1.9, z + 0.1)], [0.2, 0.15, 0.17, 0.13, 0.07], 7)
    for i in range(11):
        for c, r, dy, off, w in (("petal", 0.86, -1.42, 0, 0.17), ("petal2", 0.76, -1.12, 16, 0.18)):
            a = 360 * i / 11 + off
            p, q = polar(0.3, a, -1.0, z), polar(r * 0.82, a, dy, z)
            up = polar(1, a + 90)
            k.sweep(c, [p, p.lerp(q, 0.55) + V((0, -0.02, 0)), q], [w * 0.7, w, 0], 6, sx=1, sz=0.28, up=(0, 1, 0))
    k.lathe("stem", [(-0.75, 0.2), (-0.95, 0.42), (-1.05, 0.42)], z=z, n=11)
    k.lathe("seed", [(-1.0, 0.45), (-1.18, 0.42), (-1.26, 0.3)], z=z, n=11)
    for i in range(9):
        p = polar(0.33, 40 * i, -1.22, z)
        k.ball("petal2", p, 0.07, 1)
    k.lathe("glow", [(-1.2, 0.22), (-1.4, 0.17), (-2.6, 0)], z=z + 0.03, n=7)
    for s in (-1, 1):
        feather(k, "leaf", (0, 0.2, z), (s * 0.85, 0.95, z - 0.26), 0.24, (0, 0, 0.12))
        feather(k, "leaf", (0, 1.0, z - 0.1), (s * 0.66, 1.75, z + 0.22), 0.18, (0, 0, 0.08))


@weapon("Laser_Exotic", "Jade Ray", jade="2fc48c", deep="137a58", mane="ffb347", horn="fff0c8", tooth="ffffff", glow="caff6b", red="e8443a", dark="0f3327")
def dragon(k):
    shoe(k, "deep", y=0.5)
    z = -0.62
    k.sweep("jade", [(0, -0.35, z), (0, 0.2, z), (0, 0.8, z - 0.14), (0, 1.35, z - 0.05), (0, 1.9, z + 0.16)], [0.42, 0.44, 0.36, 0.26, 0.08], 8)
    for i in range(5):  # belly plates and back fire
        y = 0.05 + 0.33 * i
        k.box("horn", (0, y, z - 0.4 + 0.05 * i - 0.12 * (0 < i < 4)), (0.42 - 0.06 * i, 0.26, 0.12), 0.04)
    k.hull("jade", [(s * x, y, zz) for s in (-1, 1) for x, y, zz in ((0.44, -0.2, -0.3), (0.42, -0.2, -0.62), (0.34, -0.9, -0.28), (0.34, -0.9, -0.5), (0.27, -1.6, -0.34), (0.27, -1.6, -0.5), (0.18, -1.78, -0.42), (0.2, -0.3, -0.16))])
    k.hull("deep", [(s * x, y, zz) for s in (-1, 1) for x, y, zz in ((0.38, -0.2, -0.86), (0.34, -0.2, -1.06), (0.3, -0.9, -1.04), (0.24, -0.9, -1.2), (0.2, -1.42, -1.02), (0.15, -1.42, -1.14))])
    k.ball("red", (0, -0.75, -0.86), (0.2, 0.62, 0.11), 1)
    k.ball("glow", (0, -1.2, -0.72), 0.2, 2)
    k.gem("glow", (0, -1.2, -0.66), (0, -2.6, -0.5), 0.13, 6, 0.15)
    for s in (-1, 1):
        for i in range(4):
            y = -1.62 + 0.26 * i
            k.sweep("tooth", [(s * (0.2 + 0.03 * i), y, -0.47), (s * (0.2 + 0.03 * i), y - 0.02, -0.7 if not i else -0.62)], [0.055, 0], 4)
            k.sweep("tooth", [(s * (0.16 + 0.03 * i), y + 0.24, -1.05), (s * (0.16 + 0.03 * i), y + 0.22, -0.88)], [0.05, 0], 4)
        k.ball("jade", (s * 0.19, -1.62, -0.32), (0.11, 0.14, 0.09), 1)
        k.ball("glow", (s * 0.35, -0.86, -0.32), 0.1, 1)
        k.box("deep", (s * 0.34, -0.86, -0.2), (0.24, 0.4, 0.1), 0.03, rot=(0.25, s * 0.3, 0))
        k.sweep("horn", [(s * 0.26, -0.45, -0.24), (s * 0.42, 0.0, -0.1), (s * 0.62, 0.45, -0.14), (s * 0.7, 0.8, -0.02)], [0.12, 0.1, 0.07, 0], 6)
        k.sweep("mane", [(s * 0.24, -1.66, -0.42), (s * 0.6, -1.75, -0.5), (s * 0.82, -1.3, -0.62), (s * 0.78, -0.7, -0.56), (s * 0.88, -0.2, -0.7)], [0.05, 0.05, 0.04, 0.03, 0], 5)
        for i in range(4):
            feather(k, "mane", (s * 0.36, -0.2, -0.45 - 0.16 * i), (s * (0.8 - 0.05 * i), 0.55 + 0.1 * i, -0.35 - 0.24 * i), 0.14)
    k.sweep("mane", [(0, 1.4, z), (0, 1.7, z - 0.25), (0, 2.1, z - 0.2)], [0.12, 0.13, 0], 5, sx=0.5)


@weapon("Laser_Godly", "Halo Beam", ivory="fffaf0", gold="ffc42e", shade="d9d2c4", glow="fff3a0", glowhot="ffffff", blue="6cc3ff")
def halo(k):
    shoe(k, "gold", y=0.3)
    z = -0.62
    k.sweep("ivory", [(0, -0.95, z), (0, -0.6, z), (0, 0.0, z), (0, 0.7, z), (0, 1.3, z)], [0.18, 0.38, 0.48, 0.4, 0.16], 10)
    k.lathe("gold", [(-0.72, 0.39), (-0.86, 0.3), (-1.0, 0.22)], z=z, n=10)
    k.gem("glowhot", (0, -0.9, z), (0, -2.6, -0.5), 0.17, 6, 0.25)
    k.torus("glow", (0, -1.5, -0.57), 0.62, 0.075, 20, 6)
    k.torus("gold", (0, -1.62, -0.57), 0.72, 0.035, 20, 4)
    for i in range(8):
        k.gem("gold", polar(0.7, 45 * i + 22, -1.58, -0.57), polar(0.9 if i % 2 else 0.84, 45 * i + 22, -1.58, -0.57), 0.06, 4, 0.4)
    for s in (-1, 1):  # wings folded back along the body
        for i in range(5):
            feather(k, ("ivory", "ivory", "gold", "ivory", "shade")[i], (s * 0.42, -0.55 + 0.12 * i, z + 0.3 - 0.13 * i), (s * (0.78 - 0.05 * i), 2.05 - 0.27 * i, z + 0.5 - 0.27 * i), 0.24 - 0.015 * i, (s * 0.16, 0, 0), 0.35)
        k.ball("gold", (s * 0.44, -0.5, z + 0.12), 0.17, 1)
    k.gem("blue", (0, -0.35, z - 0.42), (0, 0.45, z - 0.42), 0.15, 5, 0.4)


@weapon("Laser_Astral", "Starlight Lance", moon="f4f0ff", crater="c3bdf0", navy="26356f", gold="ffd35c", glow="8fd9ff", glowhot="ffffff")
def moon_bow(k):
    shoe(k, "navy", y=0.2)
    z = -0.58
    rod(k, "navy", -0.4, 0.2, 0.15)
    n = 12  # the crescent is the bow
    P = [(0.88 * cos(pi + pi * i / n) * 1.0, -0.35 + 1.0 * sin(pi + pi * i / n), z) for i in range(n + 1)]
    P = [(0.72, 0.35, z)] and [(-0.62, 0.42, z)] + [p for p in P if True] + [(0.62, 0.42, z)]
    k.sweep("moon", P, [0] + [0.06 + 0.2 * sin(pi * i / n) for i in range(n + 1)] + [0], 7, sz=1.15)
    for i in (3, 5, 8):
        x, y, _ = P[i + 1]
        k.ball("crater", (x * 1.0, y - 0.02, z - 0.2), (0.11, 0.11, 0.09), 1)
    for s in (-1, 1):
        k.sweep("glow", [(s * 0.64, 0.34, z), (0, 1.35, z)], 0.028, 4)
        k.gem("gold", (s * 0.63, 0.42, z - 0.26), (s * 0.63, 0.42, z + 0.24), 0.12, 4, 0.5)
        feather(k, "gold", (0, 1.05, z), (s * 0.34, 1.75, z), 0.13)
    k.sweep("glow", [(0, 1.6, z), (0, -1.9, z + 0.04)], [0.07, 0.07], 6)
    star = [(0.42 * r * cos(tau * i / 8), 0.42 * r * sin(tau * i / 8)) for i in range(8) for r in ((1, 0.4)[i % 2],)]
    k.plate("gold", star, 0.16, (0, -1.5, z + 0.03), x=(1, 0, 0), y=(0, 0, 1), edge=0.5)
    k.gem("glowhot", (0, -1.4, z + 0.03), (0, -2.6, -0.5), 0.17, 4, 0.25)
    k.lathe("navy", [(-0.95, 0.17), (0.5, 0.2), (0.7, 0.12)], z=z, n=8)
    k.lathe("gold", [(-0.4, 0.22), (-0.52, 0.22)], z=z, n=8)
    for x, y, zz in ((0.36, 0.15, -1.0), (-0.3, -0.35, -1.1), (0.1, 0.7, -1.12)):  # stars on threads
        k.sweep("crater", [(x, y, z), (x, y, zz)], 0.015, 4)
        k.gem("glowhot", (x, y, zz - 0.13), (x, y, zz + 0.13), 0.1, 4, 0.5)


@weapon("Laser_Infinite", "Omega Lance", white="fffdf5", gold="ffcf4a", dark="1c1f33", glow="59f3ff", glowhot="e8ffff", lilac="b9b4ff")
def staircase(k):
    shoe(k, "dark", y=0.6)
    z = -0.64
    k.box("dark", (0, 0.6, -0.24), (0.34, 0.9, 0.24), 0.06)
    k.lathe("glow", [(1.7, 0.03), (1.4, 0.12), (-2.0, 0.09), (-2.62, 0)], z=z, n=7)
    n = 30
    for i in range(n):  # a stair that climbs around the beam and never arrives
        a = 27 * i
        y = 1.45 - 3.5 * i / n
        R = 0.7 - 0.38 * i / n
        d = polar(1, a)
        t = polar(1, a + 90)
        w = 0.15 - 0.06 * i / n
        k.hull("white" if i % 3 else "gold", [V((0, y + h, z)) + d * q + t * (o * w * (0.5 if q < 0.2 else 1.25)) for q in (0.13, R) for o in (-1, 1) for h in (-0.055, 0.055)])
    k.sweep("gold", [polar(0.72 - 0.38 * i / n, 27 * i, 1.45 - 3.5 * i / n + 0.02, z) for i in range(n)], 0.04, 5)
    k.sweep("lilac", [polar(0.3 - 0.1 * i / n, 27 * i + 180, 1.45 - 3.5 * i / n, z) for i in range(n)], 0.04, 5)
    k.ring("white", (0, -2.05, z + 0.04), 0.3, 0.19, 0.16, 8)
    k.gem("glowhot", (0, -2.0, z + 0.04), (0, -2.6, z + 0.1), 0.15, 6, 0.3)
    k.ring("gold", (0, 1.5, z), 0.44, 0.3, 0.14, 8)
    k.lathe("dark", [(1.45, 0.26), (1.7, 0.18)], z=z, n=8)
