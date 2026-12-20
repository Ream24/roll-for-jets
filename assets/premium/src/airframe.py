"""Premium slot geometry. Use the existing canopy, equipment and hull sockets."""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parent / "vfx/3d/src"))
sys.path.insert(0, str(ROOT.parent / "models/src"))
sys.path.insert(0, str(ROOT / "src"))

import itertools
from math import cos, pi, sin, tau

import celestial
import rarity
from build import split_materials
from forge import (
    bpy,
    imported,
    landmarks,
    marker,
    np,
    read,
    surface,
    tree,
    vec,
    xyz,
)
from players import MOUNTS
from premium_palette import colors, key, tiers
from shapes import Mesh

# span, tip leading + trailing, root leading + trailing, outer break leading + trailing, tail form, cant, nose length
profiles = [
    (9.55, 1.65, 3.83, -3.3, 3.12, -0.83, 3.43, 0, 0.06, 9.3),
    (8.48, 1.05, 3.14, -3.85, 3.8, -1.62, 2.63, 1, 0.10, 10.15),
    (10.4, 2.8, 4.48, -3.9, 3.31, -0.65, 2.94, 2, 0.34, 10.45),
    (8.72, 3.28, 4.42, -4.65, 4.9, -1.05, 4.67, 4, 0, 11.45),
    (10.34, 1.74, 2.86, -4.65, 4.25, -1.36, 4.12, 3, 1.06, 10.7),
    (10.95, 0.36, 2.41, -3.94, 3.35, -1.54, 2.54, 0, 0, 10.7),
    (9.96, 2.23, 3.1, -4.9, 5.59, -1.58, 4.94, 3, 0.88, 11.35),
    (10.75, 2.38, 4.32, -4.55, 4.06, -0.8, 3.69, 2, 0.22, 11.2),
    (9.53, 4.18, 5.57, -4.42, 4.3, -1.22, 3.3, 1, 0.43, 11.5),
    (12.49, 1.48, 2.8, -4.95, 4.3, -1.19, 2.58, 0, 0, 11.8),
    (10.96, 4.01, 5.54, -6.76, 6.52, -2.36, 5.43, 3, 0.48, 12.25),
]


def loft(m, rows, c, caps=None):
    # Keep the smallest individual bevels volumetric.
    pts = np.array(rows)
    dim = np.ptp(pts, axis=(0, 1))
    assert min(dim) > 0
    center = pts.mean(axis=(0, 1))
    rows = center + (pts - center) * np.maximum(1, 0.152 / dim)
    m.loft([[xyz(p) for p in row] for row in rows], c, caps)


def section(t, x):
    i = tiers.index(t)
    span, _front, back, a, _b, _c, _d, *_ = profiles[i]
    cut = span * 0.7
    sweep = [0.68, 0.56, 0.63, 0.94, 0.71, 0.64, 0.85, 0.77, 0.94, 0.74, 1.04][i]
    xc = abs(x)
    lead, trail, cy, h = orig_section(t, xc)
    if xc > cut:
        t1 = (xc - cut) / (span - cut)
        point = back + sweep
        lead = float(
            np.interp(xc, [cut, span], [orig_section(t, cut)[0], point - 0.08])
        )
        trail = float(
            np.interp(xc, [cut, span], [orig_section(t, cut)[1], point + 0.08])
        )
        cy -= 0.092 * t1
        h *= 1 - 0.56 * t1
    # Long straight leading spar with a smaller rake change at the last outboard panel
    ruled = a + (back + sweep - 0.08 - a) * min(1, max(0, (xc - 0.8) / (span - 0.8)))
    lead = 0.56 * ruled + 0.44 * lead
    return lead, trail, cy, h


def orig_section(t, x):
    span, front, back, a, b, c, d, *_ = profiles[tiers.index(t)]
    return [
        float(np.interp(abs(x), [0.8, 4.6, span], y))
        for y in [(a, c, front), (b, d, back), (0.12, 0, 0.24), (0.48, 0.295, 0.118)]
    ]


