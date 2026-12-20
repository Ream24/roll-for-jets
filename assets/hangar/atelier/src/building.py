"""An arched service hall, viewed along Blender +Y from the threshold."""

from math import cos, pi, sin, sqrt

from dressing import (
    beacon,
    can,
    case,
    office,
    pendant,
    pennant,
    reel,
    sock,
    toolbox,
    wall,
)
from geometry import FRONT, SIDES
from parts import badge, fan, lens, line, plate, slab


def deck(m):
    m.prefix = "Floor"
    m.box("Concrete", (0, 0, 0.175), (92, 116, 0.35))
    m.box("Black", (0, 0, 0.376), (91.8, 115.9, 0.05))
    for j in range(10):
        y = (j - 4.5) * 11.58
        for k in range(-4, 5):
            slab(
                m,
                "Slate" if abs(k) < 2 else "SteelDark",
                k * 10.15,
                y,
                0.419,
                10.09,
                11.53,
                0.062,
                0.27,
            )
        for t in SIDES:
            x = t * 14.64
            m.box("Black", (x, y, 0.459), (1.24, 11.58, 0.017))
            m.box("Trim", (x - 0.82 * t, y, 0.472), (0.22, 11.58, 0.023))
            for u in [-3.88, 0, 3.88]:
                m.box(
                    "Glow" if j % 2 == 0 else "Light",
                    (x, y + u, 0.478),
                    (0.36, 2.38, 0.023),
                )
            m.box("Steel", (t * 38.65, y, 0.462), (0.21, 11.58, 0.021))
    for s in SIDES:
        for j in range(5):
            y = -52 + j * 10
            line(m, "Edge", (0, y, 0.477), (s * 2.08, y + 1.63, 0.477), 0.32, 0.031)
        for x, y, w, d in [
            (-29, -26, 24, 24),
            (31, -32, 15, 16),
            (33, -10, 14, 14),
            (34, 32, 14, 25),
            (-32, 31, 16, 27),
        ]:
            m.box("Trim", (x + s * w / 2, y, 0.475), (0.21, d, 0.034))
            m.box("Trim", (x, y + s * d / 2, 0.475), (w, 0.21, 0.034))
            for j in range(6):
                m.box(
                    "Edge",
                    (x + s * (w / 2 - 0.61), y - 2.1 + 0.85 * j, 0.475),
                    (0.74, 0.28, 0.036),
                    rot=(0, 0, s * 0.49),
                )
    for y in [-5.2, 33.2]:
        for x in range(-11, 12, 2):
            m.box("Black", (x, y, 0.47), (1.47, 0.31, 0.033))


def back(m):
    # Upper dispatch gallery, catwalk, louvres and extraction fans.
    m.prefix = "Gallery"
    plate(m, "PaintDark", 0, 56.82, 19.71, 65, 0.56, 19.34, 2)
    plate(m, "SteelDark", 0, 56.41, 19.18, 38, 0.68, 13.33, 1.4)
    for k in range(-3, 4):
        plate(m, "Black", k * 5.13, 55.94, 19.68, 5.08, 0.41, 9.87, 0.36)
        plate(m, "Window", k * 5.13, 55.62, 19.68, 4.71, 0.26, 9.16, 0.41)
        m.box("PaintDark", (k * 5.13, 55.42, 22.17), (4.91, 0.37, 0.31))
        m.box("Glow", (k * 5.13, 55.41, 15.46), (3.58, 0.14, 0.12))
    slab(m, "SteelDark", 0, 53.79, 13.04, 62, 7.17, 1.1, 1.21)
    slab(m, "Trim", 0, 53.79, 13.66, 61.93, 7.18, 0.19, 1.29)
    for x in range(-28, 29, 4):
        m.box("Steel", (x, 50.67, 15.21), (0.23, 0.24, 3.17))
        m.box("Light", (x, 53.42, 12.41), (3, 0.54, 0.22))
    for z in [15.01, 16.79]:
        m.box("Trim", (0, 50.65, z), (56.24, 0.21, 0.22))
    for s in SIDES:
        fan(m, 25.39 * s, 56.24, 21.21, 5.43, 12)
        m.vents(34 * s, 56.83, 6.11, 4, 8, 11)
        for j in range(3):
            m.box("Glow", (s * (21.32 + 4.05 * j), 56.39, 28.22), (3.46, 0.21, 0.41))
    plate(m, "Black", 0, 57.23, 33, 45, 0.28, 7.69, 1.27)
    for z in [29.3, 36.7]:
        m.box("Trim", (0, 56.95, z), (41, 0.41, 0.27))
    badge(m, 0, 56.69, 41.28, 7.33, "Edge", "Glow")
    for x in [-12, 0]:
        plate(m, "Paint", x, 56.81, 6.35, 10.32, 0.46, 11.83, 0.91)
        plate(m, "SteelDark", x, 56.51, 5.84, 8.85, 0.29, 10.61, 0.71)
        for s in SIDES:
            plate(m, "Window", x + s * 2.17, 56.33, 7.61, 3.34, 0.14, 3.68, 0.37)
            m.box("Steel", (x + s * 0.74, 56.12, 4), (0.2, 0.41, 1.71))
        m.box("Black", (x, 56.28, 5.8), (0.11, 0.24, 10.3))
        m.stripes(x, 56.19, 1.2, 8.08, 0.58, 12, "Trim")
        m.box("Light", (x, 56.41, 11.72), (6.33, 0.16, 0.28))


