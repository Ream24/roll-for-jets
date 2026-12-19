# Rescale Astra's centimetre FBX kits to studs for Open Cloud upload (Roblox caps meshes at 2048).
# blender -b --factory-startup --python-exit-code 1 -P tools/upload/rescale_fbx.py -- OUT_DIR IN.fbx [IN.fbx ...]
import sys, os, bpy

args = sys.argv[sys.argv.index("--") + 1:]
out_dir, files = args[0], args[1:]
os.makedirs(out_dir, exist_ok=True)
for path in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=path)
    sub = os.path.basename(os.path.dirname(path))
    out = os.path.join(out_dir, sub, os.path.basename(path))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=out, global_scale=0.01, apply_unit_scale=True,
                             object_types={'MESH', 'EMPTY'}, use_mesh_modifiers=True)
    print("WROTE", out)