def wings(t, m):
    i = tiers.index(t)
    span, _front, _back, _a, _b, _c, _d, tail, cant, _length = profiles[i]
    for s in (-1, 1):
        stations = [
            0.8,
            2.66,
            2.74,
            4.6,
            4.68,
            span * 0.7,
            span * 0.705,
            span - 0.99,
            span - 0.72,
            span - 0.42,
            span - 0.1,
            span,
        ]
        rows = []
        for x in stations:
            l, r, y, h = section(t, x)
            u = x / span
            q = 0.2 + 0.32 * (1 - u) if i in (0, 3, 5, 7, 9) else 0.19 + 0.27 * u
            chord = [
                (0, 0),
                (0.049, 0.48),
                (0.092, 0.76),
                (0.11, 0.84),
                (q, 1),
                (q + 0.082, 0.97),
                (0.691, 0.63),
                (0.724, 0.55),
                (0.742, 0.52),
                (0.974, 0.12),
                (1, -0.07),
                (0.72, -0.44),
                (0.31, -0.71),
                (0.067, -0.55),
            ]
            rows.append([(s * x, y + h * v, l + (r - l) * u) for u, v in chord])

        def paint(k, j):
            if j == 10:
                return "Ink"
            if i == 10 and j == 3:
                return "Ink"
            if i == 10 and j == 5 and k in (3, 4, 5):
                return "Alloy"
            if i == 4 and j == 5 and k > 5:
                return "Stripe"
            if i == 2 and j == 3:
                return "Stripe"
            if i == 3 and j == 5 and k < 7:
                return "Stripe"
            if i == 5 and 1 <= k <= 8:
                return (
                    "R" + str([1, 1, 1, 2, 3, 4, 4, 5, 6][k])
                    if j in (3, 5)
                    else "Shell"
                )
            if i == 9 and j == 3:
                return "Stripe"
            if j == 5 and i in (1, 4, 6, 8, 10):
                return "Ink"
            return "Shell"

        def finishcoat(k, j):
            if k == 10:
                return "Metal"
            if j == 0:
                return "Metal"
            if j == 1:
                return "Coat"
            if j == 2:
                return "Metal"
            if j == 9:
                return "Metal"
            if j == 7:
                return "Midnight"
            if j == 8:
                return ("Coat" if k < 7 else "Metal") if k not in (1, 4, 6) else "Onyx"
            if k == 9:
                return "Metal"
            if k == 8:
                return "Metal"
            if k == 7:
                return "Onyx"
            if j == 6:
                return "Metal"
            if j == 4:
                return "Coat" if i in (0, 3, 7, 9) else "Stripe"
            if j == 5 and i == 7:
                return "Shell"
            return paint(k, j)

        loft(m, rows, finishcoat, "Ink")
        # Load spreaders enclosing the upper end of each original booster pylon.
        loft(
            m,
            [
                [
                    (s * (4.6 + u * w), y + v * h, z)
                    for u, v in [
                        (-1, 0),
                        (-0.58, 1),
                        (0.58, 1),
                        (1, 0),
                        (0.46, -1),
                        (-0.46, -1),
                    ]
                ]
                for z, w, h, y in [
                    (-0.03, 0.12, 0.17, -0.16),
                    (0.38, 0.47, 0.29, -0.21),
                    (0.94, 0.43, 0.27, -0.21),
                    (1.62, 0.12, 0.14, -0.12),
                ]
            ],
            lambda k, j: "Ink" if j in (3, 4, 5) else "Alloy",
        )

        # Paired rear turbines, beveled rectangular intakes and tapered compressor housings.
        def casing(z, x, w, h, y, s=s):
            corners = [
                (-1, 0.52),
                (-0.74, 1),
                (0.62, 1),
                (1, 0.42),
                (1, -0.48),
                (0.56, -1),
                (-0.76, -1),
                (-1, -0.52),
            ]
            return [
                (s * (x + w * u), y + h * v, z + 0.35 * u * max(0, min(1, -z - 2)))
                for u, v in corners
            ]

        dz = 0.45 if i < 4 else 0
        z0 = -3.48 + dz
        spec = [
            (z0 - 0.02, 1.81, 0.59, 0.56, 0.05),
            (z0, 1.81, 0.74, 0.72, 0.05),
            (z0 + 0.29, 1.81, 0.78, 0.74, 0.05),
            (-1.35, 1.91, 0.86, 0.82, 0.04),
            (0.78, 1.89, 0.84, 0.79, 0.07),
            (3.48, 1.36, 0.77, 0.71, 0.13),
            (5.16, 1.07, 0.69, 0.66, 0.16),
            (5.58, 1.04, 0.63, 0.61, 0.16),
        ]

        def cowl(k, j):
            if k == 0:
                return "Ink"
            if k == 1:
                return "Metal"
            if k == 6:
                return "Carbon"
            if j in (2, 6):
                return "Metal"
            if j == 3:
                return "Ink"
            return "Shell"

        loft(m, [casing(*q) for q in spec], cowl, "Vent")
        rings = [
            (5.47, 0.66),
            (5.81, 0.69),
            (5.95, 0.68),
            (6.36, 0.57),
            (6.39, 0.46),
            (6.03, 0.39),
        ]
        loft(
            m,
            [
                [
                    (s * (1.04 + w * cos(j * pi / 7)), 0.16 + w * sin(j * pi / 7), z)
                    for j in range(14)
                ]
                for z, w in rings
            ],
            lambda k, j: [
                "Alloy",
                "Metal",
                "Carbon" if j % 2 else "Satin",
                "Metal",
                "Vent",
            ][k],
            "Lit",
        )
        # Tailplane and canted rudders attached to the aft body
        if tail < 3:
            reach = [4.4, 4.84, 5.17][tail]
            ztip = [6.05, 6.63, 6.22][tail] + 0.12 * max(i - 6, 0)
            loft(
                m,
                [
                    [
                        (s * x, y + h * v, l + (r - l) * q)
                        for q, v in [
                            (0, 0),
                            (0.135, 0.75),
                            (0.25, 1),
                            (0.72, 0.7),
                            (1, 0),
                            (0.55, -0.58),
                        ]
                    ]
                    for x, l, r, y, h in [
                        (0.69, 3.84, 6.39, 0.13, 0.28),
                        (reach - 0.76, ztip - 0.64, ztip + 1.12, 0.29, 0.135),
                        (reach + 0.07, ztip + 0.91, ztip + 1.10, 0.31, 0.081),
                    ]
                ],
                lambda k, j: (
                    "Stripe" if k or j == 1 else ("Ink" if j in (0, 3) else "Shell")
                ),
                "Carbon",
            )
        if tail in (0, 4) and s == 1:
            continue
        height = [3.78, 3.07, 3.55, 2.11, 3.42][tail] + (0.58 if i == 10 else 0)
        x0 = 0 if tail in (0, 4) else 1.26
        ztip = 5.29 if tail != 3 else 5.76
        rows = []
        for f in [0, 0.51, 0.59, 0.79, 0.93, 1]:
            l = 1.62 + (ztip - 1.62) * f
            r = 5.62 + (ztip + 1.35 - 5.62) * f
            rows.append(
                [
                    (
                        s * (x0 + cant * f * height + v * (0.22 - 0.14 * f)),
                        0.26 + height * f,
                        l + (r - l) * q,
                    )
                    for q, v in [
                        (0, 0),
                        (0.16, 1),
                        (0.72, 0.63),
                        (1, 0),
                        (0.72, -0.63),
                        (0.16, -1),
                    ]
                ]
            )
        loft(
            m,
            rows,
            lambda k, j: (
                "Ink" if j in (2, 3) else ["Coat", "Metal", "Ink", "Metal", "Ink"][k]
            ),
            "Lit",
        )


