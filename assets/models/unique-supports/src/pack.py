"""bl run src/pack.py OUT_DIR   one upload file per kind, in studs for Open Cloud (x0.01, as tools/upload/rescale_fbx.py).
Pieces keep their names (<Kind>_<Rarity>_<colour>), so server/Supports sorts them back into weapons."""
import sys
from pathlib import Path
import bpy
ROOT, OUT = Path(__file__).resolve().parents[1], Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)
for d in sorted(p for p in ROOT.iterdir() if p.is_dir() and list(p.glob("*.fbx"))):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    log, sys.stdout = sys.stdout, open("/dev/null", "w")
    for f in sorted(d.glob("*.fbx")):
        bpy.ops.import_scene.fbx(filepath=str(f))
    n = len(bpy.context.scene.objects)
    bpy.ops.export_scene.fbx(filepath=str(OUT / f"Supports_{d.name}.fbx"), global_scale=0.01, apply_unit_scale=True, object_types={"MESH"}, use_mesh_modifiers=True)
    sys.stdout = log
    print(d.name, n, "pieces", "RENAMED" if any("." in o.name for o in bpy.context.scene.objects) else "")
