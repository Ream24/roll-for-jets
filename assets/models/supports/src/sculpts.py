"""Tier-specific aircraft support silhouettes. The nose points down Blender Y."""

from math import sin, cos, tau, pi
from geometry import Kit, P, G, D, M, W, B, L, SPEC
from airframes import ROOT, TIERS
import json

FINISH = json.loads((ROOT / "finishes.json").read_text())
A = "Trim"
T = "Core"
TRIM = [
    "e7ab68",
    "9ca9b5",
    "b2c0c5",
    "a1e9ff",
    "b6a2ff",
    "ffed99",
    "ff974f",
    "ffe5ae",
    "45eaff",
    "a872fd",
    "fff1c9",
    "ffb647",
    "ccfeff",
    "ffcc5d",
]
CORE = [
    "ffe4a9",
    "ffc071",
    "f5eb73",
    "71f5ff",
    "ff75fe",
    "ff5627",
    "70e4ff",
    "b5ff54",
    "ffe44e",
    "ff39a7",
    "79ecff",
    "c2fbff",
    "c797ff",
    "58f9fc",
]
sides = (-1, 1)


def shard(k, c, x, y, z, X, Y, Z, w, h, peak=0.42):
    """Faceted, solid spear with an offset shoulder."""
    assert abs(Y - y) > 0.025
    k.profile(
        c,
        0,
        0,
        [
            (y, 0.025, 0.023, x, z),
            (y + (Y - y) * peak, w, h, x + (X - x) * peak, z + (Z - z) * peak),
            (Y, 0.022, 0.021, X, Z),
        ],
        6,
    )


def blade(k, c, x, y, z, X, Y, Z, w, h):
    k.profile(
        c,
        0,
        0,
        [
            (y, w * 0.56, h * 0.56, x, z),
            (y + (Y - y) * 0.34, w, h, x + (X - x) * 0.24, z + (Z - z) * 0.24),
            (Y, 0.026, 0.026, X, Z),
        ],
    )


def bead(k, c, x, y, z, r, axis="Y", n=10):
    k.profile(
        c,
        x,
        z,
        [
            (y - r, 0.22 * r),
            (y - 0.5 * r, 0.87 * r),
            (y, r),
            (y + 0.5 * r, 0.87 * r),
            (y + r, 0.22 * r),
        ],
        n,
        axis,
    )


