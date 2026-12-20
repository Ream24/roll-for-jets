"""Production wing fields and crystal formations for the PlaneMotion player."""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parent / "vfx/3d/src"))
sys.path.insert(0, str(ROOT.parent / "models/src"))
sys.path.insert(0, str(ROOT / "src"))

from math import cos, pi, sin, tau

from airframe import make, section
from build import write_palette
from forge import (
    MODELS,
    Kit,
    Vector,
    np,
    read,
    reference,
    save,
    vec,
)
from premium_palette import colors, jewels, key, rgb, tiers

layouts = [
    ("Canopy guards", (2.14, 0.73, -3.13), [(3.93, 1.22, -4.88)]),
    ("Tail sentries", (1.72, 0.62, 4.87), [(5.95, 1.52, 7.33)]),
    ("Forward sweep", (5.6, 0.24, 0.0), [(8.4, 1.42, -0.9), (5.78, 1.08, -2.61)]),
    ("High split", (0.15, 2.18, 4.3), [(2.73, 2.44, 7.98), (5.24, 1.61, 6.37)]),
    ("Trailing corners", (7.1, 0.16, 3.5), [(7.16, 1.24, 6.73), (9.47, 0.74, 4.9)]),
    (
        "Spectrum",
        (4.01, 0.31, -1.62),
        [(4.52, 1.79, -4.79), (6.63, 2.17, -2.81), (8.64, 1.5, -0.87)],
    ),
    (
        "Shadow wake",
        (4.56, 0.14, 4.83),
        [(4.76, 1.53, 7.66), (6.94, 1.96, 5.81), (2.72, 2.43, 8.18)],
    ),
    (
        "Crown",
        (3.06, 0.61, 0.16),
        [(4.02, 3.03, -1.27), (5.99, 1.98, -3.27), (1.93, 3.08, -4.58)],
    ),
    (
        "Outriders",
        (8.82, 0.33, 3.9),
        [(10.89, 1.5, 1.42), (8.56, 2.42, 0.09), (6.14, 1.27, -2.51)],
    ),
    (
        "Glacier",
        (8.53, 0.39, 1.5),
        [(7.53, 3.45, 0.21), (10.22, 2.69, 1.39), (5.49, 2.68, -1.23)],
    ),
    (
        "Spearhead",
        (2.43, 0.68, -3.26),
        [(5.24, 1.88, -7.76), (6.68, 2.25, -5.7), (7.98, 1.54, -3.46)],
    ),
]


