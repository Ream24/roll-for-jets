group("09 • Camera cuts")
shots = [
    ((386, -662, 345), (172, -543, 238), (-22, 81, 34), (-25, 69, 34), 29),
    ((-249, -158, 91), (-99, -159, 57), (-91, 51, 53), (-87, 54, 64), 30),
    ((175, -72, 45), (92, -66, 36), (95, 59, 15), (126, 63, 18), 39),
    ((87, -310, 29), (86, -191, 21), (203, -214, 12), (201, -106, 12), 32),
]


def camera(n, l):
    cam = obj(n, bpy.data.cameras.new(n))
    cam.data.lens = l
    cam.data.clip_end = 9000
    cam.data.clip_start = 0.3
    return cam


def pose(cam, e, q, f):
    cam.location = e
    cam.rotation_euler = (
        (Vector(q) - Vector(e))
        .to_track_quat("-Z", "Y")
        .to_euler("XYZ", cam.rotation_euler)
    )
    cam.keyframe_insert("location", frame=f)
    cam.keyframe_insert("rotation_euler", frame=f)


for j, (a, b, c, d, l) in enumerate(shots):
    n = ["Kestrel • approach", "Control", "Rescue", "Squadron", "Runway"][j]
    cam = camera(n, l)
    if j == 0:
        sc.camera = cam
    sc.timeline_markers.new(n, frame=1 + j * 96).camera = cam
    for i in range(97):
        t = i / 96
        pose(
            cam,
            Vector(a).lerp(Vector(b), t),
            Vector(c).lerp(Vector(d), t),
            j * 96 + i + 1,
        )


def cut(n, f, l):
    cam = camera(n, l)
    sc.timeline_markers.new(n, frame=f).camera = cam
    return cam


cam = cut("Ridge line • west bore", 361, 32)
for i in range(91):
    t = i / 90
    pose(
        cam,
        (-112 - 93 * t, 386 + 26 * t, 94 - 13 * t),
        (-220 - 102 * t, 464, 67),
        361 + i,
    )
cam = cut("Launch", 451, 29)
for i in range(151):
    t = i / 30
    y, h, *_ = departure(t)
    a = 2.28 * (1 - ease((t + 0.20) / 2.86))
    pull = ease(t / 4.5)
    radius = 24 + 12 * pull + 3 * sin(pi * pull)
    pose(
        cam,
        (-radius * sin(a), y + radius * cos(a), h + 4 + 5 * pull),
        (0, y - 1.6 - 10 * pull, h + 0.45 - 1.6 * pull),
        451 + i,
    )
