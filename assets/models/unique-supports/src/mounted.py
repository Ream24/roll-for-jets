"""bl run src/mounted.py OUT.png TIER LEFT RIGHT BELLY   three supports on a real plane, seen from below the nose."""
import json, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import *
from designs import WEAPONS
out, tier, ids = sys.argv[1], sys.argv[2], sys.argv[3:6]
A = Path(__file__).resolve().parents[3]
f = A / f"premium/models/Plane_{tier}.fbx"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.fbx_import(filepath=str(f if f.exists() else A / f"models/Plane_{tier}.fbx"))
for o in list(bpy.context.scene.objects):
    if o.name.startswith("Weapon"):
        bpy.data.objects.remove(o)
seats = json.loads((A / "models/supports/variant-seats.json").read_text())[tier]
for slot, id in zip(("Left", "Right", "Belly"), ids):
    x, y, z = seats[slot]
    k = Kit(id, WEAPONS[id][1])
    WEAPONS[id][2](k)
    k.build((-x, z, y))
sc = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.location = (11, -19, -5)
cam.rotation_euler = (V((0, -0.8, 0)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cam.data.lens = 46
sc.collection.objects.link(cam)
sc.camera = cam
for rot, e in (((0.7, 0.5, 0), 3), ((2.4, 0.5, 0), 1.6), ((1.5, 0, 0.6), 1.5)):
    l = bpy.data.lights.new("s", "SUN")
    l.energy = e
    o = bpy.data.objects.new("s", l)
    o.rotation_euler = rot
    sc.collection.objects.link(o)
w = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.5, 0.85, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
sc.world = w
sc.view_settings.view_transform = "Standard"
r = sc.render
r.engine, r.resolution_x, r.resolution_y = "BLENDER_EEVEE", 1400, 760
r.image_settings.file_format, r.filepath = "PNG", out
bpy.ops.render.render(write_still=True)
