import sys
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[1]


def render(name, f, camera):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / name / (name + ".blend")))
    sc = bpy.context.scene
    sc.timeline_markers.clear()
    sc.camera = bpy.data.objects[camera]
    sc.frame_set(f)
    sc.render.resolution_percentage = 60
    sc.cycles.samples = 4
    sc.cycles.max_bounces = 2
    sc.cycles.volume_step_rate = 2
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = str(ROOT / "previews" / (name + "_" + camera + ".png"))
    bpy.ops.render.render(write_still=True)


for name, f, camera in [
    ("Lagoon", 40, "Waterline"),
    ("Meadow", 26, "Airfield"),
    ("Caldera", 117, "Landmark"),
    ("Glacier", 55, "Route"),
    ("Canyon", 75, "Route"),
    ("Celestia", 32, "Landmark"),
    ("Meadow", 36, "Landmark"),
]:
    if (
        len(sys.argv) == sys.argv.index("--") + 1
        or name in sys.argv[sys.argv.index("--") + 1 :]
    ):
        render(name, f, camera)
