"""Motion clip utilities. All keyframes are baked and work with script execution disabled."""

from math import cos, sin

import bpy
import numpy as np
from breach import CONTACTS, JUMPS, pose
from mathutils import Matrix, Vector
from surfAnimals import movement

F = np.diag([-1, -1, 1, 1]).astype("f")
XYZ = np.array([-1, -1, 1])
# Blender X,Y,Z to game -X,Z,Y. The basis change preserves handedness.
R = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0]])
FPS = 30
LAST = 211


def clean(a):
    return [round(float(v), 5) for v in a]


def world(p):
    return clean([p[0], p[2], -p[1]])


def vertices(mesh):
    a = np.empty(3 * len(mesh.vertices), "f")
    mesh.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def keyed(o, frames):
    """Absolute poses at evenly spaced sample times."""
    for frame, pts in frames:
        key = o.shape_key_add(name=f"Frame {frame:03}", from_mix=False)
        keys = o.data.shape_keys
        keys.use_relative = False
        key.interpolation = "KEY_LINEAR"
        key.data.foreach_set("co", np.ascontiguousarray(pts, dtype="f").ravel())
        keys.eval_time = key.frame
        keys.keyframe_insert(data_path="eval_time", frame=frame)


def linear():
    for a in bpy.data.actions:
        for layer in a.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for fc in bag.fcurves:
                        for k in fc.keyframe_points:
                            k.interpolation = "LINEAR"


def key_transform(o, frames):
    o.rotation_mode = "QUATERNION"
    prev = None
    for fr, location, rot in frames:
        if prev is not None and rot.dot(prev) < 0:
            rot.negate()
        prev = rot.copy()
        o.location = location
        o.rotation_quaternion = rot
        for prop in ["location", "rotation_quaternion"]:
            o.keyframe_insert(data_path=prop, frame=fr)


def dolphin(o, j, idx, tracks):
    x, y, a, start, duration, span, height, scale = JUMPS[j]
    loc = np.array(o.location)
    pts = vertices(o.data) * XYZ

    def positions():
        for f in range(1, LAST + 1):
            t = np.clip((f - 1) / FPS, start - 0.32, start + duration + 0.38)
            yield f, pose(pts, j, t) * XYZ - loc

    keyed(o, positions())
    tracks.append(
        {
            "row": idx,
            "kind": "breach",
            "origin": [x, 0, -y],
            "yaw": a,
            "start": start,
            "seconds": duration,
            "span": span,
            "rise": height,
            "scale": scale,
            "contacts": [
                {
                    "entering": landing,
                    "seconds": round(t, 6),
                    "position": world([xx, yy, 0]),
                }
                for k, landing, t, xx, yy in CONTACTS
                if k == j
            ],
        }
    )


def animate(o, n, idx, tracks, seen):
    if "Spinner" in n:
        dolphin(o, int(n[-1]), idx, tracks)
        return
    if any(
        v in n
        for v in [
            "SunKoi",
            "FlightBird",
            "Sails",
            "Engine",
            "Carriage",
            "Balloon",
            "Aerostat",
            "Dhow",
            "Boat",
            "Lantern",
            "Cirrus",
            "Cloud",
        ]
    ):
        src = F @ np.asarray(o.matrix_world, "f")
        samples = []
        poses = []
        for fr in range(1, LAST + 1, 3):
            m = F @ movement(n, src, (fr - 1) / FPS)
            rot = Matrix(m[:3, :3].tolist()).to_quaternion()
            poses.append((fr, m[:3, 3], rot))
            samples.append(
                clean(
                    [
                        *(R @ m[:3, 3]),
                        *(R @ np.asarray(rot.to_matrix()) @ R.T).flatten(),
                    ]
                )
            )
        key_transform(o, poses)
        tracks.append({"row": idx, "kind": "rigid", "hz": 10, "poses": samples})
    group = next(
        (
            k
            for k in [
                "SunKoi",
                "FlightBird",
                "Blade",
                "Curtain",
                "Spruce",
                "Palms",
                "Wheat",
                "Sakura",
                "Pines",
                "orchard",
                "Orchard",
                "fir",
                "Cactus",
                "Grove",
                "Flowers",
                "field",
            ]
            if k in n
        ),
        None,
    )
    if not group or n in seen:
        return
    seen.add(n)
    v = vertices(o.data) * XYZ
    # Keep one action per shared mesh. Secondary deformations use local phase.
    x, y, z = v.T

    def frames():
        for f in range(1, LAST + 1, 3):
            t = (f - 1) / FPS
            p = v.copy()
            if group == "SunKoi":
                u = np.clip((-x + 3) / 36, 0, 1)
                p[:, 1] += u * u * 12 * np.sin(t * 4.0 - x * 0.083)
                p[:, 2] += u * 3 * np.cos(t * 4.0 - x * 0.083)
            elif group == "FlightBird":
                p[:, 2] += np.sin(6.6 * t + 0.8) * (np.abs(x) * 0.064) ** 1.56 * 7
            elif group == "Curtain":
                p[:, 2] += 42 * np.sin(t * 1.35 + x * 0.009) + 15 * np.cos(
                    x * 0.025 - t * 1.7
                )
                p[:, 1] += 61 * np.sin(t * 1.2 + x * 0.007)
            else:
                gain = 4.7 if group == "Palms" else 1.55
                p[:, 0] += (
                    gain
                    * np.clip(z / (6 if group == "Blade" else 55), 0, 1)
                    * np.sin(x * 0.024 + y * 0.062 + t * (3 if group == "Blade" else 2))
                )
                p[:, 1] += (
                    0.59 * gain * np.clip(z / 55, 0, 1) * np.sin(t * 1.65 + x * 0.053)
                )
            yield f, p * XYZ

    keyed(o, frames())
    tracks.append({"kit": n, "kind": "flex", "profile": group})


