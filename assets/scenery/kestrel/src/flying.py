group("09 • Alert flight")
# Three training jets pass the ridgeline during the tower shot.
for k in [-1, 0, 1]:
    leader = obj("Falcon flight", jets[0], yaw=pi / 2, s=1.86)
    for i in range(0, 601, 2):
        a = tau * (i - 176) / 600 - 0.11 * abs(k)
        r = 518 + k * 42
        leader.location = (
            r * sin(a),
            -203 + r * cos(a),
            169 + 14 * k + 24 * (1 - cos(a)),
        )
        leader.rotation_euler = (0, 0.26, pi / 2 - a)
        leader.keyframe_insert("location", frame=1 + i)
        leader.keyframe_insert("rotation_euler", frame=1 + i)
    g = Kit()
    for s in [-1, 1]:
        g.beam((s * 7.5, 4.7, 0.1), (s * 7.5, 25, 0.22), 0.48, 0.41, "!ecebdd", 8)
        g.beam((s * 7.5, 25, 0.22), (s * 7.5, 44, 0.4), 0.28, 0.27, "e1eff0", 7)
    put("Jetstream", g, parent=leader)
    g = Kit()
    for x in (-1.02, 1.02):
        g.beam((x, 6.36, 0.16), (x, 9, 0.16), 1.09, 1.09, ice, 12)
    put("Afterburn", g, parent=leader)
group("Reference • Launch")
player = obj("Departure • Rare", jets[0])
ground = 1.52 - min(v.co.z for v in jets[0].vertices)
gear = []
for x, y in [(0, -3.35), (-1.5, 1.22), (1.5, 1.22)]:
    g = Kit()
    h = ground - 0.46 - 0.46
    g.beam((0, 0, 0), (0, 0, -h), 0.2, 0.2, silver, 10)
    g.beam((-0.21, 0, -h), (0.21, 0, -h), 0.92, 0.92, coal, 16)
    g.beam((-0.23, 0, -h), (0.23, 0, -h), 0.46, 0.46, silver, 12)
    gear.append(put("Retractable", g, (x, y, 0), parent=player))
g = Kit()
g.tower(
    0,
    0,
    0,
    16,
    [(0, 0.53), (0.9, 0.53), (3.1, 0.22), (4, 0.018)],
    ["!efffff", "!65e4ff", "!2499ff"],
)
tips = [put("Exhaust", g, (x, 6.38, 0.16), parent=player) for x in (-1.02, 1.02)]
for tip in tips:
    tip.rotation_euler.x = -pi / 2


def ease(t):
    t = min(1, max(0, t))
    return t**3 * (10 + t * (-15 + 6 * t))


def departure(t):
    # Smooth acceleration reaches cruise speed at 3 seconds.
    u = min(1, t / 3)
    d = 502 / 3.5 * (3 * u**3 * (1 - 0.5 * u) + max(0, t - 3))
    v = max(0, min(1, (d - 82) / 420))
    nose = ease((d - 50) / 32) * (1 - ease((d - 82) / 113))
    pitch = math.atan((60 - ground) * 30 * v**2 * (1 - v) ** 2 / 420) + 0.071 * nose
    h = ground + (60 - ground) * ease(v) + 1.22 * sin(0.071 * nose)
    return (
        152 - d,
        h,
        pitch,
        ease((d - 114) / 100),
        ease(v),
        0.12 + 0.88 * ease(t / 1.26),
    )


for i in range(151):
    y, h, pitch, fold, climb, thrust = departure(i / 30)
    f = 451 + i
    player["fold"] = fold
    player["climb"] = climb
    player["thrust"] = thrust
    for channel in ["fold", "climb", "thrust"]:
        player.keyframe_insert('["' + channel + '"]', frame=f)
    player.location = (0, y, h)
    player.rotation_euler.x = -pitch
    player.keyframe_insert("location", frame=f)
    player.keyframe_insert("rotation_euler", frame=f)
    for o in gear:
        o.rotation_euler.x = 1.45 * fold
        o.scale = (1 - 0.999 * fold,) * 3
        o.keyframe_insert("rotation_euler", frame=f)
        o.keyframe_insert("scale", frame=f)
    for tip in tips:
        tip.scale.z = thrust * (1 + 0.033 * sin(i * 0.86) + 0.023 * sin(i * 0.37))
        tip.keyframe_insert("scale", frame=f)