def bus(k, q, z=-0.74):
    # The outer skin, motor length, exhaust layout and undercarriage vary with tier.
    k.mount()
    length = [
        0,
        0.58,
        0.94,
        1.34,
        1.23,
        1.67,
        1.13,
        1.42,
        1.29,
        0.89,
        1.57,
        1.61,
        1.43,
        1.55,
    ][q]
    w = [
        0,
        0.33,
        0.406,
        0.532,
        0.574,
        0.517,
        0.61,
        0.475,
        0.554,
        0.471,
        0.56,
        0.487,
        0.395,
        0.574,
    ][q]
    h = min(0.451, -z - 0.144)
    n = [0, 12, 0, 0, 10, 0, 8, 6, 0, 12, 8, 6, 10, 8][q]
    k.case(D, 0, -0.415, -0.41, 0.566, 0.294, 0.215)
    k.profile(
        D,
        0,
        z,
        [
            (-0.86, w * 0.67, h * 0.8),
            (-0.49, w, h),
            (0.46, w, h),
            (length, w * 0.64, h * 0.72),
        ],
        n,
    )
    k.profile(
        P,
        0,
        z,
        [
            (-0.67, w * 0.76, h * 0.92),
            (-0.364, w + 0.041, h + 0.032),
            (0.36 * length, w + 0.044, h + 0.032),
            (0.91 * length, w * 0.74, h * 0.84),
        ],
        n,
    )
    if q == 1:
        k.tube(M, 0, z, 0.388, 0.523, 0.366, 12)
        k.tube(G, 0, z, 0.53, 0.638, 0.12)
        return
    if q in (2, 4, 6, 9, 13):
        k.rim(A, 0, z, length + 0.03, length - 0.15, w * 0.73, 0.086, 10)
        k.tube(G, 0, z, length - 0.01, length + 0.052, w * 0.39, 10)
    else:
        for i in sides:
            k.case(B, i * 0.19, z, 0.59 * length, length + 0.05, 0.174, 0.198)
            k.case(G, i * 0.19, z, length + 0.01, length + 0.089, 0.104, 0.119)
    if q == 2:
        for i in sides:
            k.case(W, i * 0.416, z, -0.47, 0.31, 0.05, 0.11)
            for j in range(3):
                k.block(B, i * 0.47, j * 0.172 - 0.255, z, 0.045, 0.086, 0.16)
        return
    # Distinct jet families. No detached fins or orbiting decorations.
    for s in sides:
        if q == 3:  # twin swept interceptor strakes
            blade(k, W, s * 0.363, -0.566, z, s * 0.847, 1.59, z - 0.317, 0.203, 0.219)
            blade(
                k,
                P,
                s * 0.49,
                -0.37,
                z - 0.083,
                s * 0.881,
                1.34,
                z - 0.46,
                0.149,
                0.153,
            )
            shard(
                k,
                G,
                s * 0.553,
                -0.26,
                z - 0.071,
                s * 0.865,
                1.235,
                z - 0.391,
                0.112,
                0.057,
            )
        elif q == 4:  # drum cowl with vent vanes
            k.tube(B, 0.29, z, s * 0.364, s * 0.692, 0.422, 12, "X")
            for j, (c, r) in enumerate(
                [(M, 0.364), (P, 0.293), (G, 0.211), (B, 0.142)]
            ):
                k.tube(
                    c,
                    0.29,
                    z,
                    s * (0.659 + 0.045 * j),
                    s * (0.722 + 0.045 * j),
                    r,
                    12,
                    "X",
                )
            for j in range(3):
                blade(
                    k,
                    [P, A, D][j],
                    s * 0.34,
                    0.285,
                    z + 0.22 - 0.18 * j,
                    s * (0.681 + 0.092 * j),
                    1.37 + 0.20 * j,
                    z + 0.11 - 0.285 * j,
                    0.153,
                    0.104,
                )
        elif q == 5:  # broad delta tail and bronze cutline
            blade(
                k,
                W,
                s * 0.29,
                -0.545,
                z - 0.08,
                s * 0.909,
                1.99,
                z - 0.183,
                0.262,
                0.275,
            )
            blade(
                k,
                P,
                s * 0.421,
                -0.18,
                z - 0.24,
                s * 0.86,
                1.97,
                z - 0.334,
                0.226,
                0.173,
            )
            blade(
                k,
                B,
                s * 0.526,
                0.252,
                z - 0.14,
                s * 0.91,
                1.893,
                z - 0.211,
                0.166,
                0.089,
            )
            shard(
                k,
                A,
                s * 0.617,
                0.32,
                z - 0.166,
                s * 0.9,
                1.733,
                z - 0.232,
                0.124,
                0.038,
            )
        elif q == 6:  # plasma twin pods
            x = s * 0.581
            k.profile(
                B,
                x,
                z,
                [(-0.63, 0.133), (-0.18, 0.268), (0.762, 0.257), (1.54, 0.156)],
                10,
            )
            for j in range(3):
                k.tube(G, x, z, 0.30 * j, 0.30 * j + 0.102, 0.279, 10)
            blade(
                k,
                P,
                s * 0.639,
                -0.303,
                z - 0.04,
                s * 0.877,
                1.773,
                z - 0.58,
                0.196,
                0.181,
            )
            k.rim(M, x, z, 1.57, 1.311, 0.213, 0.063, 10)
            k.tube(T, x, z, 1.431, 1.595, 0.11, 10)
        elif q == 7:  # thorned jade crest
            for j in range(3):
                shard(
                    k,
                    [A, P, G][j],
                    s * 0.35,
                    -0.65 + 0.328 * j,
                    z - 0.142 * j,
                    s * (0.785 + 0.044 * j),
                    0.44 + 0.713 * j,
                    z - 0.27 * j,
                    0.195,
                    0.211,
                )
            shard(
                k, T, s * 0.355, 0.3, z - 0.261, s * 0.675, 1.66, z - 0.64, 0.141, 0.129
            )
        elif q == 8:  # prismatic fan
            for j, c in enumerate([A, P, G, T]):
                blade(
                    k,
                    c,
                    s * 0.345,
                    -0.65 + 0.31 * j,
                    z + 0.212 - j * 0.142,
                    s * (0.91 - 0.052 * j),
                    1.08 + j * 0.288,
                    z + 0.052 - 0.208 * j,
                    0.192,
                    0.113,
                )
        elif q == 9:  # black facet with a captive violet gravity lens
            k.tube(B, 0.106, z, s * 0.353, s * 0.771, 0.483, 10, "X")
            k.rim(A, 0.106, z, 0.813 * s, 0.711 * s, 0.489, 0.096, 8, "X")
            k.rim(G, 0.106, z, 0.835 * s, 0.741 * s, 0.346, 0.047, 12, "X")
            k.tube(T, 0.106, z, 0.744 * s, 0.854 * s, 0.136, 8, "X")
            for j in sides:
                shard(
                    k,
                    D,
                    s * 0.377,
                    -0.083,
                    z + 0.16 * j,
                    s * 0.89,
                    1.617,
                    z + 0.407 * j,
                    0.227,
                    0.162,
                )
        elif q == 10:  # gilded split feathers
            for j in range(4):
                x = s * (0.88 - 0.096 * j)
                zz = z + 0.165 - 0.193 * j
                blade(
                    k,
                    A,
                    s * 0.334,
                    -0.42 + 0.211 * j,
                    z + 0.129 - 0.117 * j,
                    x,
                    1.009 + 0.302 * j,
                    zz,
                    0.256,
                    0.139,
                )
                blade(
                    k,
                    W,
                    s * 0.45,
                    -0.365 + 0.211 * j,
                    z + 0.08 - 0.117 * j,
                    x + 0.039 * s,
                    1.003 + 0.302 * j,
                    zz - 0.034,
                    0.205,
                    0.097,
                )
            shard(
                k, T, s * 0.51, -0.412, z - 0.29, s * 0.583, 1.61, z - 0.624, 0.18, 0.11
            )
        elif q == 11:  # stellar array
            for j in range(3):
                x = s * (0.54 + 0.104 * j)
                zz = z + 0.189 - 0.242 * j
                k.profile(
                    [D, P, A][j],
                    x,
                    zz,
                    [
                        (-0.683 + j * 0.23, 0.078),
                        (0.178, 0.183),
                        (1.50 - 0.325 * j, 0.146),
                        (1.84 - 0.325 * j, 0.08),
                    ],
                    6,
                )
                k.tube(G, x, zz, 0.643 - 0.123 * j, 1.11 - 0.169 * j, 0.158, 6)
            shard(
                k,
                T,
                s * 0.291,
                -0.118,
                z - 0.247,
                s * 0.883,
                1.933,
                z - 0.53,
                0.192,
                0.139,
            )
        elif q == 12:  # spectral swept crescents
            for j, c in enumerate((P, W, G)):
                k.profile(
                    c,
                    0,
                    z,
                    [
                        (-0.88 + 0.229 * j, 0.046, 0.048, 0.29 * s, -0.146 * j),
                        (-0.1 + 0.23 * j, 0.175, 0.132, 0.529 * s, -0.175 * j),
                        (0.64, 0.109, 0.147, 0.74 * s, -0.194 * j),
                        (1.254, 0.088, 0.092, 0.79 * s, -0.188 * j),
                        (1.55 + j * 0.266, 0.026, 0.022, 0.431 * s, -0.29 * j),
                    ],
                    6,
                )
        elif q == 13:  # paired articulated crown
            for j in range(3):
                zz = z + 0.128 - 0.229 * j
                k.profile(
                    [A, B, W][j],
                    0,
                    zz,
                    [
                        (-0.73, 0.097, 0.074, s * 0.34, 0),
                        (0.16, 0.244, 0.173, s * 0.555, 0),
                        (0.917, 0.154, 0.128, s * 0.729, 0),
                        (1.902 - 0.29 * j, 0.03, 0.038, s * 0.877, -0.184),
                    ],
                )
                shard(
                    k,
                    [G, T, A][j],
                    s * 0.606,
                    -0.146,
                    zz,
                    s * 0.93,
                    1.239 - j * 0.22,
                    zz - 0.074,
                    0.128,
                    0.071,
                )
            shard(
                k,
                T,
                s * 0.389,
                0.024,
                z - 0.34,
                s * 0.617,
                1.893,
                z - 0.666,
                0.186,
                0.126,
            )
    # Keel catches the light on banking turns.
    shard(k, B, 0, -0.67, z - h + 0.04, 0, length + 0.046, z - h + 0.105, 0.313, 0.141)
    shard(k, G, 0, -0.486, z - h - 0.037, 0, length - 0.24, z - h + 0.011, 0.164, 0.087)


