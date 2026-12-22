"""bl run src/build.py [IDS...]   one .blend and .fbx per weapon, plus each drone's flying copy."""
import json, sys
from pathlib import Path
import bpy
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import Kit
from lineup import WEAPONS
OUT = Path(__file__).resolve().parents[1]


def save(folder, name):
    d = OUT / folder
    d.mkdir(exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.view_layer.update()
    log, sys.stdout = sys.stdout, open("/dev/null", "w")
    try:
        bpy.ops.wm.save_as_mainfile(filepath=str(d / f"{name}.blend"))
        bpy.ops.export_scene.fbx(filepath=str(d / f"{name}.fbx"), object_types={"MESH"}, apply_unit_scale=True)
    finally:
        sys.stdout = log


LOOKS = OUT.parent / "uniqueSupports.json"  # colour and material of every piece, for the game
looks = json.loads(LOOKS.read_text()) if LOOKS.exists() else {}


def look(k):
    looks[k.name] = {"pieces": {f"{k.name}_{c}": {"color": [int(k.palette[c.split("_")[-1]][i : i + 2], 16) for i in (0, 2, 4)], "material": "Neon" if c.split("_")[-1].startswith("glow") else "SmoothPlastic"} for c in k.solids}}


ids = sys.argv[1:] or list(WEAPONS)
bad = []
for id in ids:
    title, palette, fn = WEAPONS[id]
    try:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        k = Kit(id, palette)
        fn(k)
        k.build()
        look(k)
        save(id.split("_")[0], id)
        if id.startswith("Drone_"):
            bpy.ops.wm.read_factory_settings(use_empty=True)
            f = Kit("Free" + id, palette)
            f.solids = {c[6:]: [([(x, y, z + 0.9) for x, y, z in v], t) for v, t in s] for c, s in k.solids.items() if c.startswith("Flyer_")}
            f.fitted = True
            f.build()
            look(f)
            save("FreeDrone", "Free" + id)
    except Exception as e:
        tb = e.__traceback__
        while tb.tb_next and "kitlib" not in tb.tb_next.tb_frame.f_code.co_filename:
            tb = tb.tb_next
        bad.append(f"{id} line {tb.tb_lineno}: {type(e).__name__} {e}")
LOOKS.write_text(json.dumps(looks, indent=1, sort_keys=True) + "\n")
print(f"built {len(ids) - len(bad)} of {len(ids)}")
print("\n".join(bad))
