"""One local +Z plume per outlet. Repeatable geometry is exported once per tier."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
from forge import ROOT, VFX, MODELS, Kit, TIERS, bpy, landmarks, reference, plane, read, save, tau, sin, cos
from fx_palette import ACCENTS


def curve(a, b):
    return [[0, a], [1, b]]


def piece(
    mesh,
    count,
    color,
    speed=(0, 0),
    shape="point",
    radius=0,
    angle=0,
    gravity=0,
    drag=0,
    spin=(0, 0),
    size=(0.1, 2),
    alpha=None,
):
    return dict(
        mesh="Fx_" + mesh,
        count=count,
        spawn=dict(shape=shape, radius=radius, angle=angle),
        speed=list(speed),
        gravity=gravity,
        drag=drag,
        spin=list(spin),
        scale=curve(*size),
        transparency=alpha or curve(0, 1),
        color=curve(*color),
    )


def add_guides(t):
    # Load the same rest-pose pods the flight player uses.
    with bpy.data.libraries.load(str(MODELS / f"Boost_{t}.blend")) as (src, dst):
        dst.objects = [k for k in src.objects if k.startswith("Boost_")]
    for o in dst.objects:
        o.name = "Guide." + o.name
        o.hide_select = True
        o.hide_render = True
        for mat in o.data.materials:
            if not mat.name.startswith("Guide."):
                mat.name = "Guide." + mat.name
        bpy.context.scene.collection.objects.link(o)


def jet(m, t, i, index, p, boost):
    start = len(m.tracks)
    suffix = f"{index:02}"
    core = "FloatLight" + suffix
    veil = "Veil" + t + suffix
    heart = "Spark" + t + suffix
    x, y, z = p
    length = (max(5.3, 4.4 + i * 0.27)) * (1.26 if boost else 1)
    width = (0.46 + i * 0.018) * (1.14 if boost else 1)

    def line(key, steps, radii):
        m.tube(key, [(x, y, z + length * u) for u in steps], [width * r for r in radii], 9)

    line(core, [-0.008, 0.07, 0.29, 0.49, 0.79], [0.39, 0.53, 0.42, 0.29, 0.064])
    line(veil, [-0.009, 0.12, 0.32, 0.6, 0.81, 1], [0.58, 1.05, 1.23, 0.7, 0.52, 0.06])
    line(heart, [0, 0.04, 0.09], [0.45, 0.64, 0.31])
    # Glass has the widest section. Keep a white spine visible through the separated flutes.
    if i >= 2 or boost:
        for j in range(3 if boost else 2):
            a = 0.29 + 0.235 * j
            line(core, [a - 0.079, a, a + 0.12], [0.1, 0.69 - j * 0.102, 0.032])
    if boost:
        line(veil, [0.04, 0.18, 0.33], [0.4, 1.43, 0.57])
    for j in range(3 + (i >= 5)):
        a = tau * j / (3 + (i >= 5))
        m.gem(
            heart,
            (x + width * 0.29 * cos(a), y + width * 0.29 * sin(a), z),
            (
                x + width * 0.92 * cos(a + 0.58),
                y + width * 0.92 * sin(a + 0.58),
                z + length * (0.45 + 0.12 * j),
            ),
            0.19,
            5,
        )
    for j, key in enumerate((core, veil, heart)):
        m.track("speedStretch", key, axis=[0, 0, 1], min=0.44, max=1.22 if boost else 1.06)
        m.track("flicker", key, scale=[0.085, 0.085, 0.12 + j * 0.026], speed=10.4 + j * 3.1)
    m.track("spin", heart, pivot=p, axis=[0, 0, 1], speed=3.1 + i * 0.36)
    m.track(
        "pulse",
        heart,
        colors=[list(bytes.fromhex(ACCENTS[t][0])), list(bytes.fromhex(ACCENTS[t][1]))],
        speed=7.73,
    )
    return m.tracks[start:]


def segment(m, t, i, p):
    x, y, z = p
    key = "Flux" + t + "90"

    def path(u, r=0, a=0):
        return [x + r * cos(a), y + r * sin(a), z + u]

    colors = [list(bytes.fromhex(v)) for v in ACCENTS[t]]
    w = 0.39 + 0.026 * i
    if i < 1:
        key = "Cloud90"
        m.tube(key, [path(j * 0.9) for j in range(7)], [0.28, 0.49, 0.34, 0.56, 0.4, 0.52, 0.31], 7)
        colors = [[246, 249, 255], [149, 175, 207]]
    elif i == 12:
        # Linked lemniscates turn around a common axis. End lobes overlap neighboring links.
        pts = [
            (x + 1.04 * sin(2 * a), y + 0.34 * cos(a), z + 2.85 + 2.64 * sin(a))
            for a in [tau * j / 22 for j in range(22)]
        ]
        m.tube(key, pts, 0.221, 5, True)
        m.tube(key, [path(0), path(5.7)], 0.129, 5)
    elif i == 8:
        key = "Void90"
        m.tube(key, [path(j * 0.9) for j in range(7)], [0.45, 0.74, 0.57, 0.79, 0.52, 0.77, 0.45], 6)
        m.tube(
            "SparkDarkMatter90",
            [path(j * 0.6, 0.77 + 0.15 * (j % 2), j * 0.87 + (-1) ** j * 0.51) for j in range(10)],
            0.149,
            5,
        )
        colors = [[42, 12, 65], [8, 3, 14]]
    elif i == 7:
        m.tube(key, [path(0), path(2.7), path(5.4)], [w, w * 1.24, w], 6)
        colors = [
            list(bytes.fromhex(h))
            for h in ("ff2360", "ff9023", "ffed32", "4afa78", "08bfff", "794aff", "f522ff")
        ]
    elif i == 11:
        m.tube(key, [path(0), path(5.4)], 0.33, 6)
        for j in range(4):
            m.gem(key, path(0.7 * j), path(2.8 + 0.8 * j, 0.89, j * tau / 4), 0.37)
    elif i >= 5:
        m.tube(key, [path(0), path(5.4)], 0.22, 5)
        for j in range(2):
            m.tube(
                key,
                [
                    path(k * 0.54, w * 0.74, k * tau / 10 * (1 if i in (5, 6) else 2) + j * tau / 2)
                    for k in range(11)
                ],
                0.18 if i == 10 else 0.26,
                5,
            )
        if i == 9:
            m.torus(key, path(2.7), 0.68, 0.17, 7, 4)
        if i == 10:
            for j in range(2):
                m.gem(key, path(j * 2.7), path(j * 2.7 + 1.45, 0.93, j * tau / 2), 0.305, 4)
    else:
        m.tube(key, [path(j * 0.9) for j in range(7)], [w, w * 1.23, w, 0.35, w, w * 1.23, w], 7)
    return dict(
        segment="Fx_" + key,
        every=4.4,
        life=0.068,
        scale=[[0, 1], [0.6, 1.05], [1, 0.91]],
        transparency=[[0, 0.22], [0.55, 0.29], [1, 1]],
        color=[[round(k / (len(colors) - 1), 4), c] for k, c in enumerate(colors)],
    )


def build(t, i, boosts):
    refs = landmarks(reference(plane(t)))
    m = Kit("Fx", refs)
    p = refs["EngineNozzle"]
    result = dict(Ref_EngineNozzle=p)
    if t == "Wooden":
        x, y, z = p
        m.tube("Cloud01", [(x, y, z + j * 0.93) for j in range(6)], [0.19, 0.33, 0.23, 0.47, 0.42, 0.12], 7)
        m.track("flicker", "Cloud01", scale=[0.11, 0.11, 0.21], speed=7)
        m.track("speedStretch", "Cloud01", axis=[0, 0, 1], min=0.6, max=1.28)
        result["engine"] = {"tracks": m.tracks}
    else:
        add_guides(t)
        result["engine"] = {"tracks": jet(m, t, i, 1, p, False)}
        burn = []
        for j, exit in enumerate(boosts[t]["nozzles"]):
            refs[exit["name"][4:]] = exit["position"]
            burn += jet(m, t, i, j + 2, exit["position"], True)
        # All Boost mouths on one donor share the same exit Z. Batch axial-only
        # stretch by material. Keep each spinning tongue on its own physical axis.
        for stem in ("FloatLight", "Veil" + t):
            dst = stem + "02"
            for j in range(3, len(boosts[t]["nozzles"]) + 2):
                key = stem + f"{j:02}"
                v, f = m.parts.pop(key)
                verts, faces = m.parts[dst]
                faces.extend([tuple(k + len(verts) for k in face) for face in f])
                verts.extend(v)
                burn = [r for r in burn if r["mesh"] != "Fx_" + key]
            for r in burn:
                if r["mesh"] == "Fx_" + dst and r["type"] == "flicker":
                    r["scale"][:2] = [0, 0]
        # A single reusable blast is instanced at each measured outlet.
        x, y, z = boosts[t]["nozzles"][0]["position"]
        m.torus("Spark" + t + "80", (x, y, z), 0.71, 0.155, 18)
        m.disk("FloatLight80", x, y, z + 0.59, 0.28, 1.18, 10, 0.88)
        rgb = list(bytes.fromhex(ACCENTS[t][1]))
        shot = dict(
            lifetime=0.37,
            pieces=[
                piece("Spark" + t + "80", 1, ([255] * 3, rgb), size=(0.54, 3.8)),
                piece("FloatLight80", 1, ([255] * 3, rgb), size=(0.31, 2.4)),
            ],
        )
        result.update(nozzles=boosts[t]["nozzles"], ignite=shot, burn=dict(enabled=False, tracks=burn))
    result["trail"] = segment(m, t if i >= 0 else "Common", i, p)
    m.export(ROOT / "flames" / ("Flame_" + t))
    return result


if __name__ == "__main__":
    boosts = read(MODELS / "boosts.json")
    save(VFX / "flames.json", {t: build(t, i - 1, boosts) for i, t in enumerate(["Wooden", *TIERS])})