def bore(k, x, z, y, r, c=D, sides=12):
    k.profile(
        c,
        x,
        z,
        [
            (y + 0.033, r * 0.94),
            (y + 0.235, r * 1.04),
            (-0.67, r * 0.86),
            (-0.346, r * 1.11),
        ],
        sides,
    )
    k.rim(M, x, z, y, y + 0.182, r * 1.123, 0.24 * r, sides)
    k.tube(B, x, z, y + 0.014, y + 0.068, r * 0.774, sides)
    k.tube(G, x, z, y + 0.009, y + 0.041, r * 0.454, sides)


def slingshot(k):
    k.mount()
    k.case(P, 0, -0.55, -0.84, 0.668, 0.265, 0.321)
    for s in sides:
        blade(k, P, 0.11 * s, 0.14, -0.653, 0.611 * s, -2.3, -0.55, 0.176, 0.187)
        k.tube(A, 0.563 * s, -0.561, -2.139, -1.92, 0.133, 10)
        blade(k, B, 0.551 * s, -2.025, -0.55, 0, -0.848, -0.686, 0.066, 0.059)
    bead(k, M, 0, -0.889, -0.665, 0.227)
    for j in range(3):
        k.case(A, 0, -0.566, -0.186 + 0.234 * j, -0.093 + 0.234 * j, 0.281, 0.335)
    k.case(G, 0, -0.717, 0.443, 0.734, 0.164, 0.083)


