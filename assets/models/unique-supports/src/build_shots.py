"""bl run src/build_shots.py [STUDS_DIR]   every shot and effect shape: Shots/Shots.blend and .fbx, and the upload pack (x0.01)."""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import *
from shots import ALL, SHOTS, make
import lineup
OUT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
LOOKS = OUT.parent / "uniqueSupports.json"
looks = {n: v for n, v in json.loads(LOOKS.read_text()).items() if not n.startswith(("Shot", "Fx_"))}
bad = [i for i in lineup.WEAPONS if i not in SHOTS]
tris = 0
for id in ALL:
    try:
        k = make(id)
        obs = k.build()
        tris += sum(len(o.data.polygons) for o in obs)
        looks[k.name] = {"pieces": {f"{k.name}_{c}": {"color": [int(k.palette[c][i : i + 2], 16) for i in (0, 2, 4)], "material": "Neon" if c.startswith("glow") or id.startswith("Fx_") else "SmoothPlastic"} for c in k.solids}}
    except Exception as e:
        bad.append(f"{id}: {type(e).__name__} {e} line {e.__traceback__.tb_next.tb_lineno if e.__traceback__.tb_next else ''}")
d = OUT / "Shots"
d.mkdir(exist_ok=True)
log, sys.stdout = sys.stdout, open("/dev/null", "w")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(d / "Shots.blend"))
bpy.ops.export_scene.fbx(filepath=str(d / "Shots.fbx"), object_types={"MESH"}, apply_unit_scale=True)
if len(sys.argv) > 1:
    bpy.ops.export_scene.fbx(filepath=str(Path(sys.argv[1]) / "Supports_Shots.fbx"), global_scale=0.01, apply_unit_scale=True, object_types={"MESH"}, use_mesh_modifiers=True)
sys.stdout = log
LOOKS.write_text(json.dumps(looks, indent=1, sort_keys=True) + "\n")
print(len(ALL), "models", len(bpy.context.scene.objects), "pieces", tris, "tris; problems:", bad)
