"""Shared transforms of the moving landmark kits and the Cinder Rift vent trajectory."""

from math import sin

import numpy as np
from mathutils import Matrix


def animate(n, mat, t):
    m = mat.copy()
    x, y, _z = m[:3, 3]
    if "Sails" in n:
        m = m @ np.array(Matrix.Rotation(t * 0.59, 4, "Y"), "f")
    elif "Engine" in n or "Carriage" in n:
        m[0, 3] += t * 19 - 120
    elif "Aerostat" in n or "Balloon" in n:
        m[0, 3] += 76 * sin(t * 0.39 + y * 0.013)
        m[2, 3] += 29 * sin(t * 0.81 + x * 0.015)
        m = m @ np.array(Matrix.Rotation(0.08 * sin(t * 1.6 + x), 4, "Y"), "f")
    elif "Cirrus" in n or "Cloud" in n:
        m[0, 3] += t * 11
    elif "Dhow" in n or "Boat" in n:
        m[1, 3] += 12 * t - 33
        m[0, 3] += 11 * sin(t * 0.7)
        m[2, 3] += 1.4 * sin(t * 2.7 + y)
        m = m @ np.array(Matrix.Rotation(0.074 * sin(t * 2.2 + x), 4, "Y"), "f")
    elif "Lantern" in n:
        m[2, 3] += 29 * sin(x + 0.6 * t) + 7 * t - 14
        m[0, 3] += 30 * sin(t * 0.61 + y)
        m = m @ np.array(Matrix.Rotation(0.16 * sin(t * 1.7 + x), 4, "Y"), "f")
    return m


def missile(u):
    u = np.asarray(u)
    return np.stack(
        [-551.485 + 551.485 * u, 969.0 - 409.0 * u, 415.1 + 495.0 * u - 790.1 * u * u],
        axis=-1,
    )