def cannon(k, q):
    if not q:
        return slingshot(k)
    bus(k, q)
    z = -0.55
    if q == 1:
        bore(k, 0, z, -2.3, 0.164, M)
        k.tube(D, 0, z, -1.25, -0.41, 0.254, 12)
        k.tube(P, 0, z, -2.236, -2.041, 0.208, 10)
    elif q == 2:
        bore(k, 0, z, -2.3, 0.219)
        for j in range(5):
            k.tube(
                [M, D][j % 2], 0, z, -1.924 + 0.212 * j, -1.788 + 0.212 * j, 0.286, 10
            )
        k.case(D, 0, -1.17, -0.431, 0.25, 0.24, 0.286)
    elif q in (4, 8, 11):
        n = {4: 5, 8: 7, 11: 3}[q]
        k.tube(B, 0, -0.638, -2.15, -0.462, 0.221)
        for i in range(n):
            a = tau * i / n
            bore(
                k,
                0.296 * cos(a),
                -0.638 + 0.296 * sin(a),
                -2.3,
                0.118 if n > 5 else 0.155,
                [M, D, P][i % 3],
                8,
            )
        for j in range(2 if q == 4 else 3):
            k.rim(
                [P, A, G][j],
                0,
                -0.638,
                -2.09 + j * 0.392,
                -1.94 + j * 0.392,
                0.501,
                0.136,
                12,
            )
    elif q in (3, 6, 12):
        for s in sides:
            bore(k, 0.314 * s, z, -2.3, 0.221, P if q == 3 else M)
            k.case(D, s * 0.31, z, -1.323, -0.409, 0.281, 0.269)
            if q == 6:
                bore(k, 0.368 * s, -0.985, -1.879, 0.14, P)
                for j in range(3):
                    k.tube(
                        G, 0.316 * s, z, -1.91 + j * 0.181, -1.84 + j * 0.181, 0.237, 10
                    )
            if q == 12:
                shard(
                    k,
                    G,
                    s * 0.38,
                    -0.16,
                    -0.478,
                    s * 0.816,
                    -2.27,
                    -1.074,
                    0.271,
                    0.161,
                )
    elif q == 5:
        for i in sides:
            k.case(M, 0.271 * i, z, -2.296, -0.395, 0.134, 0.234)
            k.case(B, 0.29 * i, z, -2.261, -0.775, 0.164, 0.154)
            k.case(G, 0.446 * i, z, -2.12, -0.507, 0.04, 0.055)
        k.case(T, 0, z, -2.199, -0.473, 0.114, 0.117)
    else:
        bore(k, 0, z, -2.30, 0.284, B, 8)
        for j in range({7: 3, 9: 2, 10: 4, 13: 5}[q]):
            a = tau * j / {7: 3, 9: 2, 10: 4, 13: 5}[q] + 0.36
            x = cos(a)
            h = sin(a)
            shard(
                k,
                [P, A, W][j % 3],
                x * 0.21,
                -0.37,
                z + h * 0.22,
                x * 0.527,
                -2.26 + 0.2 * (j % 2),
                -0.78 + h * 0.435,
                0.214,
                0.173,
            )
        for j in range(q % 3 + 1):
            k.tube(G, 0, z, -2.081 + j * 0.262, -2.014 + j * 0.262, 0.323, 10)
        if q == 13:
            k.rim(A, 0, -0.717, -1.68, -1.568, 0.535, 0.087, 10)


