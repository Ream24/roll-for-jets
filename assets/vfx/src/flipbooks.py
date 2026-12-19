"""Parametric flight art. Sprite coordinates run from -120 to 120 about the nozzle/plane."""

from math import cos, pi, sin, tau

from PIL import Image, ImageDraw, ImageFilter

TIERS = [
    "Common",
    "Uncommon",
    "Rare",
    "Epic",
    "Legendary",
    "Mythic",
    "Exotic",
    "Chromatic",
    "DarkMatter",
    "Godly",
    "Astral",
    "Ethereal",
    "Infinite",
]
RAIN = ["ff123f", "ff7410", "ffe417", "15ff78", "05dfff", "6044ff", "ff21d3"]
# Contour, saturated body and hot filament, in sRGB.
PAL = [
    ("434b50", "aeaeae", "ffffff"),
    ("035037", "14ce58", "ccff92"),
    ("091a72", "1464ff", "70faff"),
    ("30005b", "871aff", "f3baff"),
    ("840e00", "ff7004", "fff071"),
    ("720040", "ff0868", "fff0fe"),
    ("004841", "00de92", "9fffda"),
    ("180863", "00baff", "ffffff"),
    ("0a001a", "6302c5", "ff50fb"),
    ("7a2c01", "ffac00", "ffffd9"),
    ("12004b", "323eff", "ff7bee"),
    ("004374", "09dfef", "edffff"),
    ("010212", "14172e", "ffffff"),
]


def xy(r, a):
    return r * cos(a), r * sin(a)


def add(p, q):
    return p[0] + q[0], p[1] + q[1]


def arc(r, a, length, n=32):
    return [xy(r, a + length * i / n) for i in range(n + 1)]


class Ink:
    def __init__(self):
        self.raw = Image.new("RGBA", (512, 512))
        self.pen = ImageDraw.Draw(self.raw)

    def pt(self, p):
        return (round(256 + 2 * p[0]), round(256 + 2 * p[1]))

    def path(self, pts, col, w=1):
        self.pen.line([self.pt(p) for p in pts], "#" + col, width=max(1, round(w * 2)), joint="curve")

    def poly(self, pts, col):
        self.pen.polygon([self.pt(p) for p in pts], "#" + col)

    def dot(self, p, r, c, aspect=1):
        x, y = self.pt(p)
        self.pen.ellipse((x - 2 * r, y - 2 * r * aspect, x + 2 * r, y + 2 * r * aspect), "#" + c)

    def star(self, p, r, c, angle=0, n=4):
        self.poly([add(p, xy(r * (0.18 if i % 2 else 1), angle + i * pi / n)) for i in range(2 * n)], c)

    def bolt(self, pts, pal, w=3):
        for c, d in zip(pal, [w + 2, w, 1.18], strict=True):
            self.path(pts, c, d)

    def lance(self, p, a, length, w, pal):
        for i, c in enumerate(pal):
            d = (1, 0.76, 0.32)[i]
            self.poly(
                [
                    add(p, xy(length * d, a)),
                    add(p, xy(w * d, a + pi / 2)),
                    add(p, xy(-length * 0.27 * d, a)),
                    add(p, xy(w * d, a - pi / 2)),
                ],
                c,
            )

    def sweep(self, pts, w, pal):
        for j, c in enumerate(pal):
            width = w * [1, 0.72, 0.26][j]
            l, r = [], []
            for i, (x, y) in enumerate(pts):
                d = (
                    pts[min(len(pts) - 1, i + 1)][0] - pts[max(0, i - 1)][0],
                    pts[min(len(pts) - 1, i + 1)][1] - pts[max(0, i - 1)][1],
                )
                h = (
                    width
                    * max(0, sin(i * pi / (len(pts) - 1))) ** 0.81
                    / max(0.01, (d[0] ** 2 + d[1] ** 2) ** 0.5)
                )
                l.append((x + d[1] * h, y - d[0] * h))
                r.append((x - d[1] * h, y + d[0] * h))
            self.poly(l + r[::-1], c)

    def finish(self, opacity=1, glow=1, soft=0):
        art = self.raw
        if soft:
            art = art.convert("RGBa").filter(ImageFilter.GaussianBlur(soft)).convert("RGBA")
        haze = art.convert("RGBa").filter(ImageFilter.GaussianBlur(10)).convert("RGBA")
        haze.putalpha(haze.getchannel("A").point(lambda x: min(255, x * glow)))
        art = Image.alpha_composite(haze, art).resize((256, 256), Image.Resampling.LANCZOS)
        art.putalpha(art.getchannel("A").point(lambda x: x * opacity))
        for box in [(0, 0, 256, 5), (0, 251, 256, 256), (0, 0, 5, 256), (251, 0, 256, 256)]:
            art.paste((0, 0, 0, 0), box)
        return art


