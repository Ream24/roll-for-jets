"""Windmill Vale mill split into an anchored body and rotating sails at the real hub."""

from math import cos, sin, tau

from landmarks import gold, red, teal, white, wood
from solids import Kit


def millbase():
    m = Kit()
    m.tower(
        0,
        0,
        0,
        12,
        [
            (-4, 39),
            (10, 39),
            (12, 36),
            (105, 24),
            (109, 32),
            (118, 32),
            (145, 5),
            (149, 2),
        ],
        ["a17c60", "a17c60", white, wood, red, red, gold],
    )
    for j in range(14):
        a = j * tau / 14
        m.box(cos(a) * 32, sin(a) * 32, 46, 3, 3, 14, wood)
        m.box(cos(a) * 31, sin(a) * 31, 57, 3, 16, 2, wood, a)
    m.tower(0, 0, 44, 14, [(0, 36), (4, 36)], wood)
    for s in (-1, 1):
        m.box(s * 29, 0, 23, 10, 12, 15, teal)
    m.box(0, -34, 0, 19, 6, 27, wood)
    return m


def sails():
    m = Kit()
    for j in range(4):
        a = tau * j / 4 + 0.63

        def p(r, w, a=a):
            return (cos(a) * r - sin(a) * w, 0, sin(a) * r + cos(a) * w)

        m.beam(p(0, 0), p(76, 0), 4, 4, wood)
        m.beam(p(21, 8), p(73, 8), 3, 14, white)
        for t in range(20, 77, 11):
            m.beam(p(t, -2), p(t, 17), 4, 2, wood)
        m.beam(p(19, 16), p(76, 16), 4, 2, wood)
    m.beam((0, -9, 0), (0, 21, 0), 18, 18, gold, 10)
    return m