def missiles(k, q):
    bus(k, q)
    # Column heights shape each nose and its armored backplate independently.
    layouts = [
        (),
        (1, 1),
        (3,),
        (2, 2),
        (1, 3, 1),
        (2, 1, 2),
        (3, 3),
        (1, 2, 1),
        (2, 3, 2),
        (1, 1, 1),
        (3, 1, 3),
        (3, 3, 3),
        (2, 2, 2),
        (2, 3, 3, 2),
    ]
    cols = layouts[q]
    r = [
        0,
        0.261,
        0.183,
        0.245,
        0.201,
        0.207,
        0.19,
        0.231,
        0.187,
        0.246,
        0.186,
        0.17,
        0.182,
        0.163,
    ][q]
    extent = max(len(cols), max(cols))
    for j, n in enumerate(cols):
        x = (j - (len(cols) - 1) * 0.5) * 2.21 * r
        cy = -0.826 + ([0, 0.09, -0.092, 0.067][j] if q in (5, 8, 10, 12) else 0)
        a = -1.24 + 0.121 * abs(x) if q not in (7, 9, 12) else -1.02 - 0.39 * abs(x)
        if q == 1:
            k.tube(D, x, cy, -1.32, 0.481, 0.296, 12)
        else:
            k.case(D, x, cy, a, 0.282, r * 1.23, r * n * 1.087)
            k.case(P, x, cy, a + 0.182, -0.22, r * 1.265, r * n * 1.109)
            k.case(A, x, cy, a + 0.059, a + 0.173, r * 1.247, r * n * 1.109)
        for i in range(n):
            z = cy + (i - (n - 1) * 0.5) * 2.16 * r
            tip = -1.9 + 0.068 * ((i + j) % 2) if q > 3 else -1.9
            k.tube(B, x, z, a - 0.077, a + 0.121, r, 10)
            k.tube(W, x, z, tip + 0.291, a + 0.069, r * 0.706, 10)
            k.profile(
                G if q in (6, 9, 11, 13) else P,
                x,
                z,
                [(tip, 0.027), (tip + 0.174, r * 0.532), (tip + 0.331, r * 0.721)],
                6 if q >= 7 else 10,
            )
            k.tube(T if q >= 3 else A, x, z, tip + 0.29, tip + 0.372, r * 0.758, 10)
        if q in (5, 7, 10, 12, 13):
            blade(
                k,
                W,
                x,
                0.19,
                cy - r * n * 0.85,
                x * 1.164,
                -1.788,
                cy - r * n * 0.96,
                r * 0.68,
                0.108,
            )


def laser(k, q):
    bus(k, q, -0.64)
    z = -0.50
    if q == 1:
        k.tube(M, 0, z, -2.012, -0.338, 0.193)
        k.profile(P, 0, z, [(-2.51, 0.359), (-2.37, 0.37), (-1.72, 0.181)], 12)
        k.tube(G, 0, z, -2.598, -2.48, 0.303)
        return
    k.tube(G, 0, z, -2.439, -0.461, 0.14 if q < 6 else 0.201)
    k.profile(T, 0, z, [(-2.6, 0.035), (-2.426, 0.162), (-2.062, 0.137)], 8)
    if q in (2, 4, 9, 10, 13):
        for j in range({2: 3, 4: 5, 9: 2, 10: 3, 13: 6}[q]):
            v = -2.387 + j * (0.257 if q != 9 else 0.721)
            r = 0.246 + 0.049 * j if q != 9 else 0.488
            k.rim(
                [M, P, A][j % 3],
                0,
                -0.558,
                v,
                v + 0.142,
                r,
                r - 0.124,
                6 if q == 13 else 14,
            )
        if q == 9:
            bead(k, B, 0, -1.65, -0.629, 0.447)
    pairs = {
        2: 0,
        3: 1,
        4: 1,
        5: 2,
        6: 2,
        7: 3,
        8: 3,
        9: 1,
        10: 2,
        11: 3,
        12: 2,
        13: 3,
    }[q]
    for s in sides:
        for i in range(pairs):
            y = -2.561 + 0.332 * i + 0.078 * (q % 3)
            x = [
                0,
                0,
                0,
                0.329,
                0.557,
                0.691,
                0.42,
                0.711,
                0.501,
                0.754,
                0.607,
                0.478,
                0.682,
                0.79,
            ][q]
            h = -0.514 - 0.284 * i
            k.profile(
                [P, A, W][i],
                0,
                h,
                [
                    (y, 0.034, 0.037, (x - 0.1 * i) * s, 0),
                    (-1.384, 0.104, 0.152, (x + 0.075) * s, 0.079),
                    (-0.593, 0.167, 0.177, 0.45 * s, 0),
                    (0.178, 0.102, 0.136, 0.343 * s, 0.056),
                ],
            )
            if q >= 5:
                shard(
                    k,
                    [G, T, G][i],
                    s * 0.394,
                    -0.458,
                    h - 0.074,
                    s * x,
                    y + 0.223,
                    h - 0.093,
                    0.114,
                    0.077,
                )
        if q in (5, 10, 13):
            k.tube(A, s * 0.342, -0.611, -1.768, -0.511, 0.144, 8)
    if q in (6, 8, 11, 12):
        for i in range(q % 3 + 2):
            k.tube(W, 0, z, -1.84 + 0.263 * i, -1.761 + 0.263 * i, 0.27, 8)


