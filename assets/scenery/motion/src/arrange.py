"""Game positions use X across the airfield and Z increasing behind the hangars."""

import random
from math import cos, pi, sin

from airkits import depot, fence, garden, light, orchard, roadlight, strip, tow, tower
from details import blooms, field
from extras import engine, jetbreak, loading, radar, sign
from heights import balloon, summit
from land import arch, banks, boat, carriage, jetty, pond, road
from landmarks import farm, grove
from routes import puffs
from solids import Kit
from wind import millbase, sails


def pines(k):
    m = grove(0, k)
    # Three paints per cluster, preserving tonal variation between groups.
    ramp = (
        ["1b5154", "227950", "66b83d"]
        if k == 1
        else ["164849", "18765d", "32a063"]
        if k == 2
        else ["15445b", "196665", "289780"]
    )
    old = [
        "16464c",
        "13705a",
        "30a461",
        "124944",
        "187650",
        "78bf3f",
        "154459",
        "136663",
        "24947b",
    ]
    m.m = [ramp[old.index(c) % 3] if c in old else ramp[0] for c in m.m]
    return m


def rise():
    m = Kit(144)
    m.stone(0, 0, -12, 146, 153, 119, "68b840", 10)
    return m


def route():
    rng = random.Random(1234)
    kits = {}
    layout = []

    def put(f, x, z, h=8, scale=1, yaw=0, zone="Meadows", name=None):
        key = "Vale_" + (name or f.__name__.title())
        if key not in kits:
            kits[key] = f()
        layout.append(
            [
                key,
                zone,
                round(x, 3),
                round(h, 3),
                round(z, 3),
                round(scale, 4),
                round(yaw, 5),
            ]
        )

    for f in (banks, pond, road):
        put(f, 0, 0, 0, zone="Ground")
    put(jetbreak, 0, 0, 0, zone="Verge")
    for x in range(-375, 376, 150):
        put(loading, x, 329.14, 0.32, zone="Service")
    for x in [-375, -225, -75, 75, 225, 375]:
        put(sign, x, 113, 0.32, 0.88, pi if x > 0 else 0, "Verge")
    # The rail, all six lead-ins and the player doors keep their original footprints.
    for j, x in enumerate(range(-300, 301, 150)):
        put(garden, x, 244, 0.32, 0.94, 0, "Apron")
        put(roadlight, x, 214, 0.32, 0.95, 0, "Apron")
        put(tow, x, 295, 0.32, 0.92, pi / 2 if j % 2 else -pi / 2, "Apron")
        put(garden, x, 331, 0.32, 0.67, pi / 2, "Apron")
    for s in (-1, 1):
        for x in [68, 127, 186, 255, 324, 392, 455]:
            put(fence, x * s, 106, 0.28, 0.88, 0, "Verge")
            put(strip, x * s, 101, 0.27, 0.87, 0, "Verge")
        for z in [12, 36, 60, 84, 108, 132, 156]:
            put(light, s * 28, z, 0.3, 0.81, 0, "Verge")
        for x in [75, 225, 375]:
            put(roadlight, s * (x + 27), 118, 0.32, 0.9, 0, "Apron")
        for x in [151, 298, 431]:
            put(tow, x * s, 132, 0.32, 1.19, 0 if s == 1 else pi, "Apron")
        for k in range(3):
            put(fence, s * 481, 169 + k * 70, 0.32, 0.92, pi / 2, "Apron")
        for z in [144, 246, 331]:
            put(orchard, s * 473, z, 0.32, 1, 0, "Apron")
        if s == 1:
            for k in range(7):
                put(strip, -450 + k * 150, 354, 0.32, 1.42, 0, "Meadows")
    # Distinct silhouettes on both sides of the runway.
    put(tower, -149, 396, 7.44, 1, 0, "Airside")
    put(depot, -438, 444, 8, 1, 0.14, "Airside")
    put(depot, -541, 189, 4, 0.83, pi / 2, "Airside")
    put(radar, -551, 78, 5, 1.05, -0.27, "Airside")
    for x, z, s, a in [(327, 586, 1.02, pi - 0.31), (-478, 605, 0.78, pi + 0.28)]:
        put(millbase, x, z, 8, s, a)
        put(sails, x + 39 * sin(a) * s, z + 39 * cos(a) * s, 8 + 104 * s, s, a)
    put(farm, 62, 626, 8, 0.92, pi - 0.12)
    put(farm, -304, 591, 8, 0.61, pi + 0.41)
    put(farm, 881, 328, 16, 0.68, -0.58)
    for x, z in [
        (188, 579),
        (189, 693),
        (-112, 568),
        (-204, 567),
        (-225, 682),
        (-348, 695),
        (-458, 729),
        (365, 702),
    ]:
        put(field, x, z, 8, 0.87, rng.uniform(-0.12, 0.12))
    for x, z, k in [
        (-385, 85, 0.76),
        (-288, 74, 0.84),
        (-218, 81, 0.78),
        (-157, 67, 0.66),
        (-98, 84, 0.58),
        (119, 95, 0.33),
        (185, 94, 0.34),
        (161, 6, 0.45),
        (260, 8, 0.46),
        (415, 15, 0.53),
    ]:
        put(
            orchard,
            x,
            z,
            8 if x > 0 and z < 20 else 0.29,
            k,
            rng.uniform(-1, 1),
            "Verge",
        )
    for x, z in [
        (-491, 361),
        (-315, 360),
        (-277, 401),
        (-230, 393),
        (-60, 397),
        (12, 414),
        (109, 406),
        (207, 374),
        (250, 399),
        (395, 365),
        (445, 414),
    ]:
        put(
            orchard,
            x,
            z,
            8 if z >= 407 else 0.29 + 7.7 * max(0, (z - 359) / 48),
            1.29,
            rng.uniform(-1, 1),
        )
    for x, z in [
        (-409, 421),
        (-229, 491),
        (114, 525),
        (201, 414),
        (357, 416),
        (354, 518),
        (-52, 501),
        (135, 723),
        (-330, 494),
        (10, 362),
    ]:
        put(blooms, x, z, 8 if z > 406 else 0.4, 0.84, rng.uniform(-0.4, 0.4))
    put(jetty, 447, 517, 8, 1.04, 0, "Waterside")
    put(boat, 589, 524, 0.27, 1.29, -0.73, "Waterside")
    put(boat, 643, 445, 0.27, 0.81, 0.41, "Waterside")
    put(boat, 601, 336, 0.27, 0.67, 0.29, "Waterside")
    # Stone railway following the foot of the valley.
    for j in range(14):
        put(arch, -600 + j * 100, 815, 7, 1, 0, "Viaduct")
    put(engine, 145, 815, 88.18, 1, 0, "Viaduct")
    for j in range(4):
        put(carriage, -167 + j * 78, 815, 88.18, 1, 0, "Viaduct")
    for x, z in [
        (-630, 98),
        (-510, 489),
        (-619, 910),
        (-644, 383),
        (-312, 749),
        (-106, 746),
        (108, 742),
        (419, 741),
        (801, 155),
        (793, 554),
        (775, 765),
    ]:
        put(rise, x, z, 5, rng.uniform(0.39, 0.66), rng.random(), "Hills")
    # The same spruce silhouettes and snowline as the first 500 m.
    for k in range(3):

        def grovekit(k=k):
            return pines(k)

        for j in range(11):
            x = [-635, -704, 809][k] + rng.uniform(-48, 49)
            put(
                grovekit,
                x,
                64 + j * 91,
                7,
                rng.uniform(0.74, 1.29),
                rng.random(),
                "Timber",
                "Pines" + str(k),
            )
        for j in range(8):
            x = rng.uniform(-775, 790)
            put(
                grovekit,
                x,
                rng.uniform(885, 1010),
                8,
                rng.uniform(1, 1.45),
                rng.random(),
                "Timber",
                "Pines" + str(k),
            )
    for j, (x, z) in enumerate(
        [
            (-455, 63),
            (-327, 59),
            (-246, 48),
            (-127, 46),
            (357, 10),
            (-531, 309),
            (-533, 416),
            (-558, 562),
            (-528, 683),
            (-378, 528),
            (-174, 494),
            (42, 532),
            (279, 520),
            (415, 590),
            (450, 653),
            (460, 728),
            (812, 431),
        ]
    ):
        h = 0.28 if z < 100 and x < 0 else 8
        put(
            lambda: pines(0),
            x,
            z,
            h,
            0.36 if z < 100 else 0.53,
            rng.random(),
            "Timber",
            "Pines0",
        )
    for j in range(9):
        x = -1040 + j * 256
        put(rise, x, 1007, 6, 1.15, rng.random(), "Hills")
        put(
            lambda: summit(0, 1),
            x,
            1271,
            0,
            rng.uniform(0.76, 1.33),
            rng.random(),
            "Peaks",
            "Peak",
        )
    for s in [-1, 1]:
        for j in range(5):
            put(
                lambda: summit(0, 2),
                s * rng.uniform(953, 1129),
                82 + j * 223,
                0,
                rng.uniform(0.53, 1.05),
                rng.random(),
                "Peaks",
                "Summit",
            )
        for j in range(4):
            put(
                rise,
                s * 917,
                109 + 222 * j,
                8,
                rng.uniform(0.81, 1.54),
                rng.random(),
                "Hills",
            )
        put(lambda: puffs(0), s * 713, 851, 419, 0.88, 0, "Sky", "Cloud")
    for x, z, h, k in [
        (-366, 695, 201, 0.88),
        (289, 696, 257, 1.21),
        (480, 833, 194, 0.68),
        (-818, 123, 271, 1.06),
    ]:
        put(lambda: balloon(0), x, z, h, k, 0, "Sky", "Balloon")
    return kits, layout