def shell(m):
    deck(m)
    back(m)
    m.prefix = "Vault"

    def arc(c, r, w, y, d, l=0, h=36):
        m.ring(c, (0, y, 4), r, w, d, h - l, FRONT, l * pi / 36, (h - l) * pi / 36)

    for low, high, c in [
        (0, 4, "PaintDark"),
        (4, 6, "Window"),
        (6, 14, "Steel"),
        (14, 16, "Paint"),
        (16, 20, "Glass"),
        (20, 22, "Paint"),
        (22, 30, "Steel"),
        (30, 32, "Window"),
        (32, 36, "PaintDark"),
    ]:
        arc(c, 46, 0.55, 0, 116, low, high)
    for j in range(1, 36):
        a = j * pi / 36
        m.box(
            "SteelDark",
            (45.71 * cos(a), 0, 4 + 45.71 * sin(a)),
            (0.96, 116, 0.23),
            rot=(0, -a, 0),
        )
    for s in SIDES:
        x = 44.6 * s
        m.box("Paint", (x, 0, 2.29), (2.8, 116, 4.58))
        for z in [1.01, 4.42, 11.11]:
            m.box(
                "Trim" if z != 1.01 else "Steel",
                (s * (43.14 if z < 5 else 44.56), 0, z),
                (0.39, 116, 0.42),
            )
        for y in [-47, -27, -7, 13, 33, 51]:
            m.box("Paint", (43.6 * s, y, 8.11), (1.25, 15.51, 6.38))
            m.box("Black", (42.91 * s, y, 8.44), (0.22, 13.7, 4.41))
            for j in range(5):
                m.box("Slate", (42.76 * s, y, 6.95 + j * 0.69), (0.2, 12.19, 0.25))
            m.box("Glow", (42.74 * s, y, 10.92), (0.21, 13.64, 0.18))
            m.box("Light", (s * 39.81, y, 24.51), (0.65, 13.63, 0.52))
    for y in [-56, -37, -17, 3, 23, 43, 56]:
        arc("PaintDark", 46.91, 2.96, y, 1.82)
        arc("SteelDark", 44.17, 0.82, y, 2.33)
        arc("Slate", 47.16, 0.37, y, 0.84)
        for a, b in [(4, 9), (10, 15), (16, 20), (21, 26), (27, 32)]:
            arc("Light" if a in (4, 27) else "Glow", 43.47, 0.34, y, 0.5, a, b)
        for s in SIDES:
            m.box("PaintDark", (43.32 * s, y, 5.36), (2.94, 2.43, 10.72))
            m.box("Trim", (43.31 * s, y, 5.18), (3.11, 2.51, 0.64))
            line(m, "SteelDark", (43 * s, y, 7.25), (34 * s, y, 31), 1.52, 1.92)
            line(m, "Glow", (42.19 * s, y, 7.38), (36.94 * s, y, 21.29), 0.39, 0.51)
    m.prefix = "Facade"

    def top(x):
        return 4 + sqrt(max(0, 46**2 - x * x))

    for y in [-57.55, 57.55]:
        for s in SIDES:
            m.plate(
                "Paint",
                [(s * 32, 0), (s * 46, 0)]
                + [(s * x, top(x)) for x in range(46, 31, -1)],
                y,
                0.9,
            )
        low = 31 if y < 0 else 0
        m.plate(
            "Paint" if y < 0 else "Steel",
            [(-32, low), (32, low)] + [(x, top(x)) for x in range(32, -33, -2)],
            y,
            0.9,
        )
    for s in SIDES:
        for j in range(5):
            x = s * (35.5 + j * 1.82)
            h = top(x) - 2.69
            m.box("PaintDark", (x, -58.1, h * 0.5), (1.61, 0.22, h))
        m.vents(s * 39.64, -58.39, 8.77, 6.71, 8.27, 8)
        m.vents(s * 38.43, -58.39, 18.89, 5, 6.41, 6)
    for a, b in [(0, 10), (11, 25), (26, 36)]:
        arc("Steel", 46.74, 1.74, -58.41, 1.56, a, b)
        arc("Glow", 46.36, 0.44, -59.22, 0.19, a, b)


