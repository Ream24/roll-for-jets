"""Seat all support kinds clear of the flush wing boosts."""

import bpy, sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent.resolve()))
from airframes import ROOT, TIERS


def boost(t):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.fbx_import(filepath=str(ROOT.parent / f"Boost_{t}.fbx"))
    bpy.context.view_layer.update()
    return [o for o in bpy.context.selected_objects if o.type == "MESH"]


from airframes import surface, seat, load, shapes, nearby, cast
import json


def fits():
    bank = shapes()
    result = {}
    for t in TIERS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obs = load(t)
        wing = surface(obs, ["Wings"])
        if t == "Common":
            # Narrow trainer wing. Look forward of the leading edge of the boosters.
            extra = []
            for b in TIERS:
                extra.extend(boost(b))
            from mathutils.bvhtree import BVHTree
            from mathutils import Vector

            vs, fs = nearby(extra, 2.45)
            for x in (2.5, 2.4, 2.3, 2.2, 2.1, 2.65, 2.8):
                test = (*nearby(obs, x), bank)
                for cy in (-1.6, -1.9, -2.1, -2.35, -2.5, -2.74):
                    try:
                        pos = seat(wing, x, cy, True, test)
                    except ValueError:
                        continue
                    _, h, y = pos["offset"]
                    shift = Vector((x, y, h))
                    if bank.overlap(BVHTree.FromPolygons([p - shift for p in vs], fs)):
                        continue
                    if pos["samples"] >= 15:
                        result[t] = pos
                        print("TRAINER", pos, flush=True)
                        break
                if t in result:
                    break
            assert t in result
            continue
        for x in [7.69, 7.44, 7.21, 6.99, 6.71, 6.42, 6.15, 5.91, 5.72]:
            try:
                pos = seat(wing, x, 1.9, True, (*nearby(obs, x), bank))
                if pos["samples"] < 15:
                    continue
                print("OUT", t, x, pos, flush=True)
                result[t] = pos
                break
            except ValueError:
                pass
        if t not in result:
            print("MISSED", t, flush=True)
    (ROOT / "outboard.json").write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    fits()
