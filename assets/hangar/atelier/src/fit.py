"""Dry-fit the game display scale from Stations.luau at the build stand."""

import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[1]


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(path))
    bpy.context.view_layer.update()


def model(scale, translation):
    verts = []
    faces = []
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        n = len(verts)
        for v in o.data.vertices:
            verts.append((o.matrix_world @ v.co) * scale + Vector(translation))
        for f in o.data.polygons:
            faces.append(tuple(k + n for k in f.vertices))
    return verts, faces


def run():
    libs = sys.argv[sys.argv.index("--") + 1 :]
    targets = {}
    for name, y, z in [
        ("BuildConsole", -16, 0.45),
        ("Gantry", 0, 0.45),
        ("BuildStand", 0, 0),
    ]:
        load(ROOT / "Stations" / (name + ".fbx"))
        targets[name] = BVHTree.FromPolygons(*model(1, (0, y, z)))
    problems = []
    for path in libs:
        root = Path(path).resolve()
        for f in sorted(root.glob("Plane_*.fbx")):
            load(f)
            v, faces = model(1.6, (0, 0, 6.5))
            tree = BVHTree.FromPolygons(v, faces)
            issues = []
            for name, other in targets.items():
                overlaps = tree.overlap(other)
                if overlaps:
                    pts = [v[k] for a, _ in overlaps for k in faces[a]]
                    issues.append(
                        (
                            name,
                            round(min(abs(p.x) for p in pts), 2),
                            round(max(abs(p.x) for p in pts), 2),
                            round(min(p.z for p in pts), 2),
                            round(max(p.z for p in pts), 2),
                        )
                    )
            print(
                "FIT",
                root.parent.name,
                f.stem,
                round(max(abs(p.x) for p in v), 2),
                round(min(p.z for p in v), 2),
                round(max(p.z for p in v), 2),
                issues or "clear",
                flush=True,
            )
            if issues:
                problems.append(f.stem)
    assert not problems, problems


if __name__ == "__main__":
    run()
