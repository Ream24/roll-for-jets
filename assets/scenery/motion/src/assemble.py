"""Build the six standalone Blender scenes and rest-pose game libraries."""

import json
import re
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT.parent / "worlds/src")]
sys.dont_write_bytecode = True
from build import material
from keyframes import animate, cameras, clean, linear
from routes import KM, NAMES, THEMES, TITLES
from studio import airfield
from surfAnimals import populate
from weather import add_fx


def write(path, d):
    path.write_text(
        json.dumps(d, allow_nan=False, separators=(",", ":")).replace("],[", "],\n[")
        + "\n",
        encoding="utf8",
    )


def style(n, i):
    if any(w in n for w in ("Watercourse", "_bed", "Shore", "Floes")):
        return "Magma" if i == 4 else "River"
    if any(
        w in n
        for w in (
            "Ridge",
            "Peak",
            "Summit",
            "Rise",
            "Basalt",
            "Crater",
            "WindowRock",
            "Geode",
            "Mesa",
            "Isle",
            "Serac",
            "Obsidian",
            "Polar",
            "Foothill",
            "Quartz",
        )
    ):
        return "Mineral"
    if any(
        w in n
        for w in (
            "Sakura",
            "Blade",
            "fir",
            "Wheat",
            "Pines",
            "Palms",
            "Orchard",
            "Spruce",
            "Cactus",
        )
    ):
        return "Leaves"
    return "Solid"


def shade(m, group, i):
    if group == "Solid":
        return m
    key = m.name + "." + group
    if key in bpy.data.materials:
        return bpy.data.materials[key]
    m = m.copy()
    m.name = key
    nt = m.node_tree
    bs = nt.nodes.get("Principled BSDF")
    p = bs.inputs["Base Color"]
    a = np.array(p.default_value[:3])
    liquid = group in ("River", "Magma") and (
        a[2] > a[0] + 0.1 or (i == 4 and a[0] > 0.78)
    )
    noise = nt.nodes.new("ShaderNodeTexNoise")
    noise.location = (-930, -190)
    noise.noise_dimensions = "4D"
    noise.inputs["Scale"].default_value = 0.079 if liquid else 0.029
    noise.inputs["Detail"].default_value = 2.2
    tex = nt.nodes.new("ShaderNodeNewGeometry")
    tex.location = (-1260, -185)
    nt.links.new(tex.outputs["Position"], noise.inputs["Vector"])
    if liquid:
        bs.inputs["Roughness"].default_value = 0.23
        bs.inputs["Specular IOR Level"].default_value = 0.37
        w = noise.inputs["W"]
        for f in [1, 211]:
            w.default_value = (f - 1) * 0.012
            w.keyframe_insert(data_path="default_value", frame=f)
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.location = (-592, -230)
    lo, hi = ramp.color_ramp.elements
    lo.position = 0.24
    hi.position = 0.76
    lo.color = (*np.clip(a * (0.66 if liquid else 0.81), 0, 1), 1)
    hi.color = (*np.clip(a * (1.3 if liquid else 1.16) + 0.012, 0, 1), 1)
    if liquid and i == 4:
        lo.color = (0.5, 0.015, 0.006, 1)
        hi.color = (1, 0.55, 0.013, 1)
        nt.links.new(ramp.outputs[0], bs.inputs["Emission Color"])
    nt.links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs[0], p)
    return m


def clean_mesh(me, n):
    # Remove the old fixed plume and replace the old water glints with the animated surface.
    if "Crater" in n or "Watercourse" in n or n.endswith("_bed"):
        bm = bmesh.new()
        bm.from_mesh(me)
        remove = []
        # Select whole connected solids. A face-only height test can open a bank.
        unseen = set(bm.verts)
        while unseen:
            island = [unseen.pop()]
            for v in island:
                for e in v.link_edges:
                    w = e.other_vert(v)
                    if w in unseen:
                        unseen.remove(w)
                        island.append(w)
            z = [v.co.z for v in island]
            if ("Crater" in n and max(z) > 355) or (
                "Crater" not in n and min(z) > 0.09 and max(z) < 0.435
            ):
                remove.extend(island)
        if remove:
            bmesh.ops.delete(bm, geom=remove, context="VERTS")
        bm.to_mesh(me)
        bm.free()
    slots = [s.name.split(".")[0] for s in me.materials]
    for j, key in enumerate(slots):
        assert re.fullmatch("(Glow|Paint)_[0-9a-fA-F]{6}", key), (me.name, key)
        me.materials[j] = material(("!" if key.startswith("Glow") else "") + key[-6:])
    return slots


