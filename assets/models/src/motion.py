"""Shared animation evaluation for the render rig and clearance checks."""

import json
from collections import defaultdict
from math import cos, sin, tau
from pathlib import Path

from mathutils import Matrix, Vector

TRACKS = json.loads((Path(__file__).resolve().parents[1] / "animations.json").read_text())
MOVES = {"bob", "spin", "rock", "wave", "orbit", "breathe"}


def bind(tier, labels, tracks=None):
    out = defaultdict(list)
    has_boost = any(n.startswith("Boost_") for n in labels)
    for r in (TRACKS[tier] if tracks is None else tracks):
        if not has_boost and r.get("mesh", r.get("chain", "")).startswith("Boost_"):
            continue
        if "chain" in r:
            key = r["chain"]
            names = sorted(n for n in labels if n[:-2] == key and n[-2:].isdigit())
            assert names and names == [f"{key}{i + 1:02}" for i in range(len(names))], key
            assert len(names) <= (24 if r["type"] == "twinkle" else 32)
        else:
            names = [r["mesh"]]
        for i, n in enumerate(names):
            assert n in labels, n
            out[n].append((r, i, len(names)))
    return out


def xyz(v):
    return Vector((v[0], v[2], v[1]))


def center(points):
    return Vector([(max(c) + min(c)) / 2 for c in zip(*points, strict=True)])


def evaluate(entries, t, origin):
    world = Matrix.Identity(4)
    color = None
    for r, i, count in entries:
        kind = r["type"]
        phase = t * r.get("speed", 0) + r.get("phase", 0)
        wave = sin(phase)
        if "beats" in r:
            wave = 2 * max(((1 + cos(phase - b * tau)) * 0.5) ** 14 for b in r["beats"]) - 1
        if kind == "bob":
            world = Matrix.Translation(xyz(r["offset"]) * wave) @ world
        elif kind in MOVES:
            pivot = origin if kind == "breathe" else xyz(r["pivot"][i] if kind == "wave" else r["pivot"])
            if kind == "breathe":
                turn = Matrix.Scale(1 + r["scale"] * wave, 4)
            else:
                angle = phase
                if kind in {"rock", "wave"}:
                    angle = sin(phase - i * r.get("phaseStep", 0)) * r["amplitude"]
                # Y/Z exchange reverses handedness.
                turn = Matrix.Rotation(-angle, 4, xyz(r["axis"]))
            world = Matrix.Translation(pivot) @ turn @ Matrix.Translation(-pivot) @ world
        else:
            low, high = map(Vector, r["colors"])
            if kind == "pulse":
                w = (wave + 1) * 0.5
            elif kind == "chase":
                d = (phase - i) % count
                w = max(0, 1 - d / r["tail"], 1 + d - count)
                if color is not None:
                    low = color
            elif kind == "twinkle":
                seed = sum(map(ord, r["chain"])) + i * 127
                w = max(0, cos(tau * (t * r["rate"] + (sin(seed * 78.23) * 43758.54) % 1))) ** 6
            else:
                raise ValueError(kind)
            color = low.lerp(high, w)
    return world, color
