"""Playback checks in the completed scene after saving it."""

from math import radians
from pathlib import Path

import bpy

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(root / "Hangar.blend"))
sc = bpy.context.scene
assert len(sc.timeline_markers) == 13
assert not any(o.name.startswith(("Banner_", "LuckyLever")) for o in sc.objects)
assert (
    len(
        [
            o
            for o in sc.objects
            if o.type == "EMPTY" and o.name.startswith("HangingLamp")
        ]
    )
    == 8
)
for frame, height, angle, view in [
    (1, 31, 0, "Apron"),
    (81, 1.6, 0, "Workshop"),
    (149, 1.6, 100, "Pulled"),
    (168, 1.6, 0, "Parts"),
]:
    sc.frame_set(frame)
    assert sc.camera.name == view
    panel = sc.objects["Door_Panel"]
    hi = max((panel.matrix_world @ v.co).z for v in panel.data.vertices)
    assert abs(hi - 31) < 0.001 and abs(panel.dimensions.z - height) < 0.001
    for ob in sc.objects:
        if ob.name.startswith(("Arm_", "Knob_")):
            assert abs(ob.rotation_euler.x - radians(angle)) < 0.001
    print("FRAME", frame, view, "shutter", height, "lever degrees", angle, flush=True)
for marker in sc.timeline_markers:
    assert (
        marker.camera and (root / "previews" / (marker.camera.name + ".png")).exists()
    )
print("ASSEMBLY PASS", flush=True)
