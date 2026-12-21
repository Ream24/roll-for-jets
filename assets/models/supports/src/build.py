"""Run in Blender 5.3 from a clean scene to rebuild the seven editable support kits."""

from pathlib import Path
import sys, json, bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from airframes import ROOT
from geometry import SPEC
from designs import create
from sculpts import variant, TIERS

bpy.context.preferences.filepaths.save_version = 0


def ref(name, xyz):
    a = bpy.data.objects.new(name, None)
    a.empty_display_type = "ARROWS"
    a.empty_display_size = 0.19
    a.location = (-xyz[0], xyz[2], xyz[1])
    bpy.context.scene.collection.objects.link(a)


def build(name, q=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    kit = create(name) if q is None else variant(name, q)
    filename = name if q is None else name + "_" + (TIERS[q - 1] if q else "Wooden")
    out = ROOT if q is None else ROOT / "variants" / name
    out.mkdir(exist_ok=True, parents=True)
    bpy.context.view_layer.update()
    paint, glow, muzzle = SPEC[name]
    ref("Ref_Mount" if muzzle else "Ref_Orbit", (0, 0, 0))
    ref("Ref_Forward", (0, 0, -1))
    if muzzle:
        ref("Ref_Muzzle", muzzle)
    if name == "Drone":
        ref("Ref_Dock", muzzle)
    pieces = {}
    for o in kit:
        m = o.data.materials[0]
        rgb = [
            round((1.055 * a ** (1 / 2.4) - 0.055) * 255) for a in m.diffuse_color[:3]
        ]
        pieces[o.name] = dict(
            color=rgb,
            material="Neon"
            if o.name.endswith(("_Glow", "_Light", "_Core"))
            else "Metal"
            if o.name.endswith(("_Carbon", "_Graphite", "_Titanium"))
            else "SmoothPlastic",
            triangles=len(o.data.polygons),
        )
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type == "VIEW_3D":
                space = area.spaces.active
                space.shading.color_type = "MATERIAL"
                space.overlay.show_overlays = False
                space.region_3d.view_distance = 6.7
                space.region_3d.view_location = (0, 0, -0.65 if muzzle else 0)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(
        filepath=str(out / (filename + ".blend")), compress=True
    )
    bpy.ops.export_scene.fbx(
        filepath=str(out / (filename + ".fbx")),
        object_types={"MESH", "EMPTY"},
        axis_forward="-Y",
        axis_up="Z",
        use_triangles=True,
        bake_anim=False,
        add_leaf_bones=False,
        mesh_smooth_type="FACE",
    )
    return dict(muzzle=muzzle, kindGlow=glow, pieces=pieces)


if "--variants" in sys.argv:
    data = {}
    for name in SPEC:
        for q, t in enumerate(["Wooden"] + TIERS):
            if q == 0 and name != "Autocannon":
                continue
            key = name + "_" + t
            data[key] = build(name, q)
    (ROOT / "variants.json").write_text(json.dumps(data, indent=2) + "\n")
else:
    manifest = {name: build(name) for name in SPEC}
    (ROOT / "kits.json").write_text(json.dumps(manifest, indent=2) + "\n")
