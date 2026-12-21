"""Task 44. One slot carries two complete thrusters, one beneath each wing."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from forge import (
    MODELS,
    TIERS,
    Kit,
    cos,
    landmarks,
    plane,
    read,
    reference,
    save,
    sin,
    tau,
)

STATIONS = {"Left": [-4.6, -0.12, 0.54], "Right": [4.6, -0.12, 0.54]}
Y = -1.06
SHIFT = 5.32


def build(t, i):
    refs = landmarks(reference(plane(t)))
    kit = Kit("Boost", {})
    skin = [
        "Pearl",
        "Steel",
        "Chrome",
        "Plum",
        "Slate",
        "Void",
        "Moss",
        "Chrome",
        "Void",
        "Gold",
        "StarPanel",
        "Crystal",
        "Void",
    ][i]
    hot = [
        "Ember",
        "Glow",
        "Ice",
        "FloatCore",
        "Ray",
        "Fuchsia",
        "FloatJade",
        "Ice",
        "FloatCore",
        "Sun",
        "FloatOrbit",
        "FloatFrost",
        "FloatDawn",
    ][i]
    # In pod-local construction space the axle is at x=0 and the bell faces +Z.
    dual = i in (2, 3, 5, 11, 12)
    span = 0.83 if i == 12 else 0.69
    # A full-depth, faceted nacelle. Its broad upper surface cuts into the wing skin.
    # Keep it stationary even on the tiers with rotating vanes.
    w = span + 0.49 if dual else (0.66 if i == 0 else 0.85)
    corners = [
        (-0.72, 1),
        (0.72, 1),
        (1, 0.67),
        (0.93, 0.24),
        (0.48, 0),
        (-0.48, 0),
        (-0.93, 0.24),
        (-1, 0.67),
    ]

    def casing(key, sections):
        kit.loft(
            key,
            [
                [(x * width, bottom + (top - bottom) * h, z) for x, h in corners]
                for z, width, top, bottom in sections
            ],
        )

    casing(
        "Steel",
        [
            (4.97, w * 0.60, -0.39, -1.18),
            (5.31, w * 0.88, -0.14, -1.45),
            (5.87, w, -0.075, -1.65),
            (6.47, w, -0.13, -1.69),
            (6.99, w * 0.75, -0.53, -1.44),
        ],
    )
    casing("Intake", [(4.88, w * 0.53, -0.51, -1.12), (5.03, w * 0.64, -0.42, -1.19)])
    casing("Trim", [(5.18, w * 0.83, -0.18, -1.38), (5.38, w * 0.94, -0.106, -1.515)])
    # Inset compressor, lit throat and two swept shoulder blades.
    kit.box("FloatLight", (0, -0.806, 4.87), (w * 0.76, 0.165, 0.16))
    for sign in (-1, 1):
        kit.gem(
            "Paint",
            (sign * w * 0.64, -0.69, 5.04),
            (sign * w * 1.08, -0.46, 6.81),
            0.24,
        )
        kit.tube(
            "Glow",
            [
                (sign * w * 0.87, -0.86, 5.39),
                (sign * w * 1.02, -0.76, 5.95),
                (sign * w * 1.04, -0.65, 6.44),
            ],
            0.096,
            6,
        )
    nozzles = []
    for x in [-span, span] if dual else [0]:
        r = 0.48 if dual else (0.49 if i == 0 else 0.7)
        if i == 8:
            r = 0.45
        z = 7.39 if i == 0 else 7.51
        a = 6.26 if i != 8 else 7.02
        kit.disk(skin, x, Y, (a + z - 0.23) / 2, r * 0.81, z - 0.23 - a, 12, r)
        for j in range(2):
            kit.disk(
                "Trim" if i != 0 else "Brass",
                x,
                Y,
                a + 0.14 + j * (z - a - 0.5),
                r * (0.94 + 0.1 * j),
                0.18,
                9,
            )
        kit.disk("Intake", x, Y, z - 0.13, r * 1.04, 0.34, 10, r * 0.92)
        kit.torus(skin, (x, Y, z - 0.01), r * 0.87, 0.105, 10, 5)
        kit.disk(hot, x, Y, z - 0.025, r * 0.71, 0.18, 9, r * 0.58)
        kit.disk("FloatLight", x, Y, z + 0.035, r * 0.38, 0.17, 8, r * 0.29)
        p = [x, Y, round(z + 0.12, 3)]
        nozzles.append(p)
        for s in (-1, 1):
            if i == 0:
                kit.box("Scarlet", (x + s * 0.43, Y, 6.67), (0.17, 0.24, 0.46))
            if i == 1:
                kit.gem("Paint", (s * 0.42, Y, 6.43), (s * 0.96, Y + 0.5, 7.56), 0.27)
                kit.box("Lemon", (s * 0.66, Y + 0.22, 7), (0.17, 0.22, 0.33))
            if i == 2:
                for j in range(3):
                    kit.box(
                        "Paint",
                        (x + s * (0.46 + 0.05 * j), Y, 6.47 + 0.28 * j),
                        (0.28 + 0.1 * j, 0.84, 0.16),
                    )
            if i == 3:
                kit.gem(
                    "Violet",
                    (x, Y + s * 0.28, 6.48),
                    (x * 1.65, Y + s * 0.94, 7.58),
                    0.31,
                )
                kit.gem(
                    "Fuchsia",
                    (x, Y + s * 0.32, 6.68),
                    (x * 1.68, Y + s * 0.95, 7.63),
                    0.14,
                )
            if i == 4:
                kit.box("Steel", (s * 0.65, Y, 6.88), (0.57, 1.18, 1.22))
                for j in range(3):
                    kit.box("Intake", (s * 0.87, Y, 6.52 + 0.33 * j), (0.24, 0.91, 0.24))
                    kit.box("Ray", (s * 0.97, Y, 6.52 + 0.33 * j), (0.17, 0.65, 0.16))
            if i == 5:
                kit.gem(
                    "Chrome",
                    (x, Y + s * 0.42, 6.47),
                    (x * 1.95, Y + s * 0.95, 7.54),
                    0.31,
                )
                kit.gem(
                    "Fuchsia",
                    (x, Y + s * 0.48, 6.55),
                    (x * 2, Y + s * 1.02, 7.59),
                    0.15,
                )
            if i == 11:
                for j in range(3):
                    kit.gem(
                        "Crystal",
                        (x, Y + s * 0.35, 6.54),
                        (x * (1.32 + 0.46 * j), Y + s * (1.27 - 0.32 * j), 7.42),
                        0.235,
                    )
                    kit.gem(
                        "Ice",
                        (x, Y + s * 0.34, 6.56),
                        (x * (1.32 + 0.46 * j), Y + s * (1.26 - 0.32 * j), 7.44),
                        0.115,
                    )
    if i >= 5:
        pivot = [0, Y, 7.23]

        def turn(key, speed=2):
            kit.track("spin", key, pivot=pivot, axis=[0, 0, 1], speed=speed)

        def spoke(a, r, z):
            return (r * cos(a), Y + r * sin(a), z)

        kit.track(
            "pulse",
            hot,
            colors=[list(bytes.fromhex(TIERS[t])), [255, 255, 255]],
            speed=5,
        )
        if i in (5, 11):
            for name in ["Chrome", "Fuchsia"] if i == 5 else ["Crystal", "Ice"]:
                kit.track("rock", name, pivot=pivot, axis=[0, 0, 1], speed=3, amplitude=0.13)
        if i == 6:
            for j in range(9):
                a = tau * j / 9
                kit.gem("Mint", spoke(a, 0.5, 6.47), spoke(a + 0.46, 1.26, 7.43), 0.31)
                kit.gem("Fuchsia", spoke(a, 0.57, 6.52), spoke(a + 0.46, 1.3, 7.51), 0.126)
            turn("Mint")
            turn("Fuchsia")
        if i == 7:
            kit.torus("FloatChrome", pivot, 0.92, 0.123)
            for j, key in enumerate(
                [
                    "BandScarlet",
                    "BandSignal",
                    "BandLemon",
                    "BandMint",
                    "BandSky",
                    "BandViolet",
                    "BandFuchsia",
                ]
            ):
                kit.torus(key, spoke(tau * j / 7, 1.1, 7.24), 0.32, 0.105, 12)
                turn(key)
            turn("FloatChrome")
        if i == 8:
            kit.disk("Void", 0, Y, 6.72, 0.59, 0.78, 10)
            kit.torus("FloatDisk", (0, Y, 6.8), 0.74, 0.19)
            for j in range(6):
                a = tau * j / 6
                kit.tube(
                    "Violet",
                    [
                        spoke(a, 0.4, 6.33),
                        spoke(a + 0.4, 1.1, 6.86),
                        spoke(a + 0.81, 0.48, 7.38),
                    ],
                    0.126,
                )
            turn("Violet", -2.8)
        if i == 9:
            kit.torus("Gold", pivot, 0.96, 0.16)
            for j in range(14):
                a = tau * j / 14
                kit.gem(
                    "Ray",
                    spoke(a, 0.86, 7.16),
                    spoke(a + 0.33, 1.33 if j % 2 else 1.54, 7.47),
                    0.18,
                )
            turn("Ray", 1.72)
        if i == 10:
            kit.torus("FloatOrbit", pivot, 1, 0.115)
            for j in range(7):
                a = tau * j / 7
                p = spoke(a, 1, 7.24)
                for k in range(4):
                    kit.gem(
                        "Moon",
                        p,
                        (
                            p[0] + 0.41 * cos(k * tau / 4),
                            p[1] + 0.41 * sin(k * tau / 4),
                            7.47,
                        ),
                        0.146,
                    )
            turn("Moon")
            turn("FloatOrbit")
        if i == 12:

            def path(a):
                return (1.59 * sin(a), Y + 0.78 * sin(2 * a), 7.29 + 0.22 * cos(a))

            for j in range(8):
                kit.tube(
                    f"LoopInfinite{j + 1:02}",
                    [path((j + k / 6) * tau / 8) for k in range(7)],
                    0.158,
                    7,
                )
            kit.track(
                "chase",
                "LoopInfinite",
                True,
                colors=[[34, 91, 224], [255, 255, 255]],
                speed=10,
                tail=5,
            )
            kit.track(
                "rock",
                "LoopInfinite",
                True,
                pivot=pivot,
                axis=[0, 0, 1],
                speed=2.2,
                amplitude=0.14,
            )
    # Recess the spinning crowns into the aft lip, preserving their depth.
    factor = {6: 0.72, 7: 0.65, 8: 0.81, 9: 0.62, 10: 0.66}.get(i, 1)
    ornaments = {"Mint", "Fuchsia", "FloatChrome", "Ray", "Moon", "FloatOrbit", "Gold", "Violet"}
    for key, (verts, _) in kit.parts.items():
        if factor != 1 and (key in ornaments or key.startswith("Band")):
            for j, (x, z, y) in enumerate(verts):
                verts[j] = (x * factor, z, Y + (y - Y) * factor)
        if i in (3, 5, 11, 12) and (
            key in {"Violet", "Fuchsia", "Chrome", "Crystal", "Ice"}
            or key.startswith("LoopInfinite")
        ):
            for j, (x, z, y) in enumerate(verts):
                verts[j] = (x, z, Y + (y - Y) * (0.65 if i == 11 else 0.78))
    pair = Kit("Boost", refs)
    exits = []
    for index, (side, station) in enumerate(STATIONS.items()):
        dx = station[0]
        refs["Attach_Boost" + side] = station
        for key, (verts, faces) in kit.parts.items():
            label = (
                key + f"{index + 1:02}"
                if not key[-1].isdigit()
                else "LoopInfinite" + f"{int(key[-2:]) + index * 8:02}"
            )
            # Vertices are already in Blender's compensated basis.
            pair.parts[label] = ([(x - dx, y - SHIFT, z) for x, y, z in verts], faces)
        for track in kit.tracks:
            r = track.copy()
            if "chain" in r:
                if index:
                    continue
                if r["type"] == "rock":
                    r.update(
                        type="wave",
                        phaseStep=0,
                        pivot=[[x, Y, 7.23 - SHIFT] for x in (-4.6, 4.6) for _ in range(8)],
                    )
            else:
                r["mesh"] += f"{index + 1:02}"
                if "pivot" in r:
                    r["pivot"] = [dx, Y, 7.23 - SHIFT]
            pair.tracks.append(r)
        for x, y, z in nozzles:
            name = f"BoostNozzle{len(exits) + 1:02}"
            refs[name] = [round(dx + x, 4), y, round(z - SHIFT, 4)]
            exits.append(
                {
                    "name": "Ref_" + name,
                    "position": refs[name],
                    "direction": [0, 0, 1],
                    "side": side,
                }
            )
    pair.export(MODELS / ("Boost_" + t))
    return {"mounts": STATIONS, "nozzles": exits}, pair.tracks


if __name__ == "__main__":
    data = {}
    path = MODELS / "animations.json"
    tracks = read(path)
    for i, t in enumerate(TIERS):
        data[t], extra = build(t, i)
        if extra:
            tracks[t] = [
                r
                for r in tracks.get(t, [])
                if not r.get("chain", r.get("mesh", "")).startswith("Boost_")
            ] + extra
    save(MODELS / "boosts.json", data)
    save(path, tracks)
