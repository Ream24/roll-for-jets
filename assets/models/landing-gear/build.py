"""bl run build.py UPLOAD_DIR   the takeoff's landing gear: LandingGear.blend/.fbx here, and the upload copy in studs (x0.01).

Pieces are named Gear_<group>_<colour>; client/Launch/Gear moves the groups. Nose -Y, up +Z, studs:
  Leg       hangs from the hinge at the origin, 1.6 long; stretched to reach
  FootMain  axle at the origin: fork, piston (slides in the leg), torque link
  FootNose  the same for the steered nose wheels, with the landing light
  Wheel     axle along X at the origin, radius 0.62
  Door      hinge edge at the origin, reaching +X 1 and along Y 1; stretched"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from kitlib import *

bpy.ops.wm.read_factory_settings(use_empty=True)
k = Kit("Gear", {"steel": "5A6270", "dark": "2F3540", "chrome": "D7DDE6", "accent": "F08A24", "tire": "1D1F24", "hub": "C9D1DC", "panel": "FFFFFF", "glow": "FFF3C4"})
k.fitted = True
X = lambda c, x0, x1, r, y=0, z=0, n=10: k.sweep(c, [(x0, y, z), (x1, y, z)], r, n)
Z = lambda c, z0, z1, r, x=0, y=0, n=10: k.sweep(c, [(x, y, z0), (x, y, z1)], r, n)

k.layer = "Leg_"
X("steel", -0.42, 0.42, 0.17)
for s in (-1, 1):
    X("dark", s * 0.42, s * 0.52, 0.22)
    k.plate("steel", [(0.05, 0), (0.4 * s, 0.05), (0.4 * s, -0.14), (0.14 * s, -0.75), (0.05, -0.75)], 0.12, x=(1, 0, 0))
Z("steel", 0, -1.6, 0.21)
Z("accent", -1.36, -1.6, 0.28)
Z("dark", -0.8, -0.92, 0.26)
Z("dark", -0.3, -0.95, 0.09, y=0.3, n=8)          # the retraction jack on the back
Z("chrome", -0.9, -1.45, 0.05, y=0.3, n=8)
for z in (-0.36, -1.42):
    k.box("dark", (0, 0.22, z), (0.16, 0.26, 0.12), 0.03)
k.loop("dark", [(0.2, -0.12, -0.2), (0.27, -0.16, -0.7), (0.22, -0.18, -1.3), (0.2, -0.12, -1.3), (0.23, -0.12, -0.7), (0.17, -0.1, -0.2)], 0.025, 4)

k.layer = "FootMain_"
Z("chrome", 0.7, 2.0, 0.145)
k.box("steel", (0, 0, 0.8), (0.86, 0.34, 0.26), 0.07)
for s in (-1, 1):
    k.hull("steel", [(s * a, b, c) for a in (0.31, 0.43) for b, c in ((-0.14, 0.82), (0.14, 0.82), (-0.12, 0.0), (0.12, 0.0), (0, -0.13))])
    X("accent", s * 0.43, s * 0.49, 0.13)
X("dark", -0.44, 0.44, 0.075)
for a, b in (((0, -0.2, 0.86), (0, -0.46, 1.16)), ((0, -0.46, 1.16), (0, -0.2, 1.46))):   # torque link
    for s in (-0.09, 0.09):
        k.sweep("steel", [(s, a[1], a[2]), (s, b[1], b[2])], 0.045, 5)
X("dark", -0.15, 0.15, 0.065, y=-0.46, z=1.16, n=8)
k.ring("steel", (0, 0, 1.46), 0.23, 0.14, 0.12, 10, axis=(0, 0, 1))
k.box("steel", (0, -0.2, 1.46), (0.24, 0.14, 0.12), 0.03)

k.layer = "FootNose_"
Z("chrome", 0.45, 2.0, 0.14)
Z("steel", -0.05, 0.55, 0.19)
X("steel", -0.4, 0.4, 0.1)
Z("accent", 0.55, 0.68, 0.24)
for a, b in (((0, 0.18, 0.5), (0, 0.44, 0.85)), ((0, 0.44, 0.85), (0, 0.18, 1.2))):
    for s in (-0.08, 0.08):
        k.sweep("steel", [(s, a[1], a[2]), (s, b[1], b[2])], 0.04, 5)
k.ring("steel", (0, 0, 1.2), 0.22, 0.135, 0.12, 10, axis=(0, 0, 1))
k.box("steel", (0, 0.18, 1.2), (0.22, 0.12, 0.12), 0.03)
k.lathe("dark", [(-0.36, 0.2), (-0.12, 0.13)], z=0.92, n=10)   # landing light
k.lathe("glow", [(-0.4, 0.15), (-0.33, 0.17)], z=0.92, n=10)

k.layer = "Wheel_"
k.sweep("tire", [(x, 0, 0) for x in (-0.22, -0.19, -0.1, -0.045, -0.03, 0.03, 0.045, 0.1, 0.19, 0.22)], [0.44, 0.57, 0.62, 0.62, 0.58, 0.58, 0.62, 0.62, 0.57, 0.44], 20)
for s in (-1, 1):
    k.ring("hub", (s * 0.225, 0, 0), 0.41, 0.31, 0.05, 20, axis=(1, 0, 0))
    X("dark", s * 0.2, s * 0.226, 0.33, n=20)
    X("accent", s * 0.2, s * 0.29, 0.1, n=8)
    for i in range(5):
        a = tau * i / 5
        d, e = V((0, cos(a), sin(a))), V((0, -sin(a), cos(a)))
        k.hull("hub", [V((s * x, 0, 0)) + d * r + e * w * q for x in (0.215, 0.25) for r, w in ((0.07, 0.075), (0.34, 0.05)) for q in (-1, 1)])

k.layer = "Door_"
k.box("panel", (0.5, 0, 0), (1, 1, 0.09), 0.03)
k.box("dark", (0.5, 0, 0.055), (0.86, 0.9, 0.03), 0.01)

obs = k.build()
tris = sum(len(o.data.polygons) for o in obs)
log, sys.stdout = sys.stdout, open("/dev/null", "w")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "LandingGear.blend"))
bpy.ops.export_scene.fbx(filepath=str(HERE / "LandingGear.fbx"), object_types={"MESH"}, apply_unit_scale=True)
bpy.ops.export_scene.fbx(filepath=str(Path(sys.argv[1]) / "LandingGear.fbx"), global_scale=0.01, apply_unit_scale=True, object_types={"MESH"}, use_mesh_modifiers=True)
# a picture of one main and one nose leg, put together
sys.stdout = log
print(len(obs), "pieces", tris, "tris", [o.name for o in obs])
for o in list(obs):
    g = o.name.split("_")[1]
    put = {"Leg": [(0, 3.1), (3, 2.9)], "FootMain": [(0, 0.62)], "FootNose": [(3, 0.5)], "Wheel": [(0, 0.62), (2.72, 0.5), (3.28, 0.5)], "Door": [(0.6, 3.2)]}[g]
    for i, (x, z) in enumerate(put):
        c = o if i == 0 else o.copy()
        if i: bpy.context.collection.objects.link(c)
        c.location = (x, 0, z)
        if g == "Wheel" and x: c.scale = (0.7, 0.8, 0.8)
        if g == "Leg": c.scale = (1, 1, 1)
        if g == "Door": c.rotation_euler = (0, 1.3, 0); c.scale = (1, 2.4, 1)
sys.stdout = open("/dev/null", "w")
bpy.ops.export_scene.fbx(filepath=str(Path(sys.argv[1]).parent.parent / "gear-assembled.fbx"), object_types={"MESH"}, apply_unit_scale=True)
