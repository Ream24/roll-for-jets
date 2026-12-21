"""Blender Cycles orthographic material sheets and fitted aircraft views."""

import bpy, sys, json, math, re
from pathlib import Path
from mathutils import Vector, Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent.resolve()))
from airframes import ROOT, load, surface, TIERS
from geometry import SPEC, mat, rgb

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
args = sys.argv[sys.argv.index("--") + 1 :]
mode = args[0]
sc.render.engine = "CYCLES"
sc.cycles.samples = int(args[2]) if len(args) > 2 else 8
sc.cycles.max_bounces = 3
sc.cycles.use_denoising = True
sc.render.resolution_percentage = int(args[1]) if len(args) > 1 else 100
sc.render.resolution_x = 1920
sc.render.resolution_y = 1180
sc.world = bpy.data.worlds.new("Blue hour")
sc.world.color = (0.38, 0.46, 0.59)
sc.view_settings.view_transform = "Khronos PBR Neutral"
sc.view_settings.look = "None"


def obj(name, data, p):
    o = bpy.data.objects.new(name, data)
    sc.collection.objects.link(o)
    o.location = p
    return o


def studio(v, width):
    global right, up, normal, cam
    normal = Vector(v).normalized()
    cam = obj("Product", bpy.data.cameras.new("Product"), normal * 45)
    cam.rotation_euler = (-normal).to_track_quat("-Z", "Y").to_euler()
    right = cam.rotation_euler.to_matrix().col[0].copy()
    up = cam.rotation_euler.to_matrix().col[1].copy()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = width
    sc.camera = cam

    def softbox(x, y, z, power, color, size):
        p = normal * z + right * x + up * y
        o = obj("Softbox", bpy.data.lights.new("Softbox", "AREA"), p)
        o.rotation_euler = (-p).to_track_quat("-Z", "Y").to_euler()
        o.data.energy = power
        o.data.shape = "DISK"
        o.data.size = size
        o.data.color = color

    softbox(-7, 9, 10, 2050, (1, 0.935, 0.85), 9)
    softbox(7, 4, -4, 3100, (0.59, 0.77, 1), 8)
    softbox(6, -8, 6, 920, (0.71, 0.89, 1), 7)
    rect(0, 0, width * 1.1, width, "111c2c", -12)


def emissive(c):
    m = bpy.data.materials.new("Ink")
    m.use_nodes = True
    n = m.node_tree.nodes
    em = n.new("ShaderNodeEmission")
    em.inputs[0].default_value = rgb(c)
    m.node_tree.links.new(em.outputs[0], n.get("Material Output").inputs[0])
    m.cycles.emission_sampling = "NONE"
    return m


def rect(x, y, w, h, c, z=6):
    bpy.ops.mesh.primitive_cube_add(size=1, location=right * x + up * y + normal * z)
    o = bpy.context.object
    o.rotation_euler = cam.rotation_euler
    o.scale = (w, h, 0.002)
    o.data.materials.append(emissive(c))
    o.visible_shadow = False


p = Path("C:/Windows/Fonts")


def label(s, x, y, size, c="ffffff", align="LEFT", bold=True):
    d = bpy.data.curves.new("Type", "FONT")
    d.body = s
    d.align_x = align
    d.align_y = "CENTER"
    d.size = size
    font = p / ("arialbd.ttf" if bold else "arial.ttf")
    if font.exists():
        d.font = bpy.data.fonts.load(str(font), check_existing=True)
    o = obj(s, d, right * x + up * y + normal * 6.2)
    o.rotation_euler = cam.rotation_euler
    d.materials.append(emissive(c))
    o.visible_shadow = False


def kit(name, pos, scale=1):
    with bpy.data.libraries.load(str(ROOT / (name + ".blend"))) as (src, dst):
        dst.objects = [x for x in src.objects if not x.startswith("Ref_")]
    for ob in dst.objects:
        sc.collection.objects.link(ob)
        ob.location = pos
        ob.scale = (scale,) * 3


