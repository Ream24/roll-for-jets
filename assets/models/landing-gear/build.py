"""bl run build.py UPLOAD_DIR PREVIEW.fbx   the takeoff's landing gear: LandingGear.blend/.fbx here, and the upload copy in studs (x0.01).

Built like a fighter's: straight legs, one wheel each, the main wheels on a stub axle beside their leg.
Pieces are named Gear_<group>_<colour>; client/Launch/Gear moves the groups. Nose -Y, up +Z, studs:
  LegMain, LegNose    hang from the hinge at the origin, 1.6 long; stretched to reach
  FootMain, FootNose  axle height at the origin: piston (slides in the leg), torque link, the nose's one-armed fork
  Axle                from the main leg (origin) along +X to its wheel, 0.44 away
  WheelMain           axle along X at the origin, radius 0.62
  WheelNose           radius 0.5
  Brace               a strut from the origin up Z, 1 long; stretched between hull and leg
  Door                hinge edge at the origin, reaching +X 1 and along Y 1; stretched"""
import sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from kitlib import *

bpy.ops.wm.read_factory_settings(use_empty=True)
k = Kit("Gear", {"white": "DDE1E6", "steel": "7C8591", "dark": "30353D", "chrome": "E4E9EF", "tire": "17181B", "hub": "C4CAD2", "panel": "FFFFFF", "glow": "FFF6DC"})
k.fitted = True
X = lambda c, x0, x1, r, y=0, z=0, n=12: k.sweep(c, [(x0, y, z), (x1, y, z)], r, n)
Z = lambda c, z0, z1, r, x=0, y=0, n=12: k.sweep(c, [(x, y, z0), (x, y, z1)], r, n)


def leg(name, r, wide):
    k.layer = name + "_"
    X("white", -wide, wide, r * 0.95)                               # trunnion
    for s in (-1, 1):
        X("dark", s * wide, s * (wide + 0.07), r * 0.75)
    k.sweep("white", [(0, 0, 0), (0, 0, -0.3), (0, 0, -0.45), (0, 0, -1.6)], [r * 1.3, r * 1.25, r, r], 12)
    Z("steel", -1.48, -1.6, r * 1.18)                               # gland nut
    Z("steel", -0.86, -0.93, r * 1.1)
    k.box("white", (0, 0, -0.95), (r * 0.9, r * 2.9, 0.22), 0.04)   # brace lug
    k.sweep("dark", [(r * 0.8, r * 0.75, -0.15), (r * 0.85, r * 0.8, -0.9), (r * 0.8, r * 0.75, -1.5)], 0.028, 5)  # brake line


def scissors(r, y0, low, high, s=1):
    mid = (low + high) / 2
    for a, b in ((low, mid), (mid, high)):
        k.hull("steel", [(x, y, z) for x in ((-0.055, 0.055) if a == low else (-0.042, 0.042)) for y, z in ((s * y0 * (1 if a == low else 2.1), a - 0.045), (s * y0 * (1 if a == low else 2.1), a + 0.045), (s * y0 * (2.1 if a == low else 1), b - 0.045), (s * y0 * (2.1 if a == low else 1), b + 0.045))])
    X("dark", -0.09, 0.09, 0.05, y=s * y0 * 2.1, z=mid, n=8)


leg("LegMain", 0.2, 0.3)
leg("LegNose", 0.17, 0.3)

k.layer = "FootMain_"
Z("chrome", 0.25, 1.7, 0.135)
k.sweep("white", [(0, 0, -0.2), (0, 0, -0.14), (0, 0, 0.26), (0, 0, 0.34)], [0.12, 0.19, 0.19, 0.16], 12)
scissors(0.135, -0.19, 0.2, 0.72)

k.layer = "Axle_"
X("white", 0.05, 0.24, 0.15)
X("steel", 0.18, 0.5, 0.1)
X("dark", 0.2, 0.3, 0.33, n=20)                                     # brake pack

