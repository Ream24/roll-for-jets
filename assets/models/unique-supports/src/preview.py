"""bl run src/preview.py OUT.png COLS ID...   lit tiles, one per weapon, on its rarity colour."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from kitlib import *
from designs import WEAPONS
RARITY = dict(Wooden="8a6242", Common="8d97a5", Uncommon="3fae5a", Rare="2f7bf0", Epic="8f3df0", Legendary="f09a18", Mythic="ec2f6b", Exotic="16a878", Chromatic="d65be8", DarkMatter="3b2a78", Godly="e8c040", Astral="3f57c8", Ethereal="4fc7b4", Infinite="35c4d8")
out, cols, ids = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
if ids == ["all"]:
    ids = list(WEAPONS)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
view = V((0.8, -1, 0.42)).normalized()
q = view.to_track_quat("Z", "Y")
R = q.inverted().to_matrix().to_4x4()
rows = -(-len(ids) // cols)


def flat(name, hexa, power):
    m = material(name, hexa, True)
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Emission Strength"].default_value = power
    b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    b.inputs["Specular IOR Level"].default_value = 0
    return m


def quad(x, y, w, h, z, m):
    me = bpy.data.meshes.new("q")
    me.from_pydata([(x + a * w / 2, y + b * h / 2, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [], [(0, 1, 2, 3)])
    me.materials.append(m)
    sc.collection.objects.link(bpy.data.objects.new("q", me))


def words(s, x, y, size, m):
    t = bpy.data.curves.new("t", "FONT")
    t.body, t.size, t.align_x, t.offset = s, size, "CENTER", 0.006
    t.materials.append(m)
    o = bpy.data.objects.new("t", t)
    o.location = (x, y, 6)
    sc.collection.objects.link(o)


white, ink = flat("txt", "ffffff", 1.0), flat("ink", "10131c", 0.25)
W, H = 5.0, 4.7
for i, id in enumerate(ids):
    x, y = (i % cols) * W, -(i // cols) * H
    title, pal, fn = WEAPONS[id]
    k = Kit(id, pal)
    fn(k)
    obs = k.build()
    P = [R @ v.co for o in obs for v in o.data.vertices]
    lo = V([min(p[a] for p in P) for a in range(3)])
    hi = V([max(p[a] for p in P) for a in range(3)])
    f = min(4.1 / (hi.x - lo.x), 3.1 / (hi.y - lo.y))
    M = Matrix.Translation((x, y + 0.35, 0)) @ Matrix.Scale(f, 4) @ Matrix.Translation(-(lo + hi) / 2) @ R
    for o in obs:
        o.matrix_world = M
    tier = id.split("_")[1]
    quad(x, y, W - 0.2, H - 0.2, -4.2, flat("b" + id, RARITY[tier], 0.75))
    quad(x, y, W - 0.42, H - 0.42, -4.1, flat("c" + id, RARITY[tier], 0.2))
    words(title, x, y - 1.72, 0.44, white)
    words(tier, x, y - 2.08, 0.24, white)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type, cam.data.ortho_scale, cam.data.clip_end = "ORTHO", max(cols * W, rows * H), 60
cam.location = ((cols - 1) * W / 2, -(rows - 1) * H / 2, 30)
sc.collection.objects.link(cam)
sc.camera = cam
for rot, e, c in (((0.6, 0.5, 0), 2.3, (1, 0.96, 0.9)), ((0.3, -1.0, 0), 1.3, (0.7, 0.82, 1)), ((-1.2, 0.2, 0), 1.6, (1, 1, 1))):
    l = bpy.data.lights.new("s", "SUN")
    l.energy, l.color, l.angle = e, c, 0.2
    o = bpy.data.objects.new("s", l)
    o.rotation_euler = rot
    sc.collection.objects.link(o)
w = bpy.data.worlds.new("w")
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.4, 0.5, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
sc.world = w
r = sc.render
r.engine, r.resolution_x, r.resolution_y = "BLENDER_EEVEE", int(cols * 380), int(rows * 380 * H / W)
sc.view_settings.view_transform = "Standard"
r.image_settings.file_format = "PNG"
r.filepath = out
bpy.ops.render.render(write_still=True)
print(out)