def grid():
    rear = mode == "Chase"
    studio((7.5, 9 if rear else -8, -4.9), 16.6)
    label("ROLL FOR JETS", -7.76, 4.52, 0.265, "7ee3ff")
    label("SUPPORTS", -7.8, 3.98, 0.70)
    label(
        "02   /   CHASE VIEW" if rear else "01   /   MOUNTED KITS",
        7.76,
        4.17,
        0.304,
        "c4d6ed",
        "RIGHT",
    )
    rect(0, 3.477, 15.51, 0.012, "45627d")
    for i, name in enumerate(list(SPEC)[:6]):
        x = (i % 3 - 1) * 5.27
        y = 1.786 - (i // 3) * 4.07
        rect(x, y - 0.434, 5.055, 3.845, "1c2d42", -9)
        tier = ["Epic", "Astral", "Infinite", "DarkMatter", "Exotic", "Godly"][i]
        spec = json.loads((ROOT / "finishes.json").read_text())[name + "_" + tier]
        place(name, tier, x, y, 1.00 if name != "Drone" else 1.15)
        rect(x - 2.19, y - 1.947, 0.064, 0.305, spec["tint"])
        label(spec["name"], x - 2.03, y - 1.94, 0.322)
        label(tier.upper(), x + 2.17, y - 1.95, 0.208, spec["tint"], "RIGHT")


def jet(t):
    obs = load(t)
    if mode == "Boosted":
        from boosts import boost

        obs.extend(boost(t))
    palette = json.loads((ROOT.parent / "materials.json").read_text())
    for o in obs:
        key = re.sub(r"\d+$", "", o.name.split("_")[-1].split(".")[0])
        color = bytes(palette.get(key, dict(color=[85, 99, 124]))["color"]).hex()
        color = {
            "Paint": "9ff3ff" if t == "Ethereal" else "2f7cf6",
            "Glow": "7edffc",
            "Light": "83efff",
            "White": "c5d2e7",
        }.get(key, color)
        if mode == "Boosted" and key in ("Paint", "Glow"):
            color = "e69500"
        o.data.materials.clear()
        o.data.materials.append(mat(key, color, 0.4 if key == "Glow" else 0, 0.26))
    return obs


def finishes():
    sc.render.resolution_x = 2160
    sc.render.resolution_y = 3294
    studio((8, -8, -4), 25.925)
    rect(0, 0, 19, 29, "111c2c", -11)
    label("ROLL FOR JETS", -8, 12.42, 0.253, "7ee3ff")
    label("SUPPORT EVOLUTION", -8, 11.947, 0.55)
    label("78 DESIGNS    /    13 TIERS", 8, 12.1, 0.263, "c4d6ed", "RIGHT")
    data = json.loads((ROOT / "finishes.json").read_text())
    tiers = [
        q.split("_")[1] for q in data if q.startswith("Autocannon_") and data[q]["tint"]
    ]
    for j, k in enumerate(
        ["AUTOCANNON", "MISSILES", "LASER", "FLAK", "DRONE", "POINT DEFENSE"]
    ):
        label(k, -5.64 + j * 2.445, 11.205, 0.211, "8aa8c3", "CENTER")
    for i, t in enumerate(tiers):
        y = 10.14 - i * 1.72
        c = data["Autocannon_" + t]["tint"]
        rect(0, y - 0.128, 16.2, 1.654, "1c2d42" if i % 2 == 0 else "18283a", -8)
        rect(-7.93, y - 0.12, 0.056, 0.75, c)
        label(t.replace("DarkMatter", "Dark Matter"), -7.81, y - 0.107, 0.169, c)
        for j, n in enumerate(list(SPEC)[:6]):
            x = -5.64 + j * 2.445
            item = data[n + "_" + t]
            label(item["name"], x, y - 0.76, 0.156, "e0edff", "CENTER")
            place(n, t, x, y, 0.438)
    label("STARTER", -8, -12.237, 0.20, "93adc8")
    label("Slingshot   /   Wooden", -6.64, -12.235, 0.202)
    place("Autocannon", "Wooden", 5.38, -12.125, 0.43)


def place(n, t, x, y, s, mono=False):
    old = set(sc.objects)
    kit("variants/" + n + "/" + n + "_" + t, (0, 0, 0), s)
    obs = set(sc.objects) - old
    points = [Vector(p) * s for o in obs for p in o.bound_box]

    def mid(axis):
        a = [axis.dot(v) for v in points]
        return (min(a) + max(a)) / 2

    pos = right * (x - mid(right)) + up * (y - mid(up))
    for ob in obs:
        ob.location = pos
        if mono:
            ob.data.materials[0] = mat("Clay", "c6d6e5", 0, 0.17)


def lineup():
    mono = mode == "Silhouettes"
    sc.render.resolution_y = 1320
    studio((9, -8, -4.75), 18)
    data = json.loads((ROOT / "finishes.json").read_text())
    label("ROLL FOR JETS     /     SUPPORTS", -8.42, 5.75, 0.254, "72daff")
    label("Silhouette study" if mono else "Rarity progression", -8.47, 5.147, 0.676)
    tiers = ["Common", "Rare", "Mythic", "Infinite"]
    families = (
        ["Autocannon", "Missiles", "Laser", "Drone"]
        if not mono
        else ["Autocannon", "Flak", "Drone", "PointDefense"]
    )
    for i, t in enumerate(tiers):
        c = "d6e6f4" if mono else data["Laser_" + t]["tint"]
        x = -6.414 + i * 4.28
        label(t.upper(), x, 4.432, 0.302, c, "CENTER")
        rect(x, 4.10, 4.075, 0.037, c)
        for j, n in enumerate(families):
            y = 2.981 - j * 2.519
            rect(x, y - 0.147, 4.075, 2.38, "1a2a3e", -8)
            place(n, t, x, y, 0.711 if n != "Drone" else 0.79, mono)
            label(data[n + "_" + t]["name"], x, y - 1.024, 0.229, "c5d6e7", "CENTER")


def orbit():
    studio((6, -8, 5), 5.6)
    kit("variants/FreeDrone/FreeDrone_Infinite", right * 0.43 - up * 0.18, 1.38)
    label("ROLL FOR JETS", -2.57, 1.439, 0.10, "7ee3ff")
    label("INFINITY WARDEN", -2.57, 1.18, 0.233)
    label("ORBIT    /    CENTER PIVOT", -2.57, -1.471, 0.102, "abc5da")


def matched(n, pos, col):
    t = {"9ff3ff": "Ethereal", "2f7cf6": "Rare", "e69500": "Legendary"}[col]
    kit("variants/" + n + "/" + n + "_" + t, pos)


def mounted():
    show = mode == "Showcase"
    t = "Ethereal" if show else ("Legendary" if mode == "Boosted" else "Rare")
    obs = jet(t)
    width = 31.5 if show else 23.8
    studio(
        (0.35, -8, -16)
        if show
        else ((5, -14, -9) if mode == "Boosted" else (8, 16, -6)),
        width,
    )
    if show:
        cam.location += up * 1.93
    wing = surface(obs, ["Wings"])
    if show:
        from airframes import seat

        for n, x in zip(
            ["Laser", "Missiles", "Autocannon", "PointDefense", "Flak", "Drone"],
            [-8.48, -5.93, -3.3, 3.3, 5.93, 8.48],
        ):
            _, h, y = seat(wing, x, 0, True)["offset"]
            matched(n, Vector((x, y, h)), "9ff3ff")
    elif mode == "Boosted":
        x, h, y = json.loads((ROOT / "outboard.json").read_text())[t]["offset"]
        matched("Autocannon", Vector((-x, y, h)), "e69500")
        matched("Missiles", Vector((x, y, h)), "e69500")
        x, h, y = json.loads((ROOT / "seats.json").read_text())[t]["Belly"]["offset"]
        matched("PointDefense", Vector((-x, y, h)), "e69500")
    else:
        seats = json.loads((ROOT / "seats.json").read_text())[t]
        for n, at in [("Missiles", "Left"), ("Laser", "Right"), ("Flak", "Belly")]:
            x, h, y = seats[at]["offset"]
            matched(n, Vector((-x, y, h)), "2f7cf6")
    label("ROLL FOR JETS", -width * 0.467, width * 0.271, 0.421, "7ee3ff")
    label(
        "ALL SIX SUPPORTS"
        if show
        else ("SUPPORTS + BOOSTS" if mode == "Boosted" else "THREE MOUNTS"),
        -width * 0.467,
        width * 0.239,
        0.67,
    )
    label(
        "ETHEREAL    /    DISPLAY FIT"
        if show
        else (
            "LEGENDARY    /    FLIGHT FIT"
            if mode == "Boosted"
            else "RARE    /    FLIGHT FIT"
        ),
        width * 0.466,
        width * 0.26,
        0.394,
        "bbd1ea",
        "RIGHT",
    )


if mode in ("Progression", "Silhouettes"):
    lineup()
elif mode in ("Catalog", "Chase"):
    grid()
elif mode in ("Showcase", "Mounted", "Boosted"):
    mounted()
elif mode == "Finishes":
    finishes()
elif mode == "FreeDrone":
    orbit()
sc.render.filepath = str(ROOT / "previews" / (mode + ".png"))
bpy.ops.render.render(write_still=True)
