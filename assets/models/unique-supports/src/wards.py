from designs import *
from guns import CRAYON


@weapon("PointDefense_Common", "Tin Shield", tin="b4bcc6", rib="8a939e", red="e5484d", dark="3a4048", copper="d98a4a", wood="b57a48")
def dustbin(k):
    shoe(k, "dark", y=0.3)
    z = -0.74
    rod(k, "dark", -0.5, 0.3, 0.13)
    k.lathe("tin", [(-0.42, 0.68), (-0.55, 0.7), (-0.66, 0.55), (-0.8, 0.2)], z=z, n=14)  # bin lid
    k.ring("rib", (0, -0.46, z), 0.74, 0.62, 0.13, 14)
    k.torus("rib", (0, -0.7, z), 0.45, 0.035, 14, 4)
    k.sweep("dark", arc((0, -0.78, z), 0.17, 180, 360, 6, "xy"), 0.05, 5)
    k.lathe("copper", [(-0.35, 0.44), (0.3, 0.42), (0.36, 0.34)], z=z, n=12)  # stewpot behind it
    k.ring("rib", (0, -0.3, z), 0.49, 0.38, 0.09, 12)
    for s in (-1, 1):  # frying pans on hinges
        k.sweep("dark", [(s * 0.62, 0.15, z), (s * 0.72, 0.15, z)], 0.33, 10)
        k.sweep("tin", [(s * 0.7, 0.15, z), (s * 0.75, 0.15, z)], 0.25, 10)
        k.sweep("wood", [(s * 0.66, 0.45, z), (s * 0.66, 1.2, z)], 0.07, 6)
        k.sweep("rib", [(s * 0.4, 0.15, z), (s * 0.64, 0.15, z)], 0.08, 6)
    k.sweep("wood", [(0, 0.3, z), (0, 1.05, z)], 0.1, 6)
    k.sweep("red", [(0, 0.55, z - 0.02), (0.02, 0.75, z - 0.02)], 0.16, 7)
    k.box("red", (0, 0.65, z - 0.32), (0.3, 0.07, 0.5), 0.02, rot=(0.15, 0, 0))


@weapon("PointDefense_Uncommon", "Flare Dispenser", wood="9a5f34", roof="2f8f57", trim="f6e3b4", dark="43291a", face="fffaf0", bird="4fb8e8", beak="ffb02e", glow="ff7a4d", brass="e0a53a")
def cuckoo(k):
    shoe(k, "dark", y=0.2)
    k.hull("wood", [(s * x, y, z) for s in (-1, 1) for y in (-0.3, 0.7) for x, z in ((0.5, -1.02), (0.5, -0.5), (0.0, -0.16))])
    for s in (-1, 1):
        k.box("roof", (s * 0.33, 0.2, -0.3), (0.95, 1.3, 0.12), 0.04, rot=(0, s * 0.6, 0))
        for i in range(4):
            k.box("trim", (s * (0.12 + 0.17 * i), -0.42, -0.24 - 0.116 * i), (0.13, 0.09, 0.13), 0.03, rot=(0, 0.78, 0))
        k.sweep("brass", [(s * 0.24, 0.1, -1.0), (s * 0.24, 0.1, -1.18)], 0.025, 4)
        k.sweep("dark", [(s * 0.24, 0.1, -1.14), (s * 0.24, 0.1, -1.26), (s * 0.24, 0.1, -1.44)], [0.07, 0.12, 0.03], 6, up=(0, 1, 0))  # pine cones
        for i in range(3):  # flares along the sides
            y = -0.1 + 0.3 * i
            k.sweep("brass", [(s * 0.48, y, -0.76), (s * 0.7, y - 0.12, -0.8)], 0.11, 7)
            k.sweep("glow", [(s * 0.68, y - 0.11, -0.795), (s * 0.84, y - 0.2, -0.825)], [0.08, 0], 6)
    k.sweep("face", [(0, -0.28, -0.82), (0, -0.38, -0.82)], 0.24, 12)
    k.ring("trim", (0, -0.35, -0.82), 0.29, 0.21, 0.13, 12)
    k.sweep("dark", [(0, -0.4, -0.82), (0, -0.4, -0.66)], 0.025, 4)
    k.sweep("dark", [(0, -0.4, -0.82), (0.11, -0.4, -0.78)], 0.025, 4)
    k.box("dark", (0, -0.31, -0.46), (0.26, 0.06, 0.24), 0.02)
    k.sweep("brass", [(0.05 * cos(1.7 * i), -0.3 - 0.035 * i, -0.48 + 0.05 * sin(1.7 * i)) for i in range(18)], 0.022, 4)
    k.ball("bird", (0, -1.02, -0.46), (0.15, 0.19, 0.15), 1)
    k.sweep("beak", [(0, -1.17, -0.46), (0, -1.4, -0.48)], [0.07, 0], 4)
    for s in (-1, 1):
        k.ball("dark", (s * 0.1, -1.13, -0.4), 0.035, 1)
        feather(k, "bird", (s * 0.12, -1.0, -0.46), (s * 0.3, -0.78, -0.4), 0.08)


