"""One-shot review stage. Run from review.py so the same FBX viewport is reused."""

from math import radians
from random import Random
from mathutils import Matrix
from forge import VFX, ROOT, TIERS, sin, cos, tau, np, read, plane, imported
from effects import DEST, HANGAR, PAD
from __main__ import mesh, movie, view, upload, interpolate, history, material, frame, aircraft

SPECS = read(VFX / "effects3d.json")
HARDWARE = read(VFX / "muzzles.json")
STATION = read(HANGAR / "materials.json")
WORLD = ["HitSpark", "MuzzleFlash", "Explosion", "CrashSmoke", "CoinBurst", "DoorSteam", "SpeedStreaks"]
EXTRAS = [
    "HitSpark",
    "Explosion",
    "BombBlast",
    "CrashSmoke",
    "CoinBurst",
    "DoorSteam",
    "SpeedStreaks",
    "LeverSparks",
    "GoldLeverSparks",
    "PadCharge",
    "RollBeam",
]


def geometry(data, offset=(0, 0, 0), tier=None):
    out = []
    for key, (p, f) in data.items():
        if tier:
            col, alpha, lit = material(key, tier)
        else:
            look = STATION[key.split("_", 1)[1]]
            col, alpha, lit = (
                look["color"],
                1 - look.get("transparency", 0),
                int(look["material"] == "Neon"),
            )
        out.append(mesh(p + offset, f, col, alpha, lit))
    return out


def samples(spec, bank, age, at=(0, 0, 0), root=(0, 0, 0), axis="Y", seed=87, continuous=False):
    rng = Random(seed)
    out = []
    for part in spec["pieces"]:
        label = part["mesh"]
        p, f = bank[label]
        spawn = part["spawn"]
        for j in range(part["count"]):
            u = (age + j / part["count"]) % 1 if continuous else age
            time = spec["lifetime"] * u
            size = interpolate(part["scale"], u)
            alpha = 1 - interpolate(part["transparency"], u)
            color = interpolate(part["color"], u)
            spin = radians(rng.uniform(*part["spin"])) * time
            speed = rng.uniform(*part["speed"])
            a = tau * (j + rng.random() * 0.87) / part["count"]
            b = radians(spawn["angle"]) * rng.random() ** 0.5
            radial = np.array([cos(a), 0, sin(a)])
            direction = np.array([0, 1, 0])
            offset = np.zeros(3)
            if spawn["shape"] == "sphere":
                y = rng.uniform(-1, 1)
                direction = radial * (1 - y * y) ** 0.5 + [0, y, 0]
                offset = direction * spawn["radius"]
            elif spawn["shape"] in ("ring", "cone"):
                offset = radial * spawn["radius"]
                direction = direction * cos(b) + radial * sin(b)
            if axis == "Z":
                direction = direction[[0, 2, 1]]
                offset = offset[[0, 2, 1]]
            drag = part["drag"]
            delta = offset + direction * speed * ((1 - np.exp(-drag * time)) / drag if drag else time)
            delta[1] -= 0.5 * part["gravity"] * time * time
            if alpha < 0.003:
                continue
            turn = "X" if label.startswith("Fx_Gold5") else "Y" if part["count"] == 1 else "Z"
            rotation = np.asarray(Matrix.Rotation(spin, 3, turn))
            pts = (p - root) @ rotation.T * size + at + delta
            out.append(mesh(pts, f, color, alpha, material(label, None)[2]))
    return out


