"""A conductor crosses each wing twice. A second circuit links both tips through the tail."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from forge import Kit, ROOT, VFX, TIERS, landmarks, reference, plane, save, vec, np, tau, sin, cos
from build import write_palette
from fx_palette import ACCENTS

ANCHORS = ("WingtipLeft", "RootLeft", "Tail", "Keel", "RootRight", "WingtipRight")


def curve(p, steps=4):
    p = np.asarray(p, dtype=float)
    q = np.vstack((p[0], p, p[-1]))
    out = []
    for a, b, c, d in zip(q, q[1:], q[2:], q[3:]):
        for t in np.arange(steps) / steps:
            out.append(
                0.5
                * (
                    2 * b
                    + (-a + c) * t
                    + (2 * a - 5 * b + 4 * c - d) * t * t
                    + (-a + 3 * b - 3 * c + d) * t**3
                )
            )
    return [*out, p[-1]]


def build(t, i):
    refs = landmarks(reference(plane(t)))
    m = Kit("Aura", refs)
    core, lit, glass = "Flux" + t, "Spark" + t, "Veil" + t
    low, high = [list(bytes.fromhex(c)) for c in ACCENTS[t]]
    r = 0.102 + i * 0.009

    def artery(points, w=r, smooth=True):
        p = curve(points) if smooth else points
        m.tube(core, p, w, 7)
        m.tube(glass, p, w * 1.72, 7)

    tail = refs["Tail"]
    keel = refs["Keel"]
    artery([tail, (0, 0.06, 4.14), keel], r)
    halves = []
    for sign, side in [(-1, "Left"), (1, "Right")]:
        tip = refs["Wingtip" + side]
        root = refs["Root" + side]
        x, y, z = tip
        span = abs(x)

        def pt(u, v, d):
            return [x + sign * u, y + v, z + d]

        # Pinches at the root and tip keep the wrap tied to the airfoil.
        lowpt = [sign * 2.35, -1.03, 0]
        highpt = [sign * 2.35, 0.93, 0]
        over = [
            root,
            highpt,
            [sign * span * 0.57, y * 0.57 + 1.05 + i * 0.13, z * 0.53 - 1.42],
            pt(-1.3, 1.02 + i * 0.09, -1.05),
            tip,
        ]
        under = [
            tip,
            pt(-0.85, -0.75 - i * 0.1, 0.71),
            [sign * span * 0.61, y * 0.53 - 1.15 - i * 0.12, z * 0.4 + 1.3],
            lowpt,
            root,
        ]
        artery(over)
        artery(under)
        artery([lowpt, [sign * 1.6, -0.92, 2.52], keel])
        route = curve(
            [
                tip,
                pt(-0.35, 0.68 + i * 0.14, 1.88),
                [sign * span * 0.63, 1.05 + i * 0.23, 3.8 + i * 0.23],
                [sign * 2.09, 1.42 + i * 0.08, tail[2] + 0.62],
                tail,
            ],
            5,
        )
        halves.append(route)
        # Faceted wave keys pivot exactly on the upper cable.
        for j in range(1, 4):
            p = over[j]
            key = lit + f"{(0 if sign < 0 else 3) + j:02}"
            reach = 0.52 + 0.11 * i + 0.22 * j
            end = [p[0] + sign * reach * 0.52, p[1] + reach * (0.45 if i < 4 else 0.9), p[2] + reach]
            m.gem(key, p, end, 0.16 + 0.017 * i, 6)
            m.track(
                "rock", key, pivot=vec(p), axis=[1, 0, 0], speed=3.6, amplitude=0.25, phase=sign * j * 0.78
            )
        if i == 1:
            m.gem(core, tip, pt(0.96, 1.1, 2.51), 0.45)
            m.gem(lit, tip, pt(1, 1.22, 2.63), 0.19)
        elif i == 2:
            for j in range(2):
                m.tube(
                    lit,
                    [
                        tip,
                        pt(0.7 + j, 0.81, j + 1),
                        pt(0.22 + j, 0.34, 1.88 + j),
                        pt(1.46 + j, 1.47, 3.9 + j),
                    ],
                    0.15,
                    5,
                )
        elif i == 3:
            for j in range(3):
                m.gem(glass, tip, pt(1.13 + 0.7 * j, 3.6 - j * 1.32, 2 + j), 0.71)
                m.gem(lit, tip, pt(1.13 + 0.7 * j, 3.6 - j * 1.32, 2 + j), 0.25)
        elif i == 4:
            for j in range(5):
                m.gem(core, tip, pt(2.4 * sin(0.62 * j), 3.7 * cos(0.62 * j), 1.2 + j * 0.64), 0.33)
                m.gem(lit, tip, pt(2.5 * sin(0.62 * j), 3.9 * cos(0.62 * j), 1.3 + j * 0.64), 0.14)
        elif i == 5:
            for j in range(3):
                p = pt(0.65 + 1.26 * j, 4.5 - 2 * j, 5.1 + j * 0.82)
                m.gem(core, tip, p, 0.68)
                m.tube(lit, [tip, pt(0.34 + 0.68 * j, 3.04 - 1.1 * j, 0.99), p], 0.17)
        elif i == 6:
            vine = curve([tip, pt(1.8, 2, 1.2), pt(0.3, 4.32, 3.6), pt(-2.2, 3.07, 5.5), route[10]])
            artery(vine, 0.23, False)
            for j in range(1, 8):
                p = vine[2 * j]
                m.gem(lit, p, p + np.array([sign * (-1) ** j, 1.52, 1.4]), 0.46)
        elif i == 7:
            for j, col in enumerate(("Scarlet", "Signal", "Lemon", "Mint", "Sky", "Violet", "Fuchsia")):
                m.tube(
                    "Band" + col,
                    curve(
                        [
                            tip,
                            pt(2.7 - 0.41 * j, -1 + j * 0.81, 2.4),
                            pt(1.74 - 0.46 * j, 0.75 + j * 0.88, 5.5),
                            route[10],
                        ]
                    ),
                    0.18,
                )
        elif i == 8:
            p = pt(0.4, 2.58, 2.55)
            m.disk("Void", *p, 1.75, 1.71, 12, 1.46)
            m.torus(lit, p, 1.86, 0.24)
            for j in range(5):
                a = tau * j / 5
                m.tube(
                    core,
                    [
                        tip,
                        pt(0.9 * sin(a), 1.5, 1.67),
                        pt(0.4 + 1.85 * cos(a), 2.58 + 1.85 * sin(a), 2.55),
                        pt(0.4 + 3.16 * cos(a + 0.47), 2.58 + 3.16 * sin(a + 0.47), 4.3),
                    ],
                    0.22,
                    5,
                )
        elif i == 9:
            for j in range(7):
                p = route[j + 2]
                m.gem(
                    core, p, p + np.array([sign * (0.54 + j * 0.43), 6.2 - j * 0.54, 2.7 + j * 0.39]), 0.53
                )
                m.gem(
                    lit, p, p + np.array([sign * (0.61 + j * 0.43), 6.4 - j * 0.54, 2.55 + j * 0.39]), 0.25
                )
        elif i == 10:
            stars = [
                tip,
                pt(2.42, 3.7, 0.3),
                pt(-1.1, 6.52, 1.8),
                pt(-5.4, 4.6, 4.4),
                pt(-2.1, 1.8, 5.1),
                route[9],
            ]
            m.tube(lit, stars, 0.128)
            for j, p in enumerate(stars[1:-1]):
                for k in range(6):
                    a = tau * k / 6
                    m.gem(lit, p, np.array(p) + [cos(a) * 1.13, sin(a) * 1.13, 0.53], 0.285)
            m.tube(core, curve([tip, pt(3.21, 3.77, 2.55), stars[2], pt(-4.22, 6, 6), route[12]]), 0.26)
        elif i == 11:
            for j in range(8):
                p = route[j + 1]
                end = p + np.array([sign * (4.4 - j * 0.96), 7.88 - j * 0.68, 2.76 + j * 0.53])
                m.gem(glass, p, end, 0.91, 6)
                m.gem(lit, p, end, 0.29)
                m.tube(core, curve([p, p + [sign * 1.18, 2, 0], end]), 0.135)
        elif i == 12:
            # Two lobes cross at different elevations, passing over the windshield and below the keel.
            lobe = curve(
                [
                    [0, 4.35, 7.9],
                    [sign * 3.7, 5.48, 2.1],
                    [sign * 8.6, 7.97, -1.82],
                    pt(1.9, 5.2, 4.9),
                    pt(4.6, 1.2, 1.9),
                    tip,
                    pt(-2.8, -4.99, -1.82),
                    [sign * 7.11, -5.7, 1.12],
                    [sign * 3.7, -3.6, -1.9],
                    [0, -2.62, -4.75],
                ],
                7,
            )
            artery(lobe, 0.395, False)
            for j in range(2):
                cable = [
                    p
                    + np.array(
                        [
                            0.63 * cos(k * 0.54 + 3.14 * j),
                            0.65 * sin(k * 0.54 + 3.14 * j),
                            0.56 * cos(k * 0.54 + 3.14 * j),
                        ]
                    )
                    * sin(k * tau / 14)
                    for k, p in enumerate(lobe)
                ]
                m.tube(lit if j else "BandViolet", cable, 0.167, 6)
            for j in range(5):
                m.gem(lit, lobe[19 + j * 2], lobe[19 + j * 2] + [sign * 2.38, 4.7 - j * 0.81, 1.2], 0.54)
    if i == 9:
        p = (0, 5.36, tail[2])
        m.torus(lit, p, 2.77, 0.25, 32)
        for j in range(12):
            a = tau * j / 12
            m.gem(
                core,
                [2.71 * cos(a), 5.36 + 2.71 * sin(a), p[2]],
                [3.82 * cos(a), 5.36 + 3.82 * sin(a), p[2] + 0.42],
                0.24,
            )
        for s in (-1, 1):
            artery([tail, [s * 0.94, 1.4, p[2]], [s * 1.3, 2.96, p[2]]])
    if i == 12:
        artery([keel, [0, -2.62, 3], [0, -3.3, -1.2], [0, -2.62, -4.75]], 0.24)
        artery([[-3.7, 5.48, 2.1], [0, 4.56, -1.95], [3.7, 5.48, 2.1]], 0.245)
    route = halves[0] + halves[1][-2::-1]
    m.tube(glass, route, r * 1.83)
    for j in range(10):
        m.tube(f"{core}{j + 1:02}", route[j * 4 : j * 4 + 5], r * 1.27)
    m.track("chase", core, True, colors=[[max(15, c // 3) for c in low], high], speed=6 + i * 0.5, tail=3)
    m.track("pulse", lit, True, colors=[high, [255] * 3], speed=4)
    for j, key in enumerate(m.parts):
        if key[-1].isdigit():
            continue
        if key == glass:
            m.track("fade", key, values=[0.5, 0.72, 0.56], speed=1.2)
        elif key == "Void":
            m.track("pulse", key, colors=[[8, 4, 17], [53, 3, 82]], speed=4)
        else:
            color = list(bytes.fromhex(__import__("shapes").COLORS[key]))
            m.track(
                "pulse", key, colors=[[int(v * 0.62) for v in color], color], speed=3.15, phase=j * 0.56
            )
    m.export(ROOT / "auras" / ("Aura_" + t))
    return {"tracks": m.tracks}


if __name__ == "__main__":
    write_palette()
    save(VFX / "auras.json", {t: build(t, i) for i, t in enumerate(TIERS)})
