"""Preview the kits together at the placements from PR 40. Never exports scene props."""

import sys
from math import pi, sqrt
from pathlib import Path

import bpy
from mathutils import Matrix

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from build import Mesh, models, render, start


def arrange(view):
    mats = start()

    def add(name, x, y, z=0, yaw=0, scale=1):
        m = Mesh()
        models[name](m)
        before = set(bpy.context.scene.objects)
        m.finish(name, mats)
        transform = Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z") @ Matrix.Scale(scale, 4)
        bpy.context.view_layer.update()
        for o in set(bpy.context.scene.objects) - before:
            if o.name == "Door_Panel" and view != "Exterior":
                o.scale.z = 0.01
            o.matrix_world = transform @ o.matrix_world

    def label(value, x, y, z, h, mat="Light"):
        bpy.ops.object.text_add(location=(x, y, z), rotation=(pi / 2, 0, 0))
        text = bpy.context.object.data
        text.body = value
        text.align_x = "CENTER"
        text.align_y = "CENTER"
        text.size = h
        text.materials.append(mats[mat])

    add("Shell", 0, 0)
    add("Door", 0, -60.4)
    add("Frame", 0, -58)
    add("Office", 51, -40)
    add("Windsock", 50, -45, 11.76)
    label("HANGAR   01", 0, -60.2, 39.5, 5)
    label("ROLL  FOR  JETS", 0, 56.67, 33, 4.35, "Trim")
    for s in (-1, 1):
        add("Floodlight", s * 49, -61)
        for y in (-34, -10, 14, 38):
            add("HangingLamp", 16 * s, y, 4 + sqrt(46**2 - 16**2) - 9)
        for y in (-44, -22, 0):
            add("Banner", 37 * s, y, 4 + sqrt(46**2 - 37**2) - 12.5, -s * pi / 2)
    for i in range(3):
        add("Barrel", -50, -48 + i * 2.8)
    add("Crate", -51, -37)
    add("Crate", -51, -37, 4, 0.28, 0.75)
    for y in (52, 49.2):
        add("Barrel", -36, y, 0.45)
    add("ToolCart", 20, 50, 0.45)
    add("ToolWall", 22, 57.1, 2.5)
    add("CableReel", 36, 38, 0.45)
    add("BuildStand", 0, 14)
    add("Gantry", 0, 14, 0.45)
    add("BuildConsole", 0, -2, 0.45)
    add("RollPad", -25, -26, 0, pi)
    add("RollLever", -37, -35, 0.45, pi / 2)
    add("LuckyLever", -37, -17, 0.45, pi / 2)
    add("ShopCounter", 31, -32, 0.45, -pi / 2)
    add("UpgradeBench", 33, -10, 0.45, -pi / 2)
    add("LeaderboardFrame", 36, 34, 0.45, -pi / 2)
    render(view)


if __name__ == "__main__":
    assert bpy.app.background
    for v in (
        sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else ["Exterior", "Interior", "Stations"]
    ):
        arrange(v)