@weapon("PointDefense_Epic", "Aegis Turret", bronze="c98a3c", light="f0bd62", plume="8c3ff5", plume2="c79bff", dark="1c1630", glow="ff8bf0", steel="b6b0d0")
def spartan(k):
    shoe(k, "dark", y=0.2)
    z = -0.78
    k.sweep("bronze", [(0, 0.55, z), (0, 0.4, z), (0, 0.05, z), (0, -0.3, z), (0, -0.52, z)], [0.3, 0.5, 0.58, 0.52, 0.34], 10, sz=0.98)
    k.ball("dark", (0, -0.36, z - 0.06), (0.4, 0.26, 0.4), 2)
    for s in (-1, 1):  # cheek plates leave the T-shaped slit
        k.hull("bronze", [(s * x, y, z + h) for x, y, h in ((0.11, -0.72, -0.12), (0.5, -0.4, -0.1), (0.54, 0.1, -0.1), (0.09, -0.74, -0.5), (0.36, -0.45, -0.62), (0.44, 0.05, -0.52), (0.13, -0.6, -0.3), (0.5, -0.1, -0.3))])
        k.gem("glow", (s * 0.12, -0.62, z + 0.03), (s * 0.4, -0.5, z + 0.06), 0.075, 5, 0.5)
        k.sweep("light", [(s * 0.07, -0.72, z + 0.14), (s * 0.3, -0.63, z + 0.18), (s * 0.55, -0.3, z + 0.12)], [0.055, 0.06, 0.04], 5)
        k.sweep("steel", [(s * 0.72, 0.6, z), (s * 0.72, -0.85, z)], 0.085, 7)  # spear guns
        k.gem("glow", (s * 0.72, -0.8, z), (s * 0.72, -1.35, z), 0.12, 4, 0.3)
        k.box("dark", (s * 0.62, 0.1, z), (0.26, 0.34, 0.24), 0.05)
    k.hull("light", [(s * 0.05, y, z + h) for s in (-1, 1) for y, h in ((-0.62, 0.22), (-0.78, 0.05), (-0.8, -0.24), (-0.6, -0.1))])
    for i in range(9):  # crest running back and under
        a = pi * (0.62 - 0.115 * i)
        y, zz = 0.0 - 0.62 * cos(a), z + 0.5 * sin(a)
        if zz > -0.34:
            continue
        k.box("plume" if i % 2 else "plume2", (0, y + 0.12, zz), (0.16, 0.3, 0.2), 0.04, rot=(-a, 0, 0))
    for i in range(5):
        feather(k, "plume" if i % 2 else "plume2", (0, 0.45, z + 0.3 - 0.12 * i), (0.0, 1.35 - 0.08 * i, z + 0.42 - 0.26 * i), 0.18, (0, 0, 0.06), 0.8)


