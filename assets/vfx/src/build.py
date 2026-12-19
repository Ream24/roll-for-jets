"""Generate all eight mesh sources, game exports and particle flipbooks with Blender."""

import re
import sys
from pathlib import Path

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "src"))
import flipbooks
import meshes


def effects():
    config = (ROOT.parents[1] / "src/shared/Config/Rarities.luau").read_text(encoding="utf-8")
    tiers = re.findall(r'Id\s*=\s*"(\w+)".*?Color3\.fromHex\("#(\w+)"\)', config, re.DOTALL)
    assert len(tiers) == 6, "Review the aura designs for the current tier list"
    return [
        ("RollBurst", "61eaff"),
        *(("Aura" + name, color) for name, color in tiers),
        ("EngineTrail", "5bdcff"),
    ]


def build():
    assert bpy.app.background
    for folder in ("source", "meshes", "flipbooks"):
        (ROOT / folder).mkdir(exist_ok=True)
    tiles = []
    for level, (name, color) in enumerate(effects()):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        shape = meshes.Shape()
        if level == 0:
            meshes.burst(shape)
        elif level == 7:
            meshes.trail(shape)
        else:
            meshes.aura(shape, level)
        obj = shape.mesh(name)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "source" / (name + ".blend")), compress=True)
        bpy.ops.export_scene.fbx(
            filepath=str(ROOT / "meshes" / (name + ".fbx")),
            object_types={"MESH"},
            axis_forward="-Y",
            axis_up="Z",
            use_triangles=True,
            bake_anim=False,
            add_leaf_bones=False,
            mesh_smooth_type="FACE",
        )
        tiles.append(flipbooks.atlas(ROOT / "flipbooks" / (name + ".png"), level, color))
    flipbooks.save(ROOT / "preview.png", np.vstack([np.hstack(tiles[:4]), np.hstack(tiles[4:])]))


if __name__ == "__main__":
    build()