def plan(mode, t, i):
    v = np.array
    if mode == "Dolphins":
        return (
            v([-57 + t * 10, 371, 19]),
            v([-95 + t * 14 + 13 * max(0, t - 1.1), 512, 24]),
            1.88 - 0.18 * min(1, max(0, t - 1.1)),
        )
    if mode.startswith("Vista"):
        j = int(mode[-1])
        u = t / 5
        a, b, c, d, zoom = [
            (
                (-79, 135, 60),
                (-107, 379, 102),
                (-314, 537, 112),
                (-439, 543, 137),
                1.27,
            ),
            ((-37, 369, 68), (75, 684, 99), (211, 728, 86), (46, 901, 84), 1.15),
            ((-93, 290, 32), (48, 637, 54), (17, 1103, 145), (32, 1189, 165), 1.09),
            ((-108, 314, 20), (62, 315, 31), (-84, 514, 33), (-7, 582, 19), 1.56),
            (
                (-850, -76, 446),
                (-570, 246, 313),
                (-602, 917, 347),
                (-196, 644, 299),
                1.43,
            ),
            ((-109, 151, 195), (1, 496, 222), (171, 498, 178), (271, 774, 194), 1.27),
        ][j]
        return v(a) * (1 - u) + v(b) * u, v(c) * (1 - u) + v(d) * u, zoom
    if mode == "Airfield":
        j = min(3, int(t // 4))
        u = t / 4 - j
        a, b, c, d, zoom = [
            ((581, 318, 499), (389, 231, 350), (14, -372, 33), (-15, -395, 34), 1.28),
            (
                (-405, -845, 383),
                (-194, -796, 280),
                (16, -300, 26),
                (43, -252, 22),
                1.19,
            ),
            ((569, -28, 129), (291, 99, 81), (143, -443, 97), (-71, -458, 87), 1.27),
            (
                (-58, -758, 144),
                (232, -798, 107),
                (129, -955, 123),
                (331, -955, 115),
                1.48,
            ),
        ][j]
        return v(a) * (1 - u) + v(b) * u, v(c) * (1 - u) + v(d) * u, zoom
    if mode == "Eruption":
        return (
            v([-850 + 40 * t, -76 + 46 * t, 446 - 19 * t]),
            v([-602 + 58 * t, 917 - 39 * t, 347 + 102 * sin(t * 0.81)]),
            1.43,
        )
    z = [125, 113, 131, 75, 120, 216][i] + 14 * cos(t * 1.14)
    if i == 5:
        z = 218 + 42 * sin(1.05 * t)
    eye = v([26 * sin(t * 1.27), -15 + t * 181, z + 11])
    return (
        eye,
        eye + v([0.043 * cos(t * 1.27), 1, -0.143 + 0.033 * sin(t * 0.88)]),
        1.13,
    )


def cameras(sc, i):
    for obj in list(sc.objects):
        if obj.type == "CAMERA":
            bpy.data.objects.remove(obj, do_unlink=True)
    sc.timeline_markers.clear()
    sc.render.fps = FPS
    sc.frame_start = 1
    sc.frame_end = LAST
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 900
    sc.render.resolution_percentage = 100
    modes = [
        ("Flight", "Route"),
        ("Eruption" if i == 4 else "Vista" + str(i), "Landmark"),
    ]
    if i == 0:
        modes.append(("Airfield", "Airfield"))
    if i == 3:
        modes.append(("Dolphins", "Waterline"))
    cams = {}
    for mode, name in modes:
        cam = bpy.data.cameras.new(name)
        cam.clip_end = 7600
        cam.clip_start = 0.35
        obj = bpy.data.objects.new(name, cam)
        sc.collection.objects.link(obj)
        poses = []
        for f in range(1, LAST + 1):
            t = (f - 1) / FPS
            if mode.startswith("Vista"):
                t *= 5 / 7
            if mode == "Dolphins":
                t = min(3.55, t)
            eye, look, zoom = plan(mode, t, i)
            cam.lens = 18 * zoom
            cam.keyframe_insert(data_path="lens", frame=f)
            poses.append(
                (f, eye * XYZ, Vector((look - eye) * XYZ).to_track_quat("-Z", "Y"))
            )
        key_transform(obj, poses)
        cams[name] = obj
    name = ["Airfield", "Route", "Route", "Waterline", "Landmark", "Landmark"][i]
    sc.camera = cams[name]
    if i == 3:
        sc.timeline_markers.new("Waterline", frame=1).camera = cams["Waterline"]
        sc.timeline_markers.new("Second pod", frame=105).camera = cams["Route"]
    sc.frame_set(1)