@weapon("PointDefense_Legendary", "Interceptor Grid", orange="ff8a1f", gold="ffc42e", dark="2b2f3a", grip="6b3a1e", glow="fff27a", white="fff7e6")
def rackets(k):
    shoe(k, "dark", y=0.35)
    rod(k, "dark", -0.4, 0.35, 0.14)
    k.box("dark", (0, 0.35, -0.6), (0.7, 0.5, 0.36), 0.1)
    for s, y, a in ((-1, -0.3, 0.32), (1, -0.42, -0.32), (0, -0.62, 0)):  # three rackets with strings of light
        c = V((s * 0.45, y, -0.84 if s else -0.9))
        ax = V((sin(a), -cos(a), 0))
        e = V((0, 0, 1)).cross(ax).normalized()
        R, H = 0.36, 0.5
        k.sweep("orange" if s else "gold", [c + e * (R * cos(tau * i / 14)) + V((0, 0, H * sin(tau * i / 14))) for i in range(14)], 0.06, 5, closed=True, up=ax)
        for t in (-0.6, -0.2, 0.2, 0.6):
            h = (1 - t * t) ** 0.5
            k.sweep("glow", [c + e * (R * t) + V((0, 0, -H * h)), c + e * (R * t) + V((0, 0, H * h))], 0.02, 4)
            k.sweep("glow", [c + e * (-R * h) + V((0, 0, H * t)), c + e * (R * h) + V((0, 0, H * t))], 0.02, 4)
        k.sweep("white", [c + V((0, 0.02, H * 0.9)), V((s * 0.2, 0.25, -0.58))], 0.07, 6)
        k.sweep("grip", [V((s * 0.18, 0.4, -0.6)), V((s * 0.5, 1.5, -0.62 - 0.16 * (s == 0)))], [0.1, 0.12], 6)
        k.ball("gold", (s * 0.51, 1.55, -0.62 - 0.16 * (s == 0)), 0.14, 1)
    k.ball("glow", (0, -0.7, -0.9), 0.12, 1)


@weapon("PointDefense_Mythic", "Plasma Screen", rib="3a1638", pink="ff2f74", rose="ff9ab8", glow="ff8fd6", gold="ffb347", dark="24101f")
def fan(k):
    shoe(k, "dark", y=0.1)
    hub = V((0, -0.05, -0.34))
    k.box("dark", (0, 0.1, -0.26), (0.36, 0.6, 0.3), 0.07)
    n = 9
    for j, (y, R, off) in enumerate(((-0.3, 1.02, 0), (0.25, 0.86, 9))):  # two folding fans, open downwards
        c = hub + V((0, y, 0))
        tip = lambda a, r: c + V((r * sin(a) * 0.86, 0, -r * cos(a)))
        A = [(-80 + 160 * i / n) * pi / 180 for i in range(n + 1)]
        for i in range(n):
            f = (-0.05, 0.05)
            a, b = A[i], A[i + 1]
            pl = ("pink", "rose") if j == 0 else ("gold", "pink")
            k.hull(pl[i % 2], [tip(w, r * R) + V((0, d + t, 0)) for w, d in ((a, f[0]), (b, f[1])) for r in (0.32, 0.93) for t in (-0.018, 0.018)])
        for i, a in enumerate(A):
            d = V((0, -0.05 if i % 2 == 0 else 0.05, 0))
            k.sweep("rib", [c, tip(a, R) + d], [0.05, 0.035], 4)
            k.gem("glow", tip(a, R * 0.93) + d, tip(a, R * 1.09) + d, 0.065, 4, 0.4)
    k.sweep("gold", [hub + V((0, -0.52, 0)), hub + V((0, 0.5, 0))], 0.14, 8)
    k.sweep("glow", [hub + V((0, -0.6, 0)), hub + V((0, -0.5, 0))], 0.08, 6)
    for s in (-1, 1):
        k.sweep("gold", [hub + V((s * 0.05, 0.45, 0)), (s * 0.16, 0.95, -0.55), (s * 0.12, 1.4, -0.72)], [0.05, 0.05, 0.03], 5)
        k.sweep("pink", [(s * 0.12, 1.36, -0.7), (s * 0.13, 1.8, -0.86)], [0.05, 0.12], 6)