def waves(m, t, i, side, s):
    refs = m.refs
    xo, yo, zo = refs["Emitter" + side]
    xt, yt, _zt = refs["Wingtip" + side]
    xb, yb, zb = refs["Crest" + side]
    xo, xt, xb = abs(xo), abs(xt), abs(xb)
    deep, hot = [rgb(colors(t)[label]) for label in ("Deep", "Hot")]

    # The inner end crosses the root spar. Each panel hugs both surfaces
    # with a flexible trailing lip and shares its leading pivot with the next.
    def edge(u):
        x = 1.48 + (xt - 1.48) * u
        l, r, y, h = section(t, x)
        return x, l, r, y, h

    count = 7
    freq = 0.625 + 0.125 * (i % 3)

    def ring(u):
        x, l, r, y, h = edge(u)
        plume = [1.29, 1.62, 1.74, 2.01, 2.04, 2.12, 2.36, 2.72, 2.3, 2.6, 2.81][i]
        rim = 1 - 0.92 * u**8
        row = []
        for j in range(16):
            v = 0.5 - 0.5 * cos(tau * j / 16)
            aft = max(0, (v - 0.67) / 0.33)
            z = (
                l
                - 0.155 * rim
                + v * (r - l + 0.34 * rim)
                + aft
                * (
                    0.06 * rim
                    + 0.59
                    * plume
                    * (1 - u**12)
                    * (0.24 + 0.78 * u)
                    * (0.9 + 0.16 * sin((2 + i % 3) * pi * u))
                )
            )
            height = y + (h + 0.41 * rim) * sin(tau * j / 16) * (1 - 0.23 * u) + 0.05
            row.append([s * x, height, z])
        return row

    # A continuous see-through skin bridges the moving highlights. Fade the
    # trailing edge as one volume so no rectangular panel seams hang in space.
    wrap = key(t, "Wrap" + side) + "01"
    # Sink an inner spar into narrow donor hulls behind the canopy.
    m.tube(
        wrap,
        [(s * 0.74, 0.16, 1.42), (s * 1.74, 0.19, 1.38), (s * 2.85, 0.24, 1.04)],
        [0.18, 0.27, 0.20],
        8,
    )
    m.loft(wrap, [ring(u) for u in np.linspace(0, 1, 39)])
    m.track("fade", wrap, values=[0.8, 0.9, 0.865, 0.77], speed=freq)
    m.track("pulse", wrap, colors=[deep, hot], speed=tau * freq, phase=0.61)
    m.track(
        "rock",
        wrap,
        axis=[1, 0, 0],
        pivot=refs["Root" + side],
        amplitude=0.039,
        speed=tau * freq,
        phase=-0.8,
    )

    for n in range(count):
        tag = key(t, "Deep") + f"{n + 1 + (0 if s < 0 else count):02}"
        # Stagger the spanwise crests and sink the ends into the airfoil.
        rows = []
        for d in np.linspace(0, 1, 7):
            u = (max(0, n - 0.29) * (1 - d) + min(count, n + 1.29) * d) / count
            x, l, r, y, h = edge(u)
            crest = 0.04 + 0.96 * sin(pi * d) ** 0.67
            radius = (r - l) * (0.04 + 0.46 * crest)
            z = l + (r - l) * (0.21 + 0.21 * crest)
            rows.append(
                [
                    (
                        s * x,
                        y
                        + 0.032
                        + crest * (h + 0.35) * (1 - 0.73 * u**6) * sin(tau * j / 14),
                        z + (radius + 0.101 * crest) * cos(tau * j / 14),
                    )
                    for j in range(14)
                ]
            )
        m.loft(tag, rows)
        x, l, r, y, h = edge((n + 0.5) / count)
        pivot = vec((s * x, y, l + 0.28 * (r - l)))
        m.track(
            "rock",
            tag,
            pivot=pivot,
            axis=[1, 0, 0],
            speed=round(tau * freq, 5),
            amplitude=0.072,
            phase=-n * 0.77,
        )
        m.track(
            "fade",
            tag,
            values=np.roll([0.39, 0.61, 0.84, 0.93, 0.91, 0.88, 0.66], n).tolist(),
            speed=freq,
        )
        m.track(
            "pulse",
            tag,
            colors=[deep, hot],
            speed=round(tau * freq, 5),
            phase=pi / 2 - n * 0.88,
        )
        # A second closed luminous volume emerges from the shoulder jewel.
        core = key(t, "Power") + f"{n + 1 + (0 if s < 0 else count):02}"
        rows = []
        for u in np.linspace(n / count, min(1, (n + 1.022) / count), 5):
            x = xo - 0.24 + u * (xt - xo + 0.24)
            l, r, y, h = section(t, x)
            z = np.interp(x, [xo, xb, xt], [zo, zb, l + 0.345 * (r - l)])
            q = sin(pi * u) ** 0.77
            width = (0.365 + 0.73 * q) * (1 - 0.87 * u**6)
            cy = np.interp(x, [xo, xb, xt], [yo, yb, yt]) + 0.072 * q
            rows.append(
                [
                    (
                        s * x,
                        cy + (0.184 + 0.15 * q) * sin(tau * j / 10),
                        z + width * cos(tau * j / 10),
                    )
                    for j in range(10)
                ]
            )
        m.loft(core, rows)
        m.track(
            "pulse",
            core,
            colors=[deep, hot],
            speed=round(tau * freq, 5),
            phase=pi / 2 - n * 0.88,
        )
        m.track(
            "fade",
            core,
            values=np.roll([0.25, 0.52, 0.69, 0.88, 0.9, 0.89, 0.68], n).tolist(),
            speed=freq,
        )
    # Auxiliary outlets at the rear of the paired compressor housings.
    x, y, z = refs["AuxNozzle" + side]
    tag = key(t, "Hot") + ("01" if s < 0 else "02")
    m.tube(
        tag,
        [(x, y, z - 0.065), (x, y, z + 0.23), (x, y, z + 1.72)],
        [0.31, 0.446, 0.044],
        10,
    )
    m.track("pulse", tag, colors=[deep, hot], speed=tau * freq)
    m.track("fade", tag, values=[0.36, 0.74, 0.57, 0.45], speed=freq)


def gem(m, name, p, axis, r, h, n):
    axis = Vector(axis).normalized()
    x = axis.orthogonal().normalized()
    y = axis.cross(x)
    rows = []
    for a, w, rot in [
        (-1, 0.03, 0),
        (-0.28, 0.855, 0.085),
        (-0.106, 1, 0),
        (0.29, 0.83, -0.23),
        (1, 0.024, 0),
    ]:
        rows.append(
            [
                Vector(p)
                + axis * (a * h)
                + r
                * w
                * (x * cos(tau * j / n + rot) + y * sin(tau * j / n + rot) * 0.91)
                for j in range(n)
            ]
        )
    m.loft(name, rows)