def flak(k, q):
    bus(k, q, -0.788)
    n = [0, 10, 8, 12, 0, 6, 14, 6, 8, 10, 0, 6, 8, 12][q]
    if q in (3, 4, 8, 11):
        clusters = {
            3: [(0, -0.464), (0, -0.99)],
            4: [(-0.365, -0.69), (0, -1.067), (0.365, -0.69)],
            8: [(s * 0.291, -0.777 + t * 0.264) for s in sides for t in sides],
            11: [
                (0.389 * cos(i * tau / 5), -0.771 + 0.387 * sin(i * tau / 5))
                for i in range(5)
            ],
        }
        for j, (x, z) in enumerate(clusters[q]):
            r = 0.235 if q == 3 else 0.194
            bore(k, x, z, -2.10 + 0.112 * (j % 2), r, [M, D][j % 2], 8)
            k.tube(P, x, z, -1.795, -0.608, r * 1.218, 10)
        k.case(W, 0, -0.78, -1.067, -0.651, 0.701, 0.571)
        return
    r = [0, 0.284, 0.358, 0, 0, 0.463, 0.423, 0.389, 0, 0.536, 0.418, 0, 0.39, 0.501][q]
    k.profile(
        M,
        0,
        -0.72,
        [(-2.058, r * 0.93), (-1.672, r * 1.014), (-1.239, r * 0.784), (-0.42, r)],
        n,
    )
    k.rim(P, 0, -0.72, -2.1, -1.838, r * 1.158, r * 0.307, n or 8)
    k.tube(B, 0, -0.72, -2.091, -2.031, r * 0.826, 12)
    k.rim(G, 0, -0.72, -2.097, -2.05, r * 0.684, 0.059, 10)
    if q == 2:
        k.case(D, 0, -0.723, -1.77, -1.352, 0.644, 0.376)
    if q == 6:
        bead(k, G, 0, -1.447, -0.744, 0.438)
    for i in range({1: 0, 2: 0, 5: 3, 6: 4, 7: 5, 9: 2, 10: 6, 12: 3, 13: 8}[q]):
        a = tau * i / {5: 3, 6: 4, 7: 5, 9: 2, 10: 6, 12: 3, 13: 8}[q]
        x = cos(a)
        z = sin(a)
        blade(
            k,
            A if i % 2 else D,
            0.385 * x,
            -0.39,
            -0.785 + 0.351 * z,
            (r + 0.19) * x,
            -2.072,
            -0.752 + (r + 0.141) * z,
            0.203,
            0.151,
        )
    if q == 13:
        k.rim(A, 0, -0.755, -1.418, -1.272, 0.63, 0.11, 12)