def nose(t, m):
    i = tiers.index(t)
    length = profiles[i][-1]
    # Radome, faceted nose and cockpit fairing.
    rings = [
        (-length, 0.033, -0.18),
        (-length + 0.71, 0.207, -0.152),
        (-length * 0.72, 0.686, -0.04),
        (-length * 0.72 + 0.14, 0.718, -0.04),
        (-5.64, 0.983, 0),
        (-4.84, 1.044, 0),
    ]
    loft(
        m,
        [
            [
                (w * cos(pi * j / 7), y + w * 0.952 * sin(pi * j / 7), z)
                for j in range(14)
            ]
            for z, w, y in rings
        ],
        lambda k, j: (
            "Ink"
            if k == 0
            else (
                ("Metal")
                if k == 2 or j in (0, 6)
                else ("Carbon" if k == 1 and i in [0, 2, 4, 6, 8, 10] else "Shell")
            )
        ),
    )

    for s in (-1, 1):
        # Raised faceted brow leading to the windscreen
        loft(
            m,
            [
                [
                    (s * (x + u * w), y + v * w, z)
                    for u, v in [
                        (-1, -1.62),
                        (-1, 0),
                        (-0.51, 0.52),
                        (0.42, 0.52),
                        (1, 0),
                        (1, -1.62),
                    ]
                ]
                for z, x, w, y in [
                    (-length * 0.795, 0.073, 0.046, 0.421),
                    (-length * 0.72, 0.211, 0.116, 0.579),
                    (-5.43, 0.524, 0.116, 0.813),
                    (-4.42, 0.658, 0.141, 0.796),
                    (-3.16, 0.862, 0.12, 0.87),
                ]
            ],
            lambda k, j: "Metal" if j in (1, 3) else "Coat",
        )