def crystals(m, t, i, s, side):
    _, _, targets = layouts[i]
    src = np.array(m.refs["Crystal" + side])
    first = np.array(targets[0]) * [s, 1, 1]
    axis = vec((first - src) / np.linalg.norm(first - src))
    freq = 0.625 + 0.125 * (i % 3)

    def pulse(tag, lo, hi, phase):
        m.track("pulse", tag, colors=[rgb(lo), rgb(hi)], phase=phase, speed=tau * freq)

    sock = key(t, "Hot") + ("03" if s < 0 else "04")
    gem(m, sock, src, axis, 0.225, 0.42, 4)
    pulse(sock, colors(t)["Deep"], colors(t)["Hot"], -5.3)
    for j, target in enumerate(targets):
        p = vec(np.array(target) * [s, 1, 1])
        n, dark, base, flare = jewels(i, j)
        pitch = [1.26, 1.21, 1.31][j] + [
            0,
            -0.06,
            0.08,
            0.185,
            -0.11,
            0,
            0.24,
            -0.06,
            -0.1,
            0.12,
            0.04,
        ][i]
        skew = [0.38, -0.29, 0.49, -0.41, 0.2, 0.26, 0.45, 0.06, 0.47, -0.22, 0.33][
            i
        ] + 0.052 * j
        direction = vec(Vector((s * skew, sin(pitch), -cos(pitch))).normalized())
        r = [0.638, 0.45, 0.329][j] * (0.91 + 0.01 * i)
        h = (
            [1.49, 0.97, 0.72][j]
            * (0.88 + 0.013 * i)
            * (
                [1.0, 1.11, 1.0, 1.12, 0.99, 1.0, 1.12, 1.0, 1.08, 1.1, 1.07][i]
                if j == 0
                else 1
            )
        )
        for shell in [True, False]:
            name = key(t, ("Glass" if shell else "Core") + "ABC"[j]) + (
                "01" if s < 0 else "02"
            )
            scale = 1 if shell else 0.753
            gem(m, name, p, direction, r * scale, h * scale, n)
            phase = -j * 0.91 + 0.18 * s
            # Identical pivot and transform for shell and heart, preserving concentric facets.
            m.track(
                "rock",
                name,
                pivot=p,
                axis=direction,
                speed=tau * 0.25,
                amplitude=0.63,
                phase=-j,
            )
            m.track(
                "rock",
                name,
                pivot=p,
                axis=[1, 0, 0],
                speed=tau * 0.375,
                amplitude=0.155,
                phase=phase + 0.6,
            )
            m.track(
                "bob",
                name,
                offset=[s * 0.243, 0.465 - 0.08 * j, 0],
                speed=tau * 0.375,
                phase=phase,
            )
            m.track(
                "bob",
                name,
                offset=[0, 0, 0.519],
                speed=tau * 0.25,
                phase=pi / 2 - 0.9 * j,
            )
            pulse(
                name,
                dark if shell else base,
                base if shell else flare,
                pi / 2 - 5.3 - j * 1.1,
            )
    # Two phase-offset splinters rise from the same socket, fading on their return.
    for j in range(2):
        tag = key(t, "Heart") + f"{1 + j + (0 if s < 0 else 2):02}"
        gem(m, tag, (src + first) * 0.5, axis, 0.196, 0.34, 4)
        m.track(
            "bob",
            tag,
            offset=vec((first - src) * 0.5),
            speed=2 * pi * freq,
            phase=pi * j - pi / 2,
        )
        m.track(
            "fade",
            tag,
            values=np.roll(
                [0.97, 0.24, 0.0, 0.35, 0.98, 1.0, 1.0, 1.0], 4 * j
            ).tolist(),
            speed=freq,
        )
        pulse(tag, colors(t)["Deep"], colors(t)["Hot"], j * pi)


def generate():
    write_palette()
    refs_by_tier = {}
    animation = {}
    auras = {}
    for i, t in enumerate(tiers):
        refs, data = make(t, layouts[i][1])
        refs_by_tier[t] = refs
        animation[t] = [
            r
            for r in read(MODELS / "animations.json").get(t, [])
            if r.get("mesh", r.get("chain", "")).startswith(
                ("FuelTank_", "Weapon_", "Boost_")
            )
        ]
        lamp = "Wings_" + key(t, "Power")
        assert lamp in data
        animation[t].append(
            {
                "type": "pulse",
                "mesh": lamp,
                "colors": [rgb(colors(t)["Power"]), rgb(colors(t)["Hot"])],
                "speed": tau * (0.625 + 0.125 * (i % 3)),
                "phase": pi / 2,
            }
        )
        reference(ROOT / "models" / ("Plane_" + t))
        m = Kit("Aura", refs)
        for side, s in [("Left", -1), ("Right", 1)]:
            waves(m, t, i, side, s)
            crystals(m, t, i, s, side)
        m.export(ROOT / "auras" / ("Aura_" + t))
        auras[t] = {"tracks": m.tracks}
    sockets = read(ROOT.parent / "vfx/muzzles.json")
    save(
        ROOT / "muzzles.json",
        {t: {k: refs_by_tier[t][k[4:]] for k in sockets[t]} for t in tiers},
    )
    save(ROOT / "refs.json", refs_by_tier)
    save(ROOT / "animations.json", animation)
    save(ROOT / "auras.json", auras)


if __name__ == "__main__":
    generate()