def stage(name):
    tier = name.removeprefix("Weapon_").removeprefix("Roll_")
    weapon = name.startswith("Weapon_")
    roll = name.startswith("Roll_")
    base = []
    prior = []
    panel = "BEFORE   /   UNLIT"
    aim = (0, 1, 0)
    width = 26
    detail = aim
    focus = 17
    if weapon:
        bank = imported(DEST / name)
        body, _, span = aircraft(tier, None)
        refs = HARDWARE[tier]
        width = max(25, span * 1.29)
        detail = refs["Ref_MuzzleLeft"]
        focus = 8
    elif roll or name in ("PadCharge", "RollBeam"):
        pad = imported(PAD)
        height = max(v[:, 1].max() for v, f in pad.values())
        base = geometry(pad, [0, -height, 0])
        bank = imported(DEST / "Pad")
        aim = (0, 4, 0)
        width = 28
        detail = (0, 4, 0)
        focus = 23
        if name == "RollBeam":
            aim = (0, 8, 0)
            width = 35
            detail = (0, 7, 0)
        if roll:
            hull = {k: v for k, v in imported(plane(tier)).items() if k.startswith("Hull_")}
            if list(TIERS).index(tier) >= 5:
                bank.update(imported(DEST / ("Cinematic" + tier)))
    elif name.endswith("LeverSparks"):
        lever = imported(HANGAR / "Stations" / ("LuckyLever" if name.startswith("Gold") else "RollLever"))
        knob = np.concatenate([p for k, (p, f) in lever.items() if k.startswith("Knob_")])
        base = geometry(lever, -(knob.max(0) + knob.min(0)) / 2)
        bank = imported(DEST / name)
        aim = (0, -1.7, 0)
        detail = (0, 0, 0)
        width = 23
        focus = 12
    elif name == "DoorSteam":
        base = geometry(imported(HANGAR / "Building" / "Door"), [0, 0, -1.92])
        bank = imported(DEST / "Steam")
        aim = (0, 4, 1)
        width = 64
        detail = (0, 3, 1)
        focus = 23
    else:
        bank = imported(DEST / "Flight")
        body, _, span = aircraft("Rare", None)
        if name == "SpeedStreaks":
            width = 48
            aim = (0, 0, 0)
            focus = 34
        if name == "CrashSmoke":
            width = 40
            aim = (0, 5, 0)
            focus = 28
            detail = aim
        if name == "BombBlast":
            width = 43
            detail = (0, 2, 0)
            focus = 31
        if name == "CoinBurst":
            aim = (0, 1, 4)
            focus = 19
    if name in WORLD or weapon:
        idx = WORLD.index("MuzzleFlash" if weapon else name)
        prior = history("World", (idx % 4) * 222, (idx // 4) * 252, 222, 252)
        panel = "BEFORE   /   PACK 3"

    def show(time):
        bg = base
        fx = []
        a = time * tau / 6
        if weapon:
            bg = frame(body, time)
            for side in ["Left", "Right"]:
                for tag, socket in [("MuzzleFlash", "Muzzle"), ("WingtipStream", "Wingtip")]:
                    spec = SPECS[tag]
                    age = (time % (spec["lifetime"] * (2 if socket == "Muzzle" else 1))) / spec["lifetime"]
                    if age <= 1:
                        fx += samples(
                            spec, bank, age, refs["Ref_" + socket + side], refs["Ref_" + socket + "Left"]
                        )
        elif roll:
            phase = time % 3
            rise = min(1, phase / 0.51)
            rise = rise * rise * (3 - 2 * rise)
            bg = base + geometry(hull, [0, 4.4 * rise - 0.6 * (1 - rise), 0], tier)
            burst = SPECS["LandBurst" + tier]
            if phase < burst["lifetime"]:
                fx += samples(burst, bank, phase / burst["lifetime"])
            if "Cinematic" + tier in SPECS:
                fx += samples(SPECS["Cinematic" + tier], bank, phase / 3)
            else:
                fx += samples(SPECS["PadCharge"], bank, phase / 3)
        else:
            spec = SPECS[name]
            age = time / spec["lifetime"] % 1
            if name == "DoorSteam":
                for i in range(-3, 4):
                    fx += samples(spec, bank, age, [8 * i, 0, 1], seed=90 + i, continuous=True)
            else:
                origin = [0, 0, 0]
                axis = "Y"
                if name in (
                    "SpeedStreaks",
                    "HitSpark",
                    "CrashSmoke",
                    "CoinBurst",
                    "Explosion",
                    "BombBlast",
                ):
                    bg = frame(body, time)
                    if name in ("Explosion", "BombBlast") and age > 0.15:
                        bg = []
                    if name == "HitSpark":
                        origin = HARDWARE["Rare"]["Ref_MuzzleRight"]
                    if name == "CrashSmoke":
                        origin = HARDWARE["Rare"]["Ref_FuelTank"]
                    if name == "SpeedStreaks":
                        origin = [0, 0, -15]
                        axis = "Z"
                    if name == "CoinBurst":
                        origin = HARDWARE["Rare"]["Ref_EngineNozzle"]
                        axis = "Z"
                fx = samples(
                    spec, bank, age, origin, axis=axis, continuous=name in ("SpeedStreaks", "CrashSmoke")
                )
        background, burst = upload(bg, fx)
        full = [background, burst]

        def chase(biome=0):
            return view(full, 0, tau / 12, width, aim, 35 / cos(tau / 12), biome, -time * 27)

        orbit = view(full, a, 0.27, width * 1.12, aim, max(52, width * 1.28))
        side = view(full, -tau / 4, 0.14, width * 1.06, aim, max(49, width))
        near = view(full, 2.77 if weapon else 0.45, 0.21, focus, detail, max(18, focus * 1.55))
        old = prior[int(time / 0.07) % len(prior)] if prior else view([background], 0, 0.24, width, aim, 48)
        return [chase(), orbit, side, near, chase(1), chase(2), old, view(full, 0, 0.24, width, aim, 48)]

    movie(
        ROOT / "review" / "Effects" / (name + ".mp4"),
        [
            name.replace("_", "  /  ") + "   ·   CHASE",
            "ORBIT   /   360°",
            "PROFILE",
            "MUZZLE" if weapon else "DETAIL",
            "GLACIER",
            "CANYON",
            panel,
            "AFTER   /   VOLUME",
        ],
        show,
    )


def render(names):
    for n in names or [*EXTRAS, *("Roll_" + t for t in TIERS), *("Weapon_" + t for t in TIERS)]:
        stage(n)
