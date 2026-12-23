"""bl run src/sheet_shots.py OUT.png COLS PREFIX   lit picture of the shots whose name starts with PREFIX."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import *
from shots import ALL, make
import lineup
out, cols, pre = sys.argv[1], int(sys.argv[2]), sys.argv[3]
ids = [i for i in ALL if i.startswith(pre)]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
R = V((0.8, -1, 0.42)).normalized().to_track_quat("Z", "Y").inverted().to_matrix().to_4x4()
rows = -(-len(ids) // cols)
ink = material("ink", "ffffff", True)
for i, id in enumerate(ids):
    x, y = (i % cols) * 3, -(i // cols) * 3
    obs = make(id).build()
    P = [R @ v.co for o in obs for v in o.data.vertices]
    lo = V([min(p[a] for p in P) for a in range(3)]); hi = V([max(p[a] for p in P) for a in range(3)])
    f = 2.1 / max(hi.x - lo.x, hi.y - lo.y)
    for o in obs:
        o.matrix_world = Matrix.Translation((x, y + 0.2, 0)) @ Matrix.Scale(f, 4) @ Matrix.Translation(-(lo + hi) / 2) @ R
    t = bpy.data.curves.new("t", "FONT")
    t.body, t.size, t.align_x = (lineup.WEAPONS[id][0] if id in lineup.WEAPONS else id[3:]), 0.3, "CENTER"
    t.materials.append(ink)
    o = bpy.data.objects.new("t", t); o.location = (x, y - 1.3, 5); sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); cam.data.type = "ORTHO"; cam.data.ortho_scale = max(cols, rows) * 3
cam.location = ((cols - 1) * 1.5, -(rows - 1) * 1.5, 30); sc.collection.objects.link(cam); sc.camera = cam
for e, r in ((3.0, (0.5, 0.4, 0)), (1.2, (-0.6, -0.6, 0))):
    l = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); l.data.energy = e; l.rotation_euler = r; sc.collection.objects.link(l)
sc.world = bpy.data.worlds.new("w"); sc.world.color = (0.09, 0.11, 0.17)
sc.view_settings.view_transform = "Standard"
sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
sc.render.resolution_x, sc.render.resolution_y = cols * 260, rows * 260
sc.render.filepath = out
log, sys.stdout = sys.stdout, open("/dev/null", "w")
bpy.ops.render.render(write_still=True)
sys.stdout = log