def boltpath(a, t, z):
    return [xy(85 + 9 * sin(97 * i + z + t * 3) + 5 * cos(31 * i + t * 7), a + i * 0.069) for i in range(14)]


def aura(k, u):
    p = Ink()
    t = tau * u
    rim, _, hot = pal = PAL[k]
    if k == 0:
        for i in range(3):
            for s in (-1, 1):
                p.sweep(
                    [(s * (71 + i * 9 + 3 * sin(j * 0.39 + t + i)), j * 5 - 53) for j in range(22)], 2.3, pal
                )
        return p.finish(0.36, 0.6, 3)
    if k == 1:
        for s in (-1, 1):
            p.sweep(
                [(s * (55 + 24 * sin(pi * j / 27) + 4 * sin(t + j * 0.18)), j * 6 - 84) for j in range(28)],
                4,
                pal,
            )
            for i in range(4):
                v = (u + i / 4) % 1
                p.lance((s * (84 + 10 * sin(t + i * 4)), 68 - 135 * v), -1.2 * s, 11 * sin(v * pi), 3, pal)
        return p.finish(0.84, 1.2, 1.6)
    if k == 2:
        for s in (-1, 1):
            for i in range(3):
                pts = [
                    (s * (45 + i * 11 + 23 * sin(j * 0.111 + 0.6) + 4 * cos(t + j * 0.29)), j * 6 - 79)
                    for j in range(27)
                ]
                p.sweep(pts, 4 - i * 0.64, pal)
            for j in range(3):
                y = 74 - 148 * ((j / 3 + u) % 1)
                p.bolt([(s * 64, y + 8), (s * 77, y - 5), (s * 92, y + 4)], pal, 4)
    elif k == 3:
        for j in range(5):
            a = t + j * tau / 5
            pts = boltpath(a, t, j)
            p.bolt(pts, pal, 4)
            for i in (3, 8):
                p.bolt(
                    [
                        pts[i],
                        xy(103, a + i * 0.07 + 0.12),
                        xy(99, a + i * 0.07 + 0.16),
                        xy(116, a + i * 0.07 + 0.2),
                    ],
                    pal,
                    2,
                )
            p.star(pts[5], 9 + 6 * cos(t * 4 + j), hot, a)
    elif k == 4:
        for j in range(23):
            a = j * tau / 23
            h = 20 + 13 * sin(3 * t + j * 35)
            p.sweep(
                [
                    xy(
                        66 + q * h / 18 + 4 * sin(q * 0.4 + t * 2 + j),
                        a + 0.021 * q + 0.06 * sin(q * 0.28 + t + j),
                    )
                    for q in range(19)
                ],
                9,
                pal,
            )
            p.lance(
                xy(98 + 9 * cos(j + t * 2), a + 0.26),
                a + 1,
                4 + 4 * sin(j + 3 * t),
                2,
                ("9b1300", "ff4400", "ffd535"),
            )
        p.bolt(arc(67, t, tau, 86), pal, 4)
    elif k == 5:
        for j in range(7):
            a = t * (1 if j < 4 else -1) + j * tau / (4 if j < 4 else 3)
            r = 90 if j < 4 else 71
            p.sweep([xy(r + 18 * sin(q * 0.11), a + q * 0.067) for q in range(26)], 7, pal)
            p.star(xy(r, a), 11, hot, a + 0.44)
            p.lance(xy(r - 4, a + 0.26), a + 1.23, 31, 3, pal)
        for s in (-1, 1):
            p.sweep(
                [(s * (-87 + i * 4.3), -86 + 58 * i / 40 + 9 * sin(t + i * 0.09)) for i in range(41)],
                4,
                ("840028", "fc1264", "ffffff"),
            )
            p.lance((s * 65, 74), s * 0.39 - 1.6, 36, 6, pal)
    elif k == 6:
        for j in range(12):
            a = j * tau / 12 + 0.15 * sin(t + j * 2)
            pts = [
                xy(67 + q * 1.35 + 7 * sin(t * 2 + q * 0.17 + j), a - 0.38 * sin(q * 0.161))
                for q in range(26)
            ]
            p.sweep(pts, 7, pal)
            p.lance(pts[-1], a + 0.66, 13, 4, ("5d0754", "ff0289", "ffc2fd"))
            for i in range(3):
                p.dot(xy(68 + 36 * ((u + i / 3) % 1), a + 0.12 * sin(t + j)), 1.9 + 0.9 * cos(t + j + i), hot)
            p.star(pts[9], 7 + 3 * sin(j + 3 * t), "ff41aa")
        for s in (-1, 1):
            for j in range(3):
                x = 50 + j * 21
                p.sweep(
                    [(s * (x + 15 * cos(t + i * 0.16 + j)), -87 + i * 4 + 8 * j) for i in range(27)],
                    3.7,
                    ("004446", "00bda2", "51ffbc"),
                )
                p.star((s * x, -87 + 8 * j), 9, "ff30a3")
    elif k == 7:
        for i, col in enumerate(RAIN):
            a = i * tau / 7 + t
            p.sweep(arc(69 + i * 3, a, 1.97), 3, (rim, col, hot))
            for j in range(3):
                b = a + j * 0.27
                p.lance(
                    xy(88 + 11 * cos(j + 3 * t + i), b), b + 1.03, 20 + 6 * sin(3 * t + i), 6, (rim, col, hot)
                )
            p.star(xy(81, a), 10, hot, a)
        for s in (-1, 1):
            for j, col in enumerate(RAIN):
                a = t + j * tau / 7
                p.lance(
                    (s * (71 + 24 * cos(a)), 44 * sin(a)),
                    s * (0.55 + j * 0.12),
                    31 + 6 * cos(t + j),
                    6,
                    (rim, col, "ffffff"),
                )
    elif k == 8:
        for i in range(5):
            a = i * tau / 5 - t
            p.sweep(
                [xy(104 - q * 1.31, a + q * 0.096) for q in range(34)], 11, ("080111", "28036d", "922ffe")
            )
            p.bolt(boltpath(a, t, i), pal, 2.4)
        p.bolt(arc(58, 0, tau, 80), ("03020a", "090317", "ac12ff"), 12)
        p.sweep(
            [(108 * cos(q * 0.092), 26 * sin(q * 0.092) + 28 * cos(q * 0.092)) for q in range(69)], 5, pal
        )
        for i in range(31):
            v = (u + i * 0.32) % 1
            p.lance(xy(113 - 55 * v, i * 4.2 + v), i * 4.2 + v + 2.2, 10 * sin(v * pi), 2.6, pal)
    elif k == 9:
        p.dot((0, 0), 63, "fe9f002d")
        for j in range(32):
            a = j * tau / 32
            length = 19 + 12 * cos(3 * t + 7 * j) + 11 * (j % 2)
            p.lance(xy(73, a), a, length, 4, pal)
        for r in (58, 66, 92):
            p.bolt(arc(r, 0, tau, 96), pal, 2.3)
        for j in range(9):
            a = t + j * tau / 9
            pts = [xy(92 + 9 * sin(i * 0.16), a + 0.022 * i) for i in range(19)]
            p.sweep(pts, 6, ("934200", "ffdc79", "ffffed"))
            for i in range(3, 14, 3):
                p.path([pts[i], xy(94, a + 0.022 * i + 0.094)], rim, 1)
            p.star(pts[0], 10 + 5 * sin(j + t * 3), hot, a)
        for s in (-1, 1):
            for i in range(6):
                a = (i * 0.163 + 0.37) * s - pi / 2
                p.lance(xy(75, a), a, 40 + 6 * cos(i + t), 6, ("903500", "ff9e00", "ffffb3"))
    elif k == 10:
        for j in range(130):
            a = j * 7 + t
            rad = 75 + 18 * cos(j * 61 + t) + 8 * sin(3 * a)
            p.dot(xy(rad, a), 9 + 7 * sin(j + t * 3), ["16195acc", "7908e6ab", "094cffb0", "f0109e8a"][j % 4])
        p.raw = p.raw.convert("RGBa").filter(ImageFilter.GaussianBlur(9)).convert("RGBA")
        p.pen = ImageDraw.Draw(p.raw)
        for i in range(63):
            a = i * 18.31 + t
            p.star(
                xy(83 + 24 * sin(88 * i + t), a),
                2 + 7 * max(0, sin(3 * t + i)) ** 5,
                ["ffc3fc", "5ae6ff", "ffffff"][i % 3],
                0.48,
            )
        for j in range(5):
            a = -t + j * tau / 5
            pts = [xy(56 + i * 1.32, a + 0.021 * i) for i in range(41)]
            p.sweep(pts, 3, ("3127af", "6ee9ff", "ffffff"))
            p.star(pts[-1], 12, hot, a)
        for j in range(3):
            p.sweep(
                [xy(65 + 24 * sin(0.38 * q + t + j), 0.067 * q + j * tau / 3) for q in range(38)],
                2.3,
                ("281e8d", "ab20ff", "ff9cfc"),
            )
    elif k == 11:
        for j in range(19):
            a = j * tau / 19
            pts = [
                xy(63 + i * 1.7 + 6 * sin(3 * t + j + i * 0.19), a + 0.22 * sin(t + j + i * 0.17))
                for i in range(27)
            ]
            p.sweep(pts, 7, ("0036ac", "00eac5", "cafffe"))
            p.lance(xy(85 + 10 * cos(t * 2 + j), a + 0.21), a - 0.43, 23, 5, pal)
        for j in range(3):
            p.sweep(
                [xy(72 + 12 * cos(5 * i / 10 + t), i * 0.1 + j * tau / 3 + t) for i in range(28)],
                4,
                ("2740ab", "00edff", "ffffff"),
            )
    else:
        for j in range(9):
            a = t + j * tau / 9
            pts = boltpath(a, t, j)
            p.bolt(pts, pal, 7)
            p.lance(pts[5], a + 1.22, 29, 6, (rim, "2c528f", hot))
            p.star(pts[0], 11, hot, t)
        for j in range(2):

            def loop(q, j=j):
                return 108 * sin(q), (49 + 8 * j) * sin(2 * q) + 10 * cos(q + t)

            pts = [loop(t + i * tau / 100) for i in range(101)]
            p.bolt(pts, pal, 7 - j * 3)
            for i in range(12):
                a = t + j * pi - 0.079 * i
                intensity = max(0, sin(t)) ** 0.61
                flash = "".join(
                    f"{round(255 * (1 - intensity) + value * intensity):02x}"
                    for value in bytes.fromhex(PAL[11 - i][1])
                )
                p.dot(loop(a), 7 - i * 0.43, flash)
            p.star(loop(t + j * pi), 15, "ffffff", t)
    return p.finish(glow=1.44)