# Wing panels are solids contoured to each wing. Heights measured from the ventral datum.
def hardware(t, m, refs):
    i = tiers.index(t)
    span, _front, _back, a, _b, _c, _d, tail, cant, _length = profiles[i]
    for s, side in [(-1, "Left"), (1, "Right")]:

        def pod(
            x,
            y,
            z,
            w,
            l,
            skew,
            top,
            bezel="Metal",
            bottom="Onyx",
            rise=0.13,
            cut=0.37,
            s=s,
        ):
            rim = [
                (-1, -0.53),
                (-cut, -1),
                (cut, -1),
                (1, -0.53),
                (1, 0.53),
                (cut, 1),
                (-cut, 1),
                (-1, 0.53),
            ]
            loft(
                m,
                [
                    [
                        (
                            s * (x + w * u * scale),
                            y + h,
                            z + l * v * scale + u * skew * scale,
                        )
                        for u, v in rim
                    ]
                    for scale, h in [
                        (0.94, -0.21),
                        (1, 0),
                        (0.82, rise),
                        (0.68, rise + 0.016),
                    ]
                ],
                lambda k, j: [bottom, bezel, top][k],
                top,
            )

        def panel(spots, col, edge="Metal", height=0.05, depth=0.17, s=s):
            ring = []
            for x, q1, q2 in spots:
                l, r, y, h = section(t, x)

                def prof(q, x=x, y=y, h=h):
                    f = (
                        0.2 + 0.32 * (1 - x / span)
                        if i in (0, 3, 5, 7, 9)
                        else 0.19 + 0.27 * x / span
                    )
                    return y + h * np.interp(
                        q,
                        [
                            0,
                            0.049,
                            0.092,
                            0.11,
                            f,
                            f + 0.082,
                            0.691,
                            0.724,
                            0.742,
                            0.974,
                            1,
                        ],
                        [0, 0.63, 0.8, 0.84, 1, 0.97, 0.63, 0.55, 0.52, 0.12, -0.07],
                    )

                row = []
                for f, dy in [
                    (0, -depth),
                    (0, 0),
                    (0.09, height),
                    (0.91, height),
                    (1, 0),
                    (1, -depth),
                ]:
                    q = q1 + (q2 - q1) * f
                    row.append((s * x, prof(q) + dy + 0.027, l + (r - l) * q))
                ring.append(row)
            loft(
                m,
                ring,
                lambda row, face: [edge, edge, col, edge, "Onyx", "Onyx"][face],
                edge,
            )

        # Articulated slats and engraved vanes.
        xs = [2.45, 4.52, span * 0.651, span - 0.99]
        for j, (x0, x1) in enumerate(itertools.pairwise(xs)):
            p1, p2 = x0 + 0.055, x1 - 0.058
            panel(
                [(p1, 0.134, 0.173), (p1 + 0.21, 0.134, 0.235), (p2, 0.134, 0.201)],
                "Metal" if j == 0 else "Coat",
                "Metal",
                0.038,
            )
            panel(
                [(p1, 0.77, 0.94), (p2 - 0.16, 0.77, 0.94), (p2, 0.77, 0.876)],
                "Ink" if i in (0, 1, 2, 7, 8, 9) else "Shell",
                "Onyx",
                0.045,
            )
            if j == 1:
                for x in np.linspace(p1 + 0.13, p1 + 0.57, 3):
                    panel(
                        [(x, 0.796, 0.91), (x + 0.086, 0.796, 0.91)],
                        "Metal",
                        "Metal",
                        0.076,
                    )
        # Recessed socket carries power into the swept fillet.
        x0 = abs(refs["Root" + side][0])
        node = round(x0 + 0.525, 3)
        l, r, y, h = section(t, node)
        z = l + 0.423 * (r - l)
        cy = y + h
        refs["Emitter" + side] = [s * node, cy + 0.264, z]
        pod(node, cy - 0.005, z, 0.761, 1.22, 0.33, "Onyx", "Metal", rise=0.13)
        pod(node, cy + 0.114, z, 0.548, 0.88, 0.25, "Power", "Coat", rise=0.108)
        pod(
            node,
            cy + 0.22,
            z,
            0.296,
            0.539,
            0.139,
            "Heart" if i in [3, 5, 6, 8, 10] else "Metal",
            "Metal",
            rise=0.093,
            cut=0.12,
        )
        feed = [
            (node, 0.33, 0.52),
            (node + 0.82, 0.31, 0.525),
            (4.57, 0.304, 0.456),
            (span * 0.67, 0.28, 0.39),
            (span - 0.94, 0.27, 0.325),
        ]
        panel(feed, "Ink", "Metal", 0.074)
        panel(
            [(x, q + (v - q) * 0.34, q + (v - q) * 0.65) for x, q, v in feed],
            "Power",
            "Coat",
            0.102,
        )
        # Splayed cooling louvers between actuator and wing badge
        for j in range(3 + i % 2):
            x = 4.21 + j * 0.294
            panel([(x, 0.515, 0.66), (x + 0.17, 0.501, 0.639)], "Onyx", "Satin", 0.097)
        # Tier insignia in a faceted escutcheon on the outer wing
        x = span * 0.696
        l, r, y, h = section(t, x)
        cc = y + h * 0.79
        z = l + (r - l) * 0.486
        radius = min(0.885, (r - l) * 0.224)
        pod(
            x,
            cc + 0.008,
            z,
            radius * 1.25,
            radius,
            0.41,
            "Ink",
            "Metal",
            rise=0.083,
            cut=0.112,
        )
        refs["Crest" + side] = [s * x, cc + 0.136, z]

        def badge(points, color, high=0.169, *, s=s, x=x, radius=radius, cc=cc, z=z):
            loft(
                m,
                [
                    [
                        (
                            s * (x + u * radius * scale),
                            cc + dy,
                            z + (v * radius + 0.33 * u) * scale,
                        )
                        for u, v in points
                    ]
                    for scale, dy in [(1, -0.026), (1, high - 0.027), (0.878, high)]
                ],
                lambda k, j: "Coat" if k == 0 else color,
                color,
            )

        if i in (0, 1, 2, 3):
            for j in range(2):
                v = -0.45 + j * 0.45
                badge(
                    [
                        (-0.63, v + 0.27),
                        (0, v),
                        (0.63, v + 0.27),
                        (0.63, v + 0.46),
                        (0, v + 0.23),
                        (-0.63, v + 0.46),
                    ],
                    "Metal" if j == 0 else "Power",
                )
        elif i == 10:
            for j in (-1, 1):
                badge(
                    [
                        (j * u, v)
                        for u, v in [
                            (0.015, 0),
                            (0.421, -0.378),
                            (0.782, 0),
                            (0.421, 0.378),
                        ]
                    ],
                    "Chrome",
                )
                badge(
                    [
                        (j * u, v)
                        for u, v in [
                            (0.245, 0),
                            (0.421, -0.177),
                            (0.58, 0),
                            (0.421, 0.177),
                        ]
                    ],
                    "Power",
                    0.201,
                )
        elif i == 7:
            badge(
                [
                    (-0.68, -0.3),
                    (-0.23, -0.032),
                    (0, -0.55),
                    (0.23, -0.032),
                    (0.68, -0.3),
                    (0.46, 0.29),
                    (-0.46, 0.29),
                ],
                "Metal",
            )
            badge([(-0.45, 0.38), (0.45, 0.38), (0.374, 0.49), (-0.374, 0.49)], "Metal")
        else:
            n = [4, 4, 4, 4, 3, 6, 5, 4, 4, 6, 4][i]
            badge(
                [
                    (
                        (0.69 if j % 2 == 0 else 0.293) * sin(j * pi / n),
                        (0.61 if j % 2 == 0 else 0.26) * cos(j * pi / n),
                    )
                    for j in range(n * 2)
                ],
                "Metal",
            )
            badge([(0, -0.303), (0.233, 0), (0, 0.303), (-0.233, 0)], "Power", 0.205)
        # Recessed side intakes, jointed compressor cover and milled outlet louvres.
        z0 = -3.48 + (0.45 if i < 4 else 0)
        pod(1.9, 0.811, -0.973, 0.505, 1.47, 0.138, "Coat", "Metal", rise=0.123)
        for j in range(4):
            z = -1.81 + 0.458 * j
            pod(1.9, 0.923, z, 0.343, 0.142, 0.135, "Midnight", "Onyx", rise=0.064)
        for j in range(5):
            z = 0.868 + 0.385 * j
            x = 1.89 - 0.2 * (z - 0.83)
            pod(
                x,
                0.811,
                z,
                0.441,
                0.168,
                0.148,
                "Onyx",
                "Metal" if j == 0 else "Satin",
                rise=0.096,
            )
        for j in range(3):
            x = 1.72 + j * 0.237
            loft(
                m,
                [
                    [
                        (s * (x + u), y, z0 - 0.09 + 0.35 * (x + u - 1.81) / 0.59 + dz)
                        for u, dz in [
                            (-0.047, -0.045),
                            (0.049, -0.045),
                            (0.049, 0.16),
                            (-0.047, 0.16),
                        ]
                    ]
                    for y in (-0.35, 0.432)
                ],
                "Satin",
            )
        # Paired nacelle doors and nozzle petals.
        for j in range(14):
            a = tau * j / 14
            loft(
                m,
                [
                    [
                        (
                            s * (1.04 + (w + dy) * cos(a + du)),
                            0.16 + (w + dy) * sin(a + du),
                            z,
                        )
                        for du, dy in [
                            (-0.185, -0.081),
                            (-0.174, 0.044),
                            (0.174, 0.044),
                            (0.185, -0.081),
                        ]
                    ]
                    for z, w in [(5.9, 0.68), (6.32, 0.587), (6.457, 0.571)]
                ],
                lambda k, j: "Metal" if k else "Satin" if j == 1 else "Onyx",
                "Onyx",
            )
        # Staggered tail markings, kept inside the actual fin.
        height = [3.78, 3.07, 3.55, 2.11, 3.42][tail] + (0.58 if i == 10 else 0)
        x0 = 0 if tail in (0, 4) else 1.26
        for j in range(3):
            rows = []
            for f in [0.23 + j * 0.096, 0.281 + j * 0.096]:
                l = 1.62 + ((5.29 if tail != 3 else 5.76) - 1.62) * f
                rows.append(
                    [
                        (
                            s * (x0 + cant * f * height + v * (0.22 - 0.14 * f)),
                            0.26 + height * f,
                            l + q,
                        )
                        for q, v in [
                            (0.26, 0.3),
                            (0.35, 1.32),
                            (1.54 - 0.25 * j, 1.13),
                            (1.69 - 0.25 * j, 0.32),
                        ]
                    ]
                )
            loft(m, rows, "Metal" if j < 2 else "Power")
    # Dorsal spine with a sequence of tapered light ports

    for n, (z, y, w) in enumerate(
        [
            (1.08, 1.02, 0.52),
            (1.68, 0.948, 0.464),
            (2.28, 0.884, 0.374),
            (2.88, 0.839, 0.303),
        ]
    ):
        h = refs["Spine" + str(n)][1]
        pod(
            0,
            h - 0.039,
            z,
            w,
            0.313,
            0,
            "Power" if n < 3 else "Metal",
            "Onyx",
            rise=0.088,
        )