def defense(k, q):
    # Swiveling housings, facet counts and shield shapes are tier dependent.
    k.mount()
    r = [
        0,
        0.402,
        0.461,
        0.523,
        0.602,
        0.548,
        0.566,
        0.613,
        0.637,
        0.624,
        0.58,
        0.536,
        0.506,
        0.604,
    ][q]
    n = [0, 12, 0, 14, 8, 6, 16, 6, 0, 10, 14, 6, 8, 12][q]
    k.tube(D, 0, 0, -0.644, -0.182, r * 0.863, 12, "Z")
    k.profile(
        P,
        0,
        0,
        [
            (-1.417, 0.242),
            (-1.306, r * 0.783),
            (-0.987, r),
            (-0.621, r),
            (-0.40, r * 0.844),
        ],
        n,
        "Z",
    )
    k.tube(M, 0, 0, -0.628, -0.483, r + 0.048, 12, "Z")
    k.tube(B, 0, 0, -1.067, -0.733, r + 0.016, 14, "Z")
    k.tube(G, 0, 0, -0.96, -0.866, r + 0.036, 14, "Z")
    k.tube(A, 0, 0, -1.455, -1.316, 0.271, 10, "Z")
    k.tube(T, 0, 0, -1.489, -1.393, 0.171, 10, "Z")
    if q == 1:
        k.case(M, 0, -0.864, -0.531, -0.287, 0.346, 0.208)
        k.case(G, 0, -0.864, -0.558, -0.429, 0.269, 0.079)
        return
    if q == 2:
        for i in sides:
            k.case(W, 0.237 * i, -0.885, -0.92, 0.441, 0.14, 0.181)
    if q in (3, 5, 8, 11, 13):
        for s in sides:
            for j in range(1 if q == 3 else 2):
                bore(
                    k,
                    s * (0.259 + 0.078 * j),
                    -0.752 - j * 0.294,
                    -1.61 - j * 0.151,
                    0.124,
                    M,
                    8,
                )
            k.case(D, 0.319 * s, -0.874, -1.011, -0.196, 0.192, 0.301)
    elif q >= 4:
        k.profile(
            D,
            0,
            -0.857,
            [(-1.203, 0.163, 0.119), (-0.566, 0.412, 0.308), (-0.24, 0.311, 0.133)],
        )
        k.tube(G, 0, -0.857, -1.243, -1.144, 0.098, 8)
    if q < 3:
        return
    num = [0, 0, 0, 1, 1, 2, 2, 3, 3, 1, 4, 3, 2, 4][q]
    for s in sides:
        for j in range(num):
            a = s * (0.516 + j * 0.056)
            y = [
                0,
                0,
                0,
                0.82,
                1.187,
                1.47,
                1.06,
                1.38,
                1.52,
                1.61,
                1.89,
                1.834,
                1.898,
                2.1,
            ][q] - 0.297 * j
            z = -0.373 - 0.291 * j
            h = 0.257 if num < 3 else 0.18
            k.profile(
                [W, P, A, D][j],
                0,
                z,
                [
                    (-0.687, 0.061, 0.071, a, 0.01),
                    (-0.271, 0.192, h, a, -0.077),
                    (0.322, 0.211, h, s * 0.682, 0),
                    (y, 0.033, 0.031, s * (0.887 - 0.152 * j), -0.229),
                ],
            )
            shard(
                k,
                G,
                s * 0.674,
                -0.416,
                z - 0.089,
                s * 0.861,
                y - 0.161,
                z - 0.174,
                0.134,
                0.082,
            )
        if q in (4, 6, 9, 12, 13):
            k.tube(D, -0.101, -0.9, s * 0.453, s * 0.747, 0.363, 10, "X")
            k.rim(A, -0.101, -0.9, s * 0.881, s * 0.652, 0.414, 0.082, 12, "X")
            k.tube(T, -0.101, -0.9, s * 0.739, s * 0.854, 0.203, 10, "X")
    if q in (5, 9, 10, 13):
        k.profile(
            P,
            0,
            -0.436,
            [(0.19, 0.262, 0.194), (0.795, 0.385, 0.24), (1.736, 0.144, 0.082)],
        )
        shard(k, A, 0, 0.484, -0.557, 0, 1.782, -0.644, 0.257, 0.117)


