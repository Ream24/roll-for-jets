"""Adapt the original plane evaluator to the corrected export basis."""

import json
import sys
from pathlib import Path

from mathutils import Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "models" / "src"))
import motion
from sculpt import VFX

DATA = json.loads((VFX / "auras.json").read_text())
SHEETS = json.loads((VFX / "vfx.json").read_text())
REFLECT = Matrix.Diagonal((-1, 1, 1, 1))
for tier, item in DATA.items():
    motion.TRACKS["Aura_" + tier] = item["tracks"]


def bind(tier, labels):
    return motion.bind("Aura_" + tier, labels)


def evaluate(entries, t, center):
    pose, color = motion.evaluate(entries, t, REFLECT @ center)
    return REFLECT @ pose @ REFLECT, color
