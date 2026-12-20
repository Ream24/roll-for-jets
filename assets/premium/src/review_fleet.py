"""Preview only the actual import files, evaluated with the project's motion evaluator."""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parent / "vfx/3d/src"))
sys.path.insert(0, str(ROOT.parent / "models/src"))
sys.path.insert(0, str(ROOT / "src"))

from math import cos, tau

import review as r
from forge import MODELS, VFX, imported, read
from motion import TRACKS, bind
from premium_palette import tiers


def render(t, still):
    def parts(old):
        base = MODELS if old else ROOT / "models"
        vfx = VFX if old else ROOT
        aircraft = imported(base / ("Plane_" + t))
        boost = imported(MODELS / ("Boost_" + t))
        aura = imported(vfx / "auras" / ("Aura_" + t))
        animation = TRACKS if old else read(ROOT / "animations.json")
        tracks = bind(t, aircraft.keys() | boost.keys(), animation.get(t, []))
        wraps = bind(t, aura, read(vfx / "auras.json")[t]["tracks"])
        air = r.compile_parts(aircraft, t, tracks, True)
        return (
            air,
            r.compile_parts(boost, t, tracks),
            r.compile_parts(aura, t, wraps),
            max(abs(v[:, 0]).max() for v, f in (aircraft | aura).values()),
        )

    new = parts(False)
    old = parts(True)
    width = max(33, new[3] * 2.84, 36 if t == "Astral" else 0)
    aim = (0, 0, -1)

    def views(time):
        b, k, f, ob, ok, of = r.upload(
            *(r.frame(parts, time) for aircraft in [new, old] for parts in aircraft[:3])
        )
        full = [b, k, f]

        def chase(biome=0):
            return r.view(
                full, 0, tau / 12, width, aim, 35 / cos(tau / 12), biome, -time * 34
            )

        return [
            chase(),
            r.view(full, tau * time / 6, 0.39, width * 1.08, aim, 58),
            r.view(full, tau / 4, 0.04, 32, aim),
            r.view(full, -0.54, -0.54, width * 1.12, aim, 55),
            chase(1),
            chase(2),
            r.view([ob, ok, of], 0.24, 0.78, max(width, old[3] * 2.85), aim, 62),
            r.view(full, 0.24, 0.78, width, aim, 62),
        ]

    dest = ROOT / "previews"
    dest.mkdir(exist_ok=True)
    if still:
        views(1.05)[7].save(dest / (t + "-sample.jpg"), quality=96)
        return
    r.movie(
        dest / (t + ".mp4"),
        [
            "Chase  /  " + t,
            "360 degree orbit",
            "Side",
            "Underwing mounts",
            "Glacier",
            "Canyon",
            "Before  /  main",
            "After  /  premium",
        ],
        views,
    )


if __name__ == "__main__":
    for t in [t for t in sys.argv if t in tiers] or tiers:
        render(t, "--still" in sys.argv)