def slot(t, m, name):
    m.colors = [key(t, label) if label in colors(t) else label for label in m.colors]
    return m.finish(name)


def make(t, socket):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    hull = Mesh()
    if t in rarity.SUPER:
        celestial.hull(hull, list(rarity.SUPER).index(t), ornaments=False)
    else:
        rarity.hull(hull, rarity.BASE.index(t))
    canopy = {
        "Glass": "JetCanopy",
        "Sky": "JetSky",
        "Ice": "JetIce",
        "Rubber": key(t, "Metal"),
    }
    hull.colors = [canopy.get(c, c) for c in hull.colors]
    body = hull.finish("Hull")
    rarity.tint(body, rarity.TIERS[t])
    tank = rarity.build_slot("FuelTank", t)
    gun = rarity.build_slot("Weapon", t)
    m = Mesh()
    nose(t, m)
    engine = slot(t, m, "Engine")
    m = Mesh()
    wings(t, m)

    # Fit the light wells to real surfaces before adding the inlays.
    def bvh(mesh):
        return tree({"mesh": (np.asarray([xyz(p) for p in mesh.verts]), mesh.faces)})

    bodytree = bvh(hull)
    airfoil = bvh(m)
    refs = {}
    for s, side in [(-1, "Left"), (1, "Right")]:
        for label, x in [
            ("Root", 2.55),
            ("Wingtip", profiles[tiers.index(t)][0] - 0.02),
            ("Pylon", 4.6),
        ]:
            l, r, y, h = section(t, x)
            refs[label + side] = vec(
                airfoil.find_nearest((s * x, y + h, l + 0.32 * (r - l)))[0]
            )
    for n, z in enumerate([1.08, 1.68, 2.28, 2.88]):
        refs["Spine" + str(n)] = vec(bodytree.find_nearest((0, 1.5, z))[0])
    hardware(t, m, refs)
    wing = slot(t, m, "Wings")
    slots = [body, wing, tank, gun, engine]
    for name, pos in MOUNTS.items():
        empty = marker("Attach_" + name, xyz(pos))
        empty.parent = body
    data = {o.name + "_mesh": surface(o) for o in slots}
    refs.update(landmarks(data))
    refs["EngineNozzle"] = read(ROOT.parent / "vfx/flames.json")[t]["Ref_EngineNozzle"]
    for name, p in read(ROOT.parent / "vfx/muzzles.json")[t].items():
        if name.startswith("Ref_Muzzle"):
            refs[name[4:]] = p
    skin = tree({"Wings": surface(wing)})
    for side, s in [("Left", -1), ("Right", 1)]:
        for tag, point in [
            ("Crystal", (s * socket[0], socket[1], socket[2])),
            ("AuxNozzle", (s * 1.04, 0.16, 6.03)),
            ("Emitter", refs["Emitter" + side]),
            ("Crest", refs["Crest" + side]),
        ]:
            refs[tag + side] = vec(skin.find_nearest(point)[0])
    for name, p in refs.items():
        marker("Ref_" + name, p)
    bpy.context.view_layer.update()
    bpy.context.preferences.filepaths.save_version = 0
    path = ROOT / "models" / ("Plane_" + t)
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(path.with_suffix(".blend")), compress=True)
    for obj in slots:
        split_materials(obj)
    bpy.ops.export_scene.fbx(
        filepath=str(path.with_suffix(".fbx")),
        object_types={"EMPTY", "MESH"},
        axis_forward="-Y",
        axis_up="Z",
        use_triangles=True,
        bake_anim=False,
        add_leaf_bones=False,
        mesh_smooth_type="FACE",
    )
    data = imported(path)
    print("PLANE", t, len(data), sum(len(f) for p, f in data.values()), flush=True)
    return refs, data
