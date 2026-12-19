"""Blender background preview scenes. The camera, plates and labels stay out of the FBXs."""

import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build import ROOT, light, preview
from players import MOUNTS
from rarity import BASE, TIERS, build_slot, tint
from shapes import material


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("World")
    return scene


def loadout(tiers):
    objects = []
    for slot, tier in zip(MOUNTS, tiers, strict=True):
        obj = build_slot(slot, tier)
        tint(obj, TIERS[tier], unique=True)
        objects.append(obj)
    return objects


def mixed():
    rng = random.Random(50)
    for name, tiers, below in [
        ("MixedA", ["Common", "Rare", "Mythic", "Epic", "Legendary"], False),
        ("MixedB", rng.sample(BASE, 5), True),
        ("MixedC", rng.sample(BASE, 5), False),
    ]:
        reset()
        print("MIX", name, dict(zip(MOUNTS, tiers, strict=True)), flush=True)
        preview(loadout(tiers), name, below)


def lineup(tiers, name, width):
    scene = reset()
    span = width * len(tiers)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.resolution_x = 400 * len(tiers)
    scene.render.resolution_y = round(400 * 25 / width)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.52, 0.62, 0.92, 1)
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = -0.25
    bpy.ops.object.camera_add(location=(0, 0, 55))
    cam = bpy.context.object
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = span
    bpy.ops.mesh.primitive_plane_add(size=span * 2, location=(0, 0, -3.6))
    bpy.context.object.data.materials.append(material("Intake"))
    for i, tier in enumerate(tiers):
        x = (i - (len(tiers) - 1) / 2) * width
        for obj in loadout([tier] * len(MOUNTS)):
            obj.location = (x, 1.42, 0)
        bpy.ops.object.text_add(location=(x, -9.6, 0))
        label = bpy.context.object.data
        label.body = tier.upper().replace("DARKMATTER", "DARK MATTER")
        label.size = 1.48
        label.align_x = "CENTER"
        label.align_y = "CENTER"
        label.space_character = 1.19
        label.materials.append(material("Cloud"))
        light((-0.21, -0.31, 0.73), 4, 0.72, (1, 0.9, 0.82), Vector((x, 0, 0)), width)
        light((0.26, 0.24, 0.52), 2, 0.5, (0.63, 0.8, 1), Vector((x, 0, 0)), width)
    scene.render.filepath = str(ROOT / "previews" / (name + ".png"))
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    assert bpy.app.background
    lineup(list(TIERS), "Fleet", 33)
    reset()
    preview(loadout(["Common", "DarkMatter", "Infinite", "Ethereal", "Godly"]), "CrossA")
    reset()
    preview(loadout(["Infinite", "Common", "Exotic", "Astral", "Chromatic"]), "CrossB", True)
    if "--fleet-only" not in sys.argv:
        lineup(BASE, "Lineup", 24)
        mixed()
