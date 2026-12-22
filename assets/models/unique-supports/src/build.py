"""bl run src/build.py [IDS...]   writes one FBX and .blend per weapon."""
import sys
from pathlib import Path
import bpy
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import Kit
from designs import WEAPONS
OUT = Path(__file__).resolve().parents[1]
ids = sys.argv[1:] or list(WEAPONS)
for id in ids:
    title, palette, fn = WEAPONS[id]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    k = Kit(id, palette)
    fn(k)
    k.build()
    d = OUT / id.split("_")[0]
    d.mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(d / f"{id}.blend"))
    bpy.context.view_layer.update()
    log, sys.stdout = sys.stdout, open("/dev/null", "w")
    bpy.ops.export_scene.fbx(filepath=str(d / f"{id}.fbx"), object_types={"MESH"}, apply_unit_scale=True)
    sys.stdout = log
print("built", len(ids))