@weapon("PointDefense_Exotic", "Jade Ward", shell="1b8f63", plate="3fd49a", rim="ffd36b", skin="9be07a", dark="0f3b2a", glow="caff6b", white="ffffff")
def turtle(k):
    shoe(k, "dark", y=0.15)
    c = V((0, 0.15, -0.62))
    k.sweep("rim", [c + V((0, 0, -0.02)), c + V((0, 0, -0.16))], [0.72, 0.7], 12, up=(0, 1, 0))
    k.sweep("shell", [c + V((0, 0, -0.12)), c + V((0, 0, -0.36)), c + V((0, 0, -0.58)), c + V((0, 0, -0.68))], [0.66, 0.6, 0.38, 0.16], 12, up=(0, 1, 0))  # it hangs shell down
    k.sweep("skin", [c + V((0, 0, 0.0)), c + V((0, 0, 0.3))], [0.6, 0.42], 10, up=(0, 1, 0))

    def scute(d, r):
        d = V(d).normalized()
        p = c + V((d.x * 0.62, d.y * 0.62, d.z * 0.7)) + V((0, 0, -0.02))
        k.sweep("plate", [p - d * 0.05, p + d * 0.07], [r, r * 0.72], 6)

    scute((0, 0, -1), 0.2)
    for i in range(6):
        w = tau * i / 6
        scute((cos(w), sin(w), -0.95), 0.19)
    for i in range(9):
        w = tau * i / 9 + 0.2
        k.box("glow" if i % 3 == 0 else "rim", c + V((0.71 * cos(w), 0.71 * sin(w), -0.09)), (0.12, 0.12, 0.14), 0.03, rot=(0, 0, w))
    k.sweep("skin", [(0, -0.45, -0.62), (0, -0.85, -0.66), (0, -1.1, -0.72)], [0.2, 0.19, 0.24], 8)
    k.ball("skin", (0, -1.18, -0.72), (0.25, 0.28, 0.22), 2)
    k.eyes("white", "dark", 0.17, -1.32, -0.63, 0.09, (0.5, -1, 0))
    k.sweep("glow", [(0, -1.38, -0.78), (0, -1.55, -0.79)], [0.09, 0.07], 7)
    for s in (-1, 1):
        feather(k, "skin", (s * 0.45, -0.35, -0.6), (s * 0.9, -0.85, -0.78), 0.2, (s * 0.06, 0, 0.02), 0.4)
        feather(k, "skin", (s * 0.4, 0.6, -0.6), (s * 0.72, 1.1, -0.72), 0.17, (0, 0, 0), 0.4)
    k.sweep("skin", [(0, 0.8, -0.62), (0, 1.25, -0.7)], [0.1, 0], 5)


@weapon("PointDefense_Chromatic", "Prism Ward", lead="2f2c47", stone="efeaf7", glowred="ff4d5e", gloworange="ff9f2e", glowyellow="ffe94a", glowgreen="4dff88", glowblue="4aa8ff", glowviolet="b45cff")
def window(k):
    shoe(k, "stone", y=0.1)
    cs = ("glowred", "gloworange", "glowyellow", "glowgreen", "glowblue", "glowviolet")
    z = -0.68
    k.box("stone", (0, 0.1, -0.24), (0.5, 0.7, 0.26), 0.06)
    for y, f in ((-0.4, 1.0), (0.55, 0.82)):  # a rose window in front, a smaller one behind
        c = V((0, y, z))
        k.ring("stone", c, 0.72 * f, 0.6 * f, 0.18, 12)
        for i in range(12):
            a, b = 30 * i + 2, 30 * i + 28
            k.hull(cs[i % 6], [polar(r * f, w, y + h, z) for r in (0.36, 0.61) for w in (a, b) for h in (-0.035, 0.035)])
        for i in range(6):
            a, b = 60 * i + 4, 60 * i + 56
            k.hull(cs[(i + 3) % 6], [polar(r * f, w, y + h, z) for r in (0.13, 0.32) for w in (a, b) for h in (-0.045, 0.045)])
        k.ring("lead", c, 0.37 * f, 0.31 * f, 0.13, 12)
        for i in range(12):
            k.sweep("lead", [polar(0.34 * f, 30 * i, y, z), polar(0.63 * f, 30 * i, y, z)], 0.025, 4)
        k.gem("glowyellow", c - V((0, 0.16, 0)), c + V((0, 0.16, 0)), 0.13, 6, 0.5)
        for i in range(8):
            if 1 <= i <= 3 and f == 1.0 and i == 2:
                continue
            p = polar(0.7 * f, 45 * i, y, z)
            d = polar(1, 45 * i)
            k.sweep("stone", [p, p + d * 0.16], [0.09, 0], 4)
    for i in range(4):
        k.sweep("stone", [polar(0.6, 90 * i + 45, -0.4, z), polar(0.5, 90 * i + 45, 0.55, z)], 0.055, 5)
    k.sweep("lead", [(0, -0.5, z), (0, -0.95, z - 0.02)], [0.1, 0.07], 6)
    k.gem("glowviolet", (0, -0.9, z), (0, -1.25, z), 0.12, 6, 0.3)


