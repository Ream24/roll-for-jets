"""Short flight and combat effects. Coordinates are centered, with +Y up."""

from math import pi, tau

import numpy as np
from numpy import cos, exp, sin


def glow(d):
    return exp(-d * d) + 0.18 * exp(-0.13 * d * d)


def sat(x):
    return np.clip(x, 0, 1)


def rays(r, a, number, angle, length, width):
    # Work in the closest sector, varying the length of adjacent pointed shards.
    k = np.rint((a - angle) * number / tau)
    phi = a - angle - k * tau / number
    extent = length * (0.78 + 0.22 * cos(k * 8.15))
    return glow(phi * r / width) * sat((extent - r) / (0.43 * length))


def hit(x, y, r, a, t):
    p = 1 - (1 - t) ** 3
    core = 2.3 * exp(-34 * r * r) * exp(-t * 11)
    sparks = 0
    for i in range(13):
        b = tau * i / 13 + 0.16 * sin(4 * i)
        d = (0.065 + 0.75 * p) * (0.78 + 0.21 * cos(i * 27))
        u = x * cos(b) + y * sin(b) - d
        v = y * cos(b) - x * sin(b)
        sparks += glow(abs(u) / (0.021 + 0.18 * (1 - t)) + abs(v) / (0.01 + 0.026 * (1 - t)))
    return (core + 2.4 * sparks + glow((r - 0.4 * p) / 0.015) * (1 - p)) * sat((1 - t) * 1.8)


def muzzle(x, y, r, a, t):
    phase = tau * t
    # Four distinct ignitions per sheet, separated by 0.1 s at 40 fps.
    flash = 0.5 + 0.5 * cos(4 * phase)
    front = rays(r, a, 7, 0.2 + 0.17 * sin(phase) + 0.07 * cos(phase), 0.54 + 0.34 * flash, 0.046)
    spikes = rays(r, a, 13, 0.44 - 0.12 * sin(phase), 0.37 + 0.27 * flash, 0.015)
    return (front * 1.72 + spikes + 2.55 * glow(r / (0.143 + 0.095 * flash))) * (0.14 + 0.96 * flash)


def cloud(x, y, radius, phase):
    # Nested scallops break up the expanding edge of each billow.
    a = np.arctan2(y, x)
    rr = np.hypot(x, y) / radius
    edge = rr + 0.096 * cos(5 * a + phase) + 0.046 * sin(8 * a - phase) + 0.037 * cos(13 * a + phase)
    return sat((1 - edge) * 5) * (
        0.76 + 0.22 * sin(phase + 9 * x - 8 * y) + 0.18 * cos(17 * x + 12 * y)
    ) + 0.25 * glow((edge - 0.87) / 0.077)


def explosion(x, y, r, a, t):
    # The fireball overtakes the initial flash, then the smoke crown lifts away.
    p = 1 - exp(-6 * t)
    flash = (1.87 * glow(r / 0.39) + rays(r, a, 14, 0.32, 0.82, 0.057)) * exp(-12 * t)
    shock = glow((r - 0.81 * p) / (0.035 - 0.021 * t)) * sat(1 - 2 * t)
    soot = 0
    for i in range(6):
        b = tau * i / 6
        u = x - 0.31 * p * cos(b)
        v = y - 0.27 * p * sin(b) - 0.29 * t * t
        soot += cloud(u, v, 0.07 + 0.22 * p + 0.088 * t, 3 * t + i)
    flame = cloud(x, y - 0.07 * p, 0.09 + 0.4 * p, t * 5)
    fragments = 0
    for i in range(11):
        b = tau * i / 11 + 0.22
        d = (0.12 + 0.72 * p) * (0.93 + 0.061 * sin(i * 31))
        u = x * cos(b) + (y + 0.24 * t * t) * sin(b) - d
        v = (y + 0.24 * t * t) * cos(b) - x * sin(b)
        fragments += glow(abs(u) / (0.15 - 0.097 * t) + abs(v) / 0.024)
    return (
        flash
        + shock
        + 2.35 * flame * sat(1 - t * 1.86)
        + soot * (0.3 + 0.41 * p)
        + 1.62 * fragments * sat(1 - t * 1.29)
    ) * sat(2.1 * (1 - t))


