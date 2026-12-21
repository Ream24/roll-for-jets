"""Lagoon review: positive forward axis is the dolphin's beak. Pose each axial section in the vertical plane of its leap."""

from math import cos, pi, sin, tau

import numpy as np
from solids import Kit

# start X, forward distance, heading, time the chest clears the surface, air time, range, rise, scale
JUMPS = [
    (-123, 493, 0.23, 0.49, 1.61, 93, 48, 0.84),
    (-52, 555, 0.31, 0.89, 1.74, 104, 53, 0.86),
    (-128, 626, 0.17, 1.31, 1.67, 91, 44, 0.74),
    (116, 1128, 2.91, 3.98, 1.64, 94, 47, 0.87),
    (54, 1186, 2.79, 4.36, 1.70, 105, 53, 0.82),
    (132, 1241, 2.96, 4.76, 1.65, 95, 47, 0.80),
]


def dolphin():
    m = Kit(34)
    # Continuous torso, melon, and tapered snout.
    sections = [
        (-24, 0.67, 0.59, 0),
        (-21, 0.96, 1.31, 0),
        (-16, 1.46, 2.31, 0.1),
        (-12, 2.20, 3.09, 0.22),
        (-7, 3.63, 4.32, 0.32),
        (-2, 4.91, 5.25, 0.25),
        (3, 5.46, 5.64, 0.15),
        (7, 5.19, 5.21, 0),
        (11, 4.42, 4.61, 0.12),
        (13.5, 3.68, 3.72, 0.23),
        (15.2, 2.79, 2.46, 0.05),
        (16.2, 2.34, 1.23, -0.88),
        (19.8, 1.81, 0.95, -0.84),
        (22, 1.31, 0.71, -0.68),
        (22.55, 0.65, 0.38, -0.6),
    ]
    m.shell(
        [
            [(x, w * cos(tau * j / 16), z + h * sin(tau * j / 16)) for j in range(16)]
            for x, w, h, z in sections
        ],
        "3588a8",
    )
    for j, f in enumerate(m.f):
        h = (j - 14) // 2 % 16
        if j < 14 or j >= len(m.f) - 14:
            continue
        m.m[j] = [
            "4299b1",
            "377ea4",
            "2c6e96",
            "2c6e96",
            "2c6e96",
            "2c6e96",
            "377ea4",
            "4299b1",
            "66b8c2",
            "c8f3f1",
            "dff8ef",
            "f1fff0",
            "f1fff0",
            "dff8ef",
            "c8f3f1",
            "66b8c2",
        ][h]

    def fin(vals, sign, c):
        m.shell(
            [
                [
                    (x + r * cos(a), sign * y, z + w * sin(a))
                    for a in [j * tau / 8 for j in range(8)]
                ]
                for x, y, z, r, w in vals
            ],
            c,
        )

    for s in (-1, 1):
        fin(
            [
                (-21.7, 0, 0, 2.4, 0.74),
                (-22, 3, 0.32, 3.5, 0.89),
                (-23.1, 7, 0.6, 2.81, 0.7),
                (-25, 10, 1.12, 1.46, 0.46),
                (-27.3, 12, 1.8, 0.29, 0.16),
            ],
            s,
            "317b9e",
        )
        fin(
            [
                (6, 3, -1.7, 3.02, 1.24),
                (4, 6, -3.3, 2.95, 1.0),
                (0.6, 9, -4.7, 2.28, 0.8),
                (-4, 11, -5.7, 1.46, 0.56),
                (-6, 11.6, -5.9, 0.26, 0.23),
            ],
            s,
            "2e789e",
        )
        m.stone(12.1, 4.04 * s, 0.15, 0.86, 0.54, 0.88, "10243b", 9)
        m.stone(12.45, 4.49 * s, 0.43, 0.24, 0.14, 0.23, "efffff", 7)
        m.beam(
            (13.9, 3.38 * s, -1.14), (16.5, 2.27 * s, -1.22), 0.24, 0.24, "1d4d69", 6
        )
        m.beam(
            (16.5, 2.27 * s, -1.22), (21.89, 1.29 * s, -0.86), 0.19, 0.18, "1d4d69", 6
        )
    m.shell(
        [
            [(x + w * cos(j * tau / 8), h * sin(j * tau / 8), z) for j in range(8)]
            for z, x, w, h in [
                (3.0, -4, 6.1, 1.63),
                (6.0, -4.1, 4.44, 1.31),
                (9.0, -4.7, 2.28, 1.02),
                (11.0, -6.0, 1.43, 0.68),
                (13.0, -9.0, 0.42, 0.27),
            ]
        ],
        "2e7091",
    )
    return m


def pose(points, j, t):
    # Arc-length based bending keeps the flukes behind the chest and the dorsal fin on top.
    x, y, a, start, duration, span, height, scale = JUMPS[j]
    q = (t - start) / duration
    u, v, w = (points * scale).T
    slope = 4 * height * (1 - 2 * q) / span
    pitch = np.arctan(slope)
    curvature = -(8 * height / span**2) / (1 + slope**2) ** 1.5
    k = 0.57 * curvature
    turn = k * u
    tilt = pitch + turn
    s = u * np.sinc(turn / (2 * pi))
    # Dolphins flex the flukes vertically. Fade out the launch kick in free flight.
    w = w + np.clip((-u / scale - 12) / 14, 0, 1) ** 2 * (
        1.35 * sin(12 * t + j) + 1.2 * cos(pi * q)
    )
    forward = q * span + s * np.cos(pitch + turn * 0.5) - w * np.sin(tilt)
    z = 4 * height * q * (1 - q) + s * np.sin(pitch + turn * 0.5) + w * np.cos(tilt)
    return np.column_stack(
        (x + forward * cos(a) - v * sin(a), y + forward * sin(a) + v * cos(a), z)
    )


def contact(j, landing):
    # Use the actual nose and water plane to trigger and position each splash.
    _x, _y, _a, start, dur, *_ = JUMPS[j]
    lo = start + (dur * 0.5 if landing else -0.4)
    hi = start + (dur + 0.38 if landing else dur * 0.5)
    for _ in range(23):
        mid = (lo + hi) * 0.5
        p = pose(np.array([[22.55, 0, -0.6]]), j, mid)[0]
        if (p[2] > 0) == landing:
            lo = mid
        else:
            hi = mid
    return mid, p[0], p[1]


CONTACTS = [(j, k, *contact(j, k)) for j in range(len(JUMPS)) for k in (False, True)]