k.layer = "FootNose_"
Z("chrome", 0.72, 1.9, 0.115)
Z("white", 0.62, 0.8, 0.17)
k.hull("white", [(x, y, z) for x, z in ((-0.14, 0.76), (-0.14, 0.62), (0.34, 0.66), (0.34, 0.5), (0.24, 0.5)) for y in (-0.12, 0.12)])
k.hull("white", [(x, y, z) for x in (0.23, 0.34) for y, z in ((-0.13, 0.62), (0.13, 0.62), (-0.1, 0.0), (0.1, 0.0), (0, -0.12))])
X("steel", -0.16, 0.38, 0.075)
scissors(0.115, 0.17, 0.8, 1.2)
for s in (-1, 1):                                                   # taxi and landing lights
    k.lathe("dark", [(-0.3, 0.13), (-0.12, 0.09)], x=s * 0.17, z=1.02, n=12)
    k.lathe("glow", [(-0.32, 0.1), (-0.28, 0.11)], x=s * 0.17, z=1.02, n=12)
k.box("dark", (0, -0.13, 1.02), (0.4, 0.07, 0.08), 0.02)


def wheel(name, R, half):
    k.layer = name + "_"
    a, b = half, R
    k.sweep("tire", [(x * a, 0, 0) for x in (-1, -0.96, -0.72, -0.4, -0.34, -0.28, 0.28, 0.34, 0.4, 0.72, 0.96, 1)],
            [b * q for q in (0.62, 0.82, 0.965, 1, 0.965, 1, 1, 0.965, 1, 0.965, 0.82, 0.62)], 28)
    for s in (-1, 1):
        k.ring("hub", (s * a * 0.98, 0, 0), b * 0.64, b * 0.56, a * 0.2, 28, axis=(1, 0, 0))       # rim
        k.sweep("hub", [(s * a * q, 0, 0) for q in (0.9, 1.03, 1.12)], [b * 0.55, b * 0.53, b * 0.26], 28)   # solid disc
        X("steel", s * a * 1.0, s * a * 1.24, b * 0.16)                                           # hub cap
        for i in range(8):
            w = tau * i / 8
            X("dark", s * a * 0.95, s * a * 1.12, b * 0.042, y=cos(w) * b * 0.37, z=sin(w) * b * 0.37, n=6)


wheel("WheelMain", 0.62, 0.22)
wheel("WheelNose", 0.5, 0.17)

k.layer = "Brace_"
Z("white", 0.0, 1.0, 0.075, n=10)
Z("steel", 0.44, 0.56, 0.1, n=10)

k.layer = "Door_"
k.box("panel", (0.5, 0, 0), (1, 1, 0.07), 0.025)
k.box("white", (0.5, 0, 0.045), (0.88, 0.94, 0.03), 0.01)

obs = k.build()
tris = sum(len(o.data.polygons) for o in obs)
log, sys.stdout = sys.stdout, open("/dev/null", "w")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "LandingGear.blend"))
bpy.ops.export_scene.fbx(filepath=str(HERE / "LandingGear.fbx"), object_types={"MESH"}, apply_unit_scale=True)
bpy.ops.export_scene.fbx(filepath=str(Path(sys.argv[1]) / "LandingGear.fbx"), global_scale=0.01, apply_unit_scale=True, object_types={"MESH"}, use_mesh_modifiers=True)
sys.stdout = log
print(len(obs), "pieces", tris, "tris")
if len(sys.argv) > 2:   # one main and one nose leg put together, to look at
    sys.stdout = open("/dev/null", "w")
    PUT = {"LegMain": (0, 0, 2.55), "FootMain": (0, 0, 0.62), "Axle": (0, 0, 0.62), "WheelMain": (0.44, 0, 0.62),
           "LegNose": (3, 0, 2.75), "FootNose": (3, 0, 0.5), "WheelNose": (3, 0, 0.5)}
    for o in list(obs):
        g = o.name.split("_")[1]
        if g in PUT:
            o.location = PUT[g]
        elif g == "Brace":
            for i, (x, z, y, l) in enumerate(((0, 1.6, 0, 1.2), (3, 1.8, 0, 1.2))):
                c = o if i == 0 else o.copy()
                if i: bpy.context.collection.objects.link(c)
                c.location = (x, y, z); c.rotation_euler = (0.75, 0, 0); c.scale = (1, 1, l)
        else:
            bpy.data.objects.remove(o)
    bpy.ops.export_scene.fbx(filepath=sys.argv[2], object_types={"MESH"}, apply_unit_scale=True)
