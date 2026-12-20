# Prepare Astra's scenery kit libraries (assets/scenery/worlds/*/*_Kits.fbx) for a Roblox upload.
# Roblox keeps one material per imported mesh and caps a mesh at 2048 studs a side, so every kit is
#   1. split by material into "<Kit>__<Material>" pieces (Paint_<hex> / Glow_<hex>, painted in game),
#   2. cut into "<Kit>__<Material>__c<N>" chunks on a grid when a piece is wider than CELL studs,
# keeping each piece's position relative to the kit's pivot, then rescaled like rescale_fbx.py.
# blender -b --factory-startup --python-exit-code 1 -P tools/upload/split_kits.py -- OUT_DIR IN.fbx [IN.fbx ...]
import sys, os, math, bpy, bmesh

CELL = 1800.0  # studs (Blender units); well under Roblox's 2048 cap

args = sys.argv[sys.argv.index("--") + 1:]
out_dir, files = args[0], args[1:]


def split_by_material(obj):
    pieces = []
    me = obj.data
    for slot_index, slot in enumerate(obj.material_slots):
        mat = slot.material
        bm = bmesh.new()
        bm.from_mesh(me)
        drop = [f for f in bm.faces if f.material_index != slot_index]
        bmesh.ops.delete(bm, geom=drop, context="FACES")
        if not bm.faces:
            bm.free()
            continue
        for f in bm.faces:
            f.material_index = 0
        new_me = bpy.data.meshes.new(f"{obj.name}__{mat.name}")
        bm.to_mesh(new_me)
        bm.free()
        new_me.materials.append(mat)
        piece = bpy.data.objects.new(new_me.name, new_me)
        piece.matrix_world = obj.matrix_world.copy()
        bpy.context.scene.collection.objects.link(piece)
        pieces.append(piece)
    return pieces


def chunk(obj):
    # Bucket faces by the grid cell of their center, in the kit's local X/Y (Blender ground plane).
    me = obj.data
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    if max(xs) - min(xs) <= CELL and max(ys) - min(ys) <= CELL:
        return [obj]
    x0, y0 = min(xs), min(ys)
    # Cut along the grid lines first, so a single large face (a flat water slab) splits too.
    bm = bmesh.new()
    bm.from_mesh(me)
    for axis, lo, hi in ((0, x0, max(xs)), (1, y0, max(ys))):
        k = 1
        while lo + k * CELL < hi:
            co = [0.0, 0.0, 0.0]
            no = [0.0, 0.0, 0.0]
            co[axis], no[axis] = lo + k * CELL, 1.0
            geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
            res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no)
            bmesh.ops.split_edges(bm, edges=[e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
            k += 1
    bm.to_mesh(me)
    bm.free()
    me.update()
    cells = {}
    for poly in me.polygons:
        c = poly.center
        key = (int((c.x - x0) // CELL), int((c.y - y0) // CELL))
        cells.setdefault(key, []).append(poly.index)
    out = []
    for n, (key, faces) in enumerate(sorted(cells.items())):
        keep = set(faces)
        bm = bmesh.new()
        bm.from_mesh(me)
        bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.index not in keep], context="FACES")
        new_me = bpy.data.meshes.new(f"{obj.name}__c{n}")
        bm.to_mesh(new_me)
        bm.free()
        for m in me.materials:
            new_me.materials.append(m)
        piece = bpy.data.objects.new(new_me.name, new_me)
        piece.matrix_world = obj.matrix_world.copy()
        bpy.context.scene.collection.objects.link(piece)
        out.append(piece)
    bpy.data.objects.remove(obj)
    return out


for path in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=path)
    kits = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    count, widest = 0, 0.0
    for kit in kits:
        for piece in split_by_material(kit):
            for c in chunk(piece):
                count += 1
                widest = max(widest, c.dimensions.x, c.dimensions.y, c.dimensions.z)
        bpy.data.objects.remove(kit)
    sub = os.path.basename(os.path.dirname(path))
    out = os.path.join(out_dir, sub, os.path.basename(path))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=out, global_scale=0.01, apply_unit_scale=True,
                             object_types={"MESH"}, use_mesh_modifiers=True)
    print("WROTE", out, "pieces", count, "widest", round(widest, 1))