def drone(k, q):
    k.case(D, 0, -0.024, -0.578, 0.621, 0.267, 0.218)
    k.profile(
        P,
        0,
        0,
        [
            (-0.968, 0.133, 0.079),
            (-0.366, 0.344, 0.268),
            (0.386, 0.304, 0.242),
            (0.886, 0.162, 0.09),
        ],
    )
    k.case(B, 0, 0.026, -0.843, -0.487, 0.258, 0.139)
    k.case(G, 0, 0.017, -0.869, -0.744, 0.207, 0.079)
    k.tube(B, 0, -0.283, -0.278, -0.153, 0.144, 10, "Z")
    k.tube(T, 0, -0.283, -0.303, -0.261, 0.096, 10, "Z")

    def prop(x, y, r):
        # Diagonal arms reach each hub.
        k.profile(
            D,
            0,
            0,
            [(0.14 * y, 0.135, 0.086, x * 0.119, -0.051), (y, 0.119, 0.078, x, -0.036)],
        )
        k.rim(P, x, y, -0.132, 0.099, r, 0.084, 12, "Z")
        k.rim(G, x, y, 0.081, 0.132, r - 0.014, 0.045, 12, "Z")
        k.tube(B, x, y, -0.155, 0.121, 0.092, 10, "Z")
        for j in range(3):
            a = j * tau / 3 + 0.21
            k.block(
                M,
                x + cos(a) * r * 0.33,
                y + sin(a) * r * 0.33,
                0.039,
                r * 0.702,
                0.092,
                0.057,
                a,
            )

    for s in sides:
        if q in (1, 3, 6, 11):
            for t in sides:
                prop(
                    s * (0.611 if q == 1 else 0.813),
                    t * (0.446 if q == 1 else 0.66),
                    0.279 if q == 1 else 0.383,
                )
        if q in (2, 4, 9, 13):
            prop(0.732 * s, 0.074, 0.45 if q != 9 else 0.419)
        if q == 1:
            continue
        if q == 6:
            k.tube(B, 0.553 * s, -0.186, -0.741, 0.729, 0.19, 10)
            for i in range(4):
                k.tube(
                    G,
                    0.553 * s,
                    -0.186,
                    -0.484 + i * 0.257,
                    -0.393 + i * 0.257,
                    0.218,
                    10,
                )
            k.rim(A, 0.553 * s, -0.186, 0.891, 0.61, 0.224, 0.092, 10)
            k.tube(T, 0.553 * s, -0.186, 0.692, 0.871, 0.119, 10)
            blade(k, P, 0.261 * s, -0.324, -0.133, 0.964 * s, 1.022, -0.451, 0.27, 0.12)
        if q in (3, 4, 6, 11, 13):
            k.tube(M, 0.358 * s, -0.196, -0.956, 0.24, 0.093, 8)
            k.tube(G, 0.358 * s, -0.196, -1.028, -0.923, 0.077, 8)
        if q >= 3:
            blade(k, W, 0.197 * s, -0.416, 0.081, 0.531 * s, 1.14, 0.307, 0.118, 0.128)
            k.case(G, 0.133 * s, -0.041, 0.466, 0.887, 0.075, 0.103)
        if q in (2, 5, 7, 8, 9, 10, 11, 12, 13):
            n = {2: 1, 5: 1, 7: 3, 8: 3, 9: 1, 10: 4, 11: 2, 12: 2, 13: 4}[q]
            for j in range(n):
                y = {
                    2: 0.84,
                    5: 1.04,
                    7: 0.967,
                    8: 0.834,
                    9: 1.07,
                    10: 1.17,
                    11: 1.18,
                    12: 1.211,
                    13: 1.168,
                }[q] - 0.349 * j
                x = 1.177 - 0.141 * j
                z = 0.048 - 0.093 * j
                blade(
                    k,
                    [W, P, A, D][j],
                    0.13 * s,
                    -0.614 - 0.156 * j,
                    z,
                    x * s,
                    y,
                    z - 0.074,
                    0.312,
                    0.138,
                )
                shard(
                    k,
                    [G, A, T, G][j],
                    0.213 * s,
                    -0.55 - 0.176 * j,
                    z - 0.05,
                    x * s,
                    y - 0.055,
                    z - 0.115,
                    0.267,
                    0.086,
                )
        if q in (7, 8, 12, 13):
            shard(k, T, 0.219 * s, 0.15, 0.043, 0.66 * s, -1.227, -0.25, 0.148, 0.119)
        if q in (5, 7, 8, 10, 12):
            k.tube(B, 0.258 * s, -0.026, 0.061, 0.839, 0.164, 10)
            k.tube(G, 0.258 * s, -0.026, 0.815, 0.909, 0.115, 10)
    if q > 1:
        shard(k, B, 0, -0.851, 0.152, 0, 0.481, 0.153, 0.211, 0.173)
        shard(k, A, 0, -0.718, 0.24, 0, 0.349, 0.223, 0.126, 0.112)


def variant(name, q):
    k = Kit()
    if name in ("Drone", "FreeDrone"):
        if name == "Drone":
            k.prefix = "Rack_"
            k.mount()
            k.case(D, 0, -0.363, -0.617, 0.645, 0.321, 0.176)
            k.case(P, 0, -0.524, -0.408, 0.469, 0.358, 0.105)
            k.case(W, 0, -0.572, -0.323, 0.405, 0.252, 0.098)
            k.case(G, 0, -0.342, 0.622, 0.682, 0.208, 0.073)
            k.prefix = "Flyer_"
            k.shift = -0.9
        drone(k, q)
    else:
        dict(
            Autocannon=cannon,
            Missiles=missiles,
            Laser=laser,
            Flak=flak,
            PointDefense=defense,
        )[name](k, q)
    # Reserve the upper mounting shoe and keep the fleet envelope.
    for tag, (vs, fs) in k.parts.items():
        for i, (x, y, z) in enumerate(vs):
            if name not in ("Drone", "FreeDrone"):
                if y > 0.8:
                    y = 0.8 + (y - 0.8) * (0.78 if name == "Laser" else 0.96)
                if z < -1.27:
                    z = -1.27 + (z + 1.27) * 0.70
                if abs(x) > 0.741:
                    x = (0.741 + 0.78 * (abs(x) - 0.741)) * (1 if x > 0 else -1)
            vs[i] = (x, y, z)
    tier = TIERS[q - 1] if q else "Wooden"
    key = name + "_" + tier
    color = FINISH[("Drone" if name == "FreeDrone" else name) + "_" + tier]["tint"]
    style = {P: color or "a06e3e", G: color or "5a3c22", A: TRIM[q], T: CORE[q]}
    if not q:
        style.update({B: "48291f", D: "865331", M: "b08869"})
    if q == 9:
        style.update({D: "281641", W: "695492", B: "110d21"})
    if q == 13:
        style.update({D: "222141", W: "dddff7"})
    return k.make(key, style)
