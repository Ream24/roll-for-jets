"""Render the first frame of each finished Blender file in Cycles."""

import sys
from pathlib import Path

import bpy

root = Path(__file__).resolve().parents[1]
folder = Path(sys.argv[sys.argv.index("--") + 1])
folder.mkdir(exist_ok=True, parents=True)
for path in root.glob("*/*.blend"):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    scene = bpy.context.scene
    scene.render.filepath = str(folder / (path.stem + ".png"))
    bpy.ops.render.render(write_still=True)
    print("RENDER", path.stem, flush=True)