def smoke(x, y, r, a, t):
    # A heavy low dust skirt separates from the rising, wind-drifted smoke.
    p = 1 - exp(-4.3 * t)
    alpha = 0
    for i in range(5):
        cx = (i - 2) * 0.307 * p
        cy = -0.48 + 0.134 * p + 0.053 * sin(13 * i)
        alpha += cloud(x - cx, y - cy, 0.065 + 0.146 * p, i + 2 * t) * 0.46 * sat(1.6 - 2 * t)
    for i in range(6):
        q = (i + 1) / 6
        age = t * (0.43 + 0.57 * q)
        cx = 0.12 * sin(i * 4.32) * p + 0.28 * age * age
        cy = -0.413 + 1.07 * age
        alpha += cloud(x - cx, y - cy, 0.108 + 0.14 * q * p + 0.097 * p, i + tau * age) * 0.51
    return alpha * (0.25 + 0.75 * p) * sat(2.44 * (1 - t))


def coins(x, y, r, a, t):
    # Coin faces turn edge-on during ballistic arcs. Rims, inset disks and glints
    # are all in the alpha channel, so this stays a single tinted particle.
    alpha = 0
    for i in range(9):
        q = i / 8
        u = x - (q - 0.5) * 1.52 * (1 - (1 - t) ** 2)
        v = y + 0.39 - (3.34 + 0.82 * cos(2.59 * i)) * t + 3.99 * t * t
        angle = sin(9 * i) * (0.3 + 0.81 * t)
        spin = 0.18 + 0.82 * abs(cos(3.2 * pi * t + i * 0.91))
        xx = (u * cos(angle) + v * sin(angle)) / spin
        yy = v * cos(angle) - u * sin(angle)
        d = np.hypot(xx, yy) / (0.092 + 0.019 * sin(i * 8))
        face = 1.6 * glow((d - 0.85) / 0.114) + sat((0.73 - d) * 14) * (0.4 + 0.56 * sat(yy * 15 + 0.54))
        face += 0.68 * glow((abs(xx) * 36 + abs(yy) * 24 - 1) * 4) * spin
        alpha = np.maximum(alpha, face)
    for i in range(7):
        b = tau * i / 7
        u = abs(x - 0.71 * cos(b) * sin(t * pi))
        v = abs(y - 0.63 * sin(b) * sin(t * pi))
        alpha += 1.36 * glow((u + v + 85 * u * v) / (0.018 + 0.072 * sin(8 * t + i) ** 2))
    return alpha * sat((1 - t) * 4)


def steam(x, y, r, a, t):
    p = 1 - exp(-5 * t)
    alpha = 0
    for side in (-1, 1):
        for i in range(5):
            q = (i + 1) / 5
            cx = side * (0.04 + (0.68 - 0.28 * q) * p)
            cy = -0.49 + q * (0.42 * p + 0.59 * t)
            alpha += cloud(x - cx, y - cy, 0.05 + 0.119 * p + 0.11 * q * t, i + 4 * t) * 0.45
        alpha += 0.71 * glow((x - side * 0.29 * p) / 0.039) * glow((y + 0.22) / 0.36) * sat(1 - 2 * t)
    alpha += 0.38 * glow((y + 0.47) / 0.138) * glow(x / (0.22 + 0.61 * p))
    return alpha * sat(2.36 * (1 - t))


def speed(x, y, r, a, t):
    # Distribute spokes around a clear center. Stagger travel, length and phase.
    k = np.rint((a % tau) * 68 / tau)
    b = k * tau / 68
    k = k % 68
    q = (t + k * 0.61803) % 1
    d = 0.49 + 0.88 * q
    width = 0.0035 + 0.0031 * (0.5 + 0.5 * cos(71 * k))
    length = 0.083 + 0.21 * (0.5 + 0.5 * sin(37 * k))
    cross = abs((a % tau) - b) * r / width
    beam = glow(cross + abs(r - d) / length)
    return 1.64 * beam * sin(q * pi) ** 0.69 * sat((r - 0.43) * 5)