@weapon("PointDefense_DarkMatter", "Event Shield", void="0b0814", shard="8a7fd0", shard2="d9d0ff", edge="4b3590", glow="b77bff", glowhot="f3d5ff")
def mirror(k):
    shoe(k, "edge", y=0.1)
    c = V((0, -0.05, -0.76))
    rod(k, "edge", -0.45, 0.1, 0.1)
    k.ball("void", c, 0.26, 2)
    k.torus("glow", c, 0.36, 0.045, 16, 4, axis=(0.15, 1, 0.1))
    rng = np.random.default_rng(11)
    for i in range(11):  # a mirror broken outwards and frozen
        a = 360 * i / 11
        lo, hi = 0.42, 0.7 - 0.06 * (i % 3 == 0)
        y = c.y + float(rng.uniform(-0.12, 0.12))
        P = [polar(lo, a - 9, y, c.z), polar(lo + 0.03, a + 10, y, c.z), polar(hi, a + 15, y - 0.06, c.z), polar(hi + 0.09, a + 2, y - 0.08, c.z), polar(hi - 0.03, a - 13, y - 0.05, c.z)]
        k.hull("shard2" if i % 2 else "shard", [p + V((0, h, 0)) for p in P for h in (-0.03, 0.03)])
        k.sweep("glow", [P[0] + V((0, 0.02, 0)), P[4] + V((0, 0.02, 0))], 0.025, 4)
    for i in range(10):  # splinters pulled into the back
        a, y = 77 * i, 0.3 + 0.13 * i
        r = 0.5 - 0.04 * i
        p = polar(r, a, y, c.z)
        k.gem("shard" if i % 2 else "shard2", p, p + V((float(rng.uniform(-0.1, 0.1)), 0.32, float(rng.uniform(-0.1, 0.1)))), 0.1 - 0.005 * i, 3, 0.4)
    k.lathe("glow", [(0.2, 0.14), (1.65, 0)], z=c.z, n=5)
    k.lathe("glowhot", [(-0.3, 0.1), (-0.95, 0)], z=c.z, n=5)
    for s in (-1, 1):
        k.sweep("edge", [(s * 0.1, 0.1, -0.35), (s * 0.5, 0.25, -0.45), (s * 0.62, 0.12, -0.72)], [0.1, 0.09, 0.05], 5)


@weapon("PointDefense_Godly", "Divine Ward", gold="ffc42e", bronze="d18a1e", ivory="fffaf0", blue="3f8fe0", glow="fff3a0", glowhot="ffffff", shade="ddd3c0")
def winged_shield(k):
    shoe(k, "gold", y=0.25)
    z = -0.74
    rod(k, "gold", -0.5, 0.25, 0.13)
    k.lathe("bronze", [(0.0, 0.5), (-0.3, 0.66), (-0.42, 0.66)], z=z, n=14)
    k.ring("gold", (0, -0.42, z), 0.7, 0.56, 0.16, 14)
    k.lathe("blue", [(-0.4, 0.57), (-0.52, 0.5)], z=z, n=14)
    for i in range(12):  # sunburst boss
        k.sweep("gold" if i % 2 else "glow", [polar(0.14, 30 * i, -0.55, z), polar(0.5 if i % 2 else 0.4, 30 * i, -0.53, z)], [0.09, 0], 4, sz=0.6, up=(0, 1, 0))
    k.lathe("gold", [(-0.5, 0.22), (-0.64, 0.18)], z=z, n=10)
    k.ball("glowhot", (0, -0.66, z), 0.13, 1)
    for s in (-1, 1):
        for i in range(5):
            feather(k, ("ivory", "gold", "ivory", "shade", "ivory")[i], (s * 0.42, -0.05, z + 0.3 - 0.13 * i), (s * (0.88 - 0.05 * i), 1.5 - 0.2 * i, z + 0.52 - 0.28 * i), 0.2, (s * 0.12, 0, 0), 0.35)
        k.ball("gold", (s * 0.46, -0.08, z + 0.08), 0.15, 1)
    k.sweep("gold", [(0, 0.0, z), (0, 0.9, z)], [0.16, 0.08], 7)
    k.gem("glow", (0, 0.8, z), (0, 1.25, z), 0.13, 5, 0.35)