def frame(m):
    for s in SIDES:
        x = s * 33.8
        plate(m, "Black", x, -0.4, 15.58, 3.6, 3.27, 31.16, 0.61)
        plate(m, "Steel", x, -2.14, 15.58, 3.29, 0.34, 31.16, 0.51)
        plate(m, "PaintDark", x, -2.34, 15.56, 2.73, 0.19, 30.73, 0.36)
        for j in range(6):
            plate(m, "Trim", x, -2.56, 2.8 + j * 5.05, 2.38, 0.31, 4.65, 0.21)
            m.box("Light", (x - 0.73 * s, -2.75, 2.8 + j * 5.05), (0.26, 0.17, 3.33))
            for h in [1, 4.53]:
                m.bolt(x + 0.58 * s, -2.79, h + j * 5.05, 0.26, "SteelDark")
        m.stripes(x, -2.86, 3.81, 2.88, 1.71, 4)
        for j in range(3):
            m.plate(
                "Edge",
                [
                    (s * (21.76 + u), 39.48 + v - j * 1.61)
                    for u, v in [
                        (0, 1.4),
                        (5.67 - j * 0.8, 1.4),
                        (4.69 - j * 0.8, 0.18),
                        (0, 0.18),
                    ]
                ],
                -1.11,
                0.63,
            )
        plate(m, "Trim", s * 24, -1.62, 33.95, 14.61, 1.13, 0.91)
    plate(m, "SteelDark", 0, -0.55, 32.36, 69, 2.9, 2.72, 0.42)
    plate(m, "Black", 0, -1.11, 39.5, 44.78, 1.43, 9.5, 1.19)
    m.box("NameSign", (0, -2.06, 39.5), (42, 0.16, 7))
    for z in [35.52, 43.48]:
        m.box("Glow", (0, -1.91, z), (40, 0.3, 0.28))
    for s in SIDES:
        for j in range(4):
            lens(m, s * (21.81 + j * 2.59), -2.21, 32.51, 0.67, "Light")
        m.stripes(s * 11.06, -2.09, 32.43, 18.7, 1.67, 10, "Trim")


def shutter(m):
    m.prefix = "Door"
    m.origins["Door"] = (0, 0, 31)
    for j in range(16):
        z = (j + 0.5) * 31 / 16
        slab(m, "Panel", 0, 0, z, 64, 0.78, 31 / 16, 0.24)
        for s in SIDES:
            plate(m, "Panel", s * 15.51, -0.47, z, 29.89, 0.25, 1.77, 0.27)
            for x in [1.64, 29.33]:
                m.bolt(s * x, -0.62, z, 0.19, "Panel")
        m.box("Panel", (0, -0.64, z), (1.38, 0.47, 1.84))
    for s in SIDES:
        for j in range(3):
            line(
                m,
                "Panel",
                (s * 3, -0.74, 6 + j * 7.54),
                (s * 26, -0.74, 11 + j * 7.54),
                0.68,
                0.21,
            )
    m.post("Drum", (-32, 0, 32.39), (32, 0, 32.39), 1.33, 16)
    m.prefix = "Hood"
    plate(m, "PaintDark", 0, -0.33, 32.64, 65.8, 3.86, 3.24, 0.46)
    for s in SIDES:
        m.stripes(19.73 * s, -2.32, 32.58, 20.56, 1.75, 13, "Trim")
        plate(m, "Glow", 9.21 * s, -2.34, 32.61, 1.23, 0.16, 1.69)
    badge(m, 0, -2.41, 32.47, 3.61)


BUILDING = {
    "Shell": shell,
    "Frame": frame,
    "Door": shutter,
    "Office": office,
    "Floodlight": beacon,
    "Windsock": sock,
    "Crate": case,
    "Barrel": can,
    "ToolCart": toolbox,
    "ToolWall": wall,
    "CableReel": reel,
    "HangingLamp": pendant,
    "Banner": pennant,
}