def export(folder, name, meshes):
    bpy.ops.object.select_all(action="DESELECT")
    temp = []
    for n, me in meshes.items():
        o = bpy.data.objects.new(n, me)
        assert o.name == n, (o.name, n)
        bpy.context.scene.collection.objects.link(o)
        o.select_set(True)
        temp.append(o)
    bpy.ops.export_scene.fbx(
        filepath=str(folder / (name + "_Kits.fbx")),
        object_types={"MESH"},
        use_selection=True,
        axis_forward="-Y",
        axis_up="Z",
        use_triangles=True,
        bake_anim=False,
        add_leaf_bones=False,
        mesh_smooth_type="FACE",
    )
    for o in temp:
        bpy.data.objects.remove(o, do_unlink=True)


def build(i):
    name = NAMES[i]
    out = ROOT / name
    out.mkdir(exist_ok=True)
    if i == 0:
        sc = airfield()
    else:
        bpy.ops.wm.open_mainfile(
            filepath=str(ROOT.parent / "worlds" / name / (name + ".blend"))
        )
        sc = bpy.context.scene
    bpy.context.preferences.filepaths.save_version = 0
    sc.frame_set(1)
    populate(sc, i)
    bpy.context.view_layer.update()
    refs = [
        o
        for o in sc.objects
        if o.type == "MESH"
        and any(c.name.startswith("Reference") for c in o.users_collection)
    ]
    objects = [o for o in sc.objects if o.type == "MESH" and o not in refs]
    lib = {}
    keys = {}
    items = []
    meta = {}
    records = []
    for o in objects:
        me = o.data
        if me not in keys:
            n = (
                me.name.split(".")[0]
                .replace("Review_", "Start_")
                .replace("_sails", "_Sails")
                .replace("<lambda>", "Sailboat")
            )
            if not n.startswith(name + "_"):
                n = name + "_" + n
            if n in lib:
                n += "_Inlet"
            assert n not in lib and re.fullmatch("[A-Za-z0-9_]+", n), n
            slots = clean_mesh(me, n)
            me.calc_loop_triangles()
            meta[n] = {
                "triangles": len(me.loop_triangles),
                "palette": slots,
                "finish": style(n, i),
            }
            lib[n] = me
            keys[me] = n
        n = keys[me]
        group = o.users_collection[0].name
        if group == "Scene Collection":
            group = "Ambient"
        if any(
            s in n
            for s in (
                "Cirrus",
                "Lantern",
                "FlightBird",
                "SunKoi",
                "Spinner",
                "Balloon",
                "Aerostat",
                "Curtain",
                "Dhow",
            )
        ):
            group = "Sky"
        o.name = f"Place {len(items) + 1:04d} · {n}"
        o["kit"] = n
        o["row"] = len(items) + 1
        x, y, z = o.location
        items.append([n, group, *clean([-x, z, y, o.scale.x, o.rotation_euler.z])])
        records.append((o, n, len(items)))
    print("ASSEMBLED", name, len(lib), len(items), flush=True)
    export(out, name, lib)
    layout = {
        "id": name,
        "name": TITLES[i],
        "startMeters": KM[i],
        "endMeters": KM[i + 1],
        "studsPerMeter": 3.5,
        "kitCount": len(lib),
        "objectCount": len(items),
        "sky": THEMES[i][6:],
        "kits": meta,
        "triangles": sum(meta[k[0]]["triangles"] for k in items),
        "materialSections": sum(len(meta[k[0]]["palette"]) for k in items),
        "fields": ["kit", "group", "X", "Y", "Z", "uniformScale", "yawRadians"],
        "instances": items,
    }
    write(out / "layout.json", layout)
    for n, me in lib.items():
        for j, m in enumerate(me.materials):
            me.materials[j] = shade(m, meta[n]["finish"], i)
    tracks = []
    events = []
    seen = set()
    for o, n, idx in records:
        animate(o, n, idx, tracks, seen)
    add_fx(sc, i, events)
    cameras(sc, i)
    linear()
    sc["review"] = (
        "Seven-second local motion study. See README for the placement and clip schema."
    )
    sc["source"] = name
    sc.frame_set(1)
    bpy.context.view_layer.update()
    sc.render.filepath = "//stills/" + name
    write(
        out / "motion.json",
        {"fps": 30, "seconds": 7, "tracks": tracks, "events": events},
    )
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (name + ".blend")), compress=True)
    print("BUILT", name, len(tracks), len(events), len(refs), flush=True)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1 :]
    for i, name in enumerate(NAMES):
        if not args or name in args:
            build(i)