@weapon("PointDefense_Astral", "Celestial Screen", brass="e8b04a", navy="26356f", ivory="eef1ff", glow="8fd9ff", star="ffe27a", glowhot="ffffff")
def astrolabe(k):
    shoe(k, "navy", y=0.1)
    z = -0.74
    c = V((0, -0.1, z))
    rod(k, "brass", -0.2, 0.0, 0.1)
    k.ring("brass", c, 0.7, 0.58, 0.16, 18)
    for i in range(18):
        k.sweep("navy", [polar(0.61, 20 * i, -0.2, z), polar(0.67 if i % 3 else 0.69, 20 * i, -0.2, z)], 0.025, 4)
    k.lathe("navy", [(-0.02, 0.57), (0.06, 0.57)], z=z, n=18)
    k.torus("ivory", c + V((0.1, -0.08, 0.06)), 0.4, 0.04, 16, 4)
    k.torus("brass", c + V((-0.12, -0.12, -0.12)), 0.27, 0.035, 14, 4)
    k.torus("glow", c, 0.52, 0.03, 18, 4, axis=(0.85, 0.4, 0.3))
    k.torus("brass", c, 0.56, 0.035, 18, 4, axis=(-0.5, 0.35, 0.85))
    for a, l in ((35, 0.56), (215, 0.4)):  # the pointer
        k.sweep("star", [c - V((0, 0.2, 0)), polar(l, a, -0.3, z)], [0.07, 0], 4)
    k.gem("glowhot", c - V((0, 0.5, 0)), c, 0.13, 6, 0.5)
    for i, (r, a) in enumerate(((0.45, 80), (0.36, 150), (0.48, 200), (0.3, 300), (0.46, 335))):
        p = polar(r, a, -0.22, z)
        k.plate("star", [(0.1 * q * cos(tau * j / 8), 0.1 * q * sin(tau * j / 8)) for j in range(8) for q in ((1, 0.4)[j % 2],)], 0.07, p, x=(1, 0, 0), y=(0, 0, 1), edge=0.6)
    k.lathe("brass", [(0.05, 0.3), (0.5, 0.2), (0.6, 0.26), (0.7, 0.12)], z=z, n=9)
    k.gem("glow", (0, 0.65, z), (0, 1.15, z), 0.14, 6, 0.3)
    for s in (-1, 1):
        k.sweep("brass", [(s * 0.2, 0.35, z), (s * 0.5, 0.65, z - 0.04), (s * 0.44, 1.05, z)], [0.05, 0.05, 0.03], 5)
        k.ball("ivory" if s > 0 else "star", (s * 0.43, 1.08, z), 0.14, 1)


@weapon("PointDefense_Ethereal", "Phantom Ward", mask="e2fbf3", dark="12282d", glow="6dffd8", ribbon="3f8f8a", ribbon2="7fdcd0", gold="c9b26a", iron="2c4a52")
def mask(k):
    shoe(k, "iron", y=0.15)
    z = -0.76
    rod(k, "iron", -0.5, 0.15, 0.12)
    k.lathe("iron", [(0.35, 0.28), (0.0, 0.42), (-0.25, 0.42)], z=z, n=9)
    # a face in two halves, light leaking from the break
    for s in (-1, 1):
        k.hull("mask", [(s * x + 0.02 * s, y, z + h) for x, y, h in ((0.03, -0.3, 0.5), (0.4, -0.2, 0.46), (0.58, -0.12, 0.12), (0.48, -0.14, -0.3), (0.2, -0.24, -0.6), (0.02, -0.34, -0.62), (0.02, -0.56, 0.22), (0.3, -0.48, 0.2), (0.03, -0.6, -0.2), (0.28, -0.44, -0.26))])
        k.hull("dark", [(s * x, y, z + h) for x, y, h in ((0.1, -0.6, 0.06), (0.36, -0.5, 0.17), (0.4, -0.42, 0.04), (0.2, -0.55, -0.05), (0.2, -0.4, 0.08))])
        k.gem("glow", (s * 0.16, -0.6, z + 0.05), (s * 0.34, -0.52, z + 0.08), 0.06, 4, 0.5)
        k.sweep("gold", [(s * 0.08, -0.58, z + 0.24), (s * 0.3, -0.52, z + 0.32), (s * 0.5, -0.28, z + 0.26)], [0.04, 0.045, 0.02], 5)
        k.sweep("dark", [(0, -0.6, z - 0.33), (s * 0.14, -0.55, z - 0.3), (s * 0.27, -0.45, z - 0.2)], [0.045, 0.05, 0.02], 5)
        k.sweep("ribbon", [(s * 0.5, -0.05, z + 0.12), (s * 0.7, 0.4, z + 0.02), (s * 0.6, 0.85, z + 0.2), (s * 0.78, 1.35, z + 0.04), (s * 0.66, 1.75, z + 0.18)], [0.12, 0.13, 0.11, 0.1, 0], 5, sx=0.35)
        k.sweep("ribbon2", [(s * 0.46, 0.0, z - 0.12), (s * 0.56, 0.4, z - 0.32), (s * 0.44, 0.8, z - 0.18), (s * 0.54, 1.3, z - 0.42)], [0.11, 0.11, 0.1, 0], 5, sx=0.35)
    P = [(0.0, -0.44, 0.5), (0.07, -0.55, 0.3), (-0.03, -0.62, 0.08), (0.06, -0.62, -0.18), (-0.02, -0.56, -0.42), (0.02, -0.42, -0.6)]
    k.sweep("glow", [(x, y, z + h) for x, y, h in P], 0.045, 4)
    k.gem("glow", (0.02, -0.5, z + 0.36), (0.02, -0.68, z + 0.36), 0.1, 4, 0.4)
    k.lathe("glow", [(0.3, 0.2), (0.95, 0)], z=z, n=6)


@weapon("PointDefense_Infinite", "Infinity Bulwark", white="fffdf5", gold="ffcf4a", dark="1c1f33", glow="59f3ff", glowhot="e8ffff", lilac="b9b4ff")
def tesseract(k):
    shoe(k, "dark", y=0.0)
    c = V((0, 0.0, -0.8))
    k.box("dark", (0, 0, -0.2), (0.36, 0.36, 0.2), 0.05)
    k.frame("white", c, 1.0, 0.07)
    rot = (0.6, 0.62, 0.3)
    k.frame("gold", c, 0.62, 0.05, rot)
    k.frame("glow", c, 0.36, 0.035, (0.2, 0.3, 0.9))
    k.gem("glowhot", c - V((0, 0, 0.17)), c + V((0, 0, 0.17)), 0.13, 4, 0.5)
    M = Euler(rot).to_matrix()
    for a in (-1, 1):
        for b in (-1, 1):
            for d in (-1, 1):
                o = V((a, b, d)) * 0.5
                k.box("dark", c + o, (0.2, 0.2, 0.2), 0.05)
                k.ball("gold", c + M @ (o * 0.62), 0.085, 1)
    for s in (-1, 1):  # panes sliding off its faces
        k.box("lilac", (s * 0.68, 0.1, -0.8), (0.07, 0.62, 0.62), 0.03, rot=(0.78, 0, 0))
        k.box("glow", (s * 0.72, 0.1, -0.8), (0.05, 0.36, 0.36), 0.02, rot=(0.78, 0, 0))
    k.box("lilac", (0, -0.78, -0.8), (0.5, 0.07, 0.5), 0.03, rot=(0, 0.78, 0))
    k.gem("glowhot", (0, -0.78, -0.8), (0, -1.3, -0.8), 0.14, 4, 0.3)
    k.box("lilac", (0, 0.78, -0.8), (0.5, 0.07, 0.5), 0.03, rot=(0, 0.78, 0))
    k.box("glow", (0, 1.0, -0.8), (0.34, 0.06, 0.34), 0.02, rot=(0, 0.78, 0))
    k.box("gold", (0, 1.2, -0.8), (0.2, 0.05, 0.2), 0.02, rot=(0, 0.78, 0))
