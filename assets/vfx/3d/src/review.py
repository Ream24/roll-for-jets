"""FBX review turntables. Run in Blender with moderngl, Pillow and imageio-ffmpeg."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode = True
import itertools

import moderngl as gl
from forge import (
    MODELS,
    ROOT,
    TIERS,
    VFX,
    base_key,
    cos,
    imported,
    np,
    plane,
    read,
    sin,
    tau,
)
from imageio_ffmpeg import write_frames
from motion import TRACKS, Vector, bind, evaluate
from PIL import Image, ImageDraw, ImageFont

W, H = 480, 312
FPS = 24
FRAMES = 144
PAL = read(MODELS / "materials.json")
ctx = gl.create_standalone_context()
target = ctx.simple_framebuffer((W * 2, H * 2), components=3)
texture = ctx.texture((W * 2, H * 2), 3)
copy = ctx.framebuffer([texture])
screen = ctx.simple_framebuffer((W, H), components=3)
shader = ctx.program(
    vertex_shader="""#version 330
in vec3 point;in vec3 rgb;in vec2 properties;
uniform vec3 camera, rightDir, upDir, forward;uniform float zoom;
out vec3 world,paint;out vec2 look;
void main(){
 world=point;paint=rgb;look=properties;
 vec3 d=point-camera;
 float depth=dot(d,forward);
 gl_Position=vec4(zoom*dot(d,rightDir),zoom*1.53846*dot(d,upDir),depth*.999-0.18,depth);
}""",
    fragment_shader="""#version 330
in vec3 world,paint;in vec2 look;out vec4 frag;uniform vec3 camera;
void main(){
 vec3 N=normalize(cross(dFdx(world),dFdy(world)));
 vec3 V=normalize(camera-world);
 vec3 L=normalize(vec3(-.43,1.,.51));
 float r=pow(1.-clamp(dot(N,V),0.,1.),3.);
 float h=pow(max(0.,dot(N,normalize(L+V))),22.);
 vec3 lit=paint*(.48+.55*max(dot(N,L),0.)+.19*N.y)+vec3(.11,.2,.3)*r+.36*h;
 if(look.y>0.)lit=paint*(1.04+.12*max(dot(N,L),0.))+.025+vec3(.15)*r;
 if(look.x<1.)lit+=r*.23;
 frag=vec4(lit,look.x);
}""",
)
quad = """#version 330
out vec2 uv;
void main(){uv=vec2(gl_VertexID==1?2:0,gl_VertexID==2?2:0);gl_Position=vec4(uv*2.-1.,0.,1.);}"""
sky = ctx.program(
    vertex_shader=quad,
    fragment_shader="""#version 330
in vec2 uv;out vec4 frag;uniform int biome;uniform float distanceZ;
float noise(vec2 q){return fract(sin(dot(mod(q,256.),vec2(23.41,61.73)))*1582.);}
void main(){
 vec2 d=uv-.5;
 vec3 color=mix(vec3(.026,.045,.097),vec3(.14,.226,.32),uv.y*.6+.34-length(d)*.42);
 if(biome>0){
  vec2 ground=vec2(d.x*83.,-d.y*100.)/(1.-d.y*1.26);
  ground.y+=distanceZ;
  vec2 q=ground/vec2(7.,10.);
  float a=noise(floor(q))*.52+step(fract(q.x),fract(q.y))*.13;
  float bank=smoothstep(14.,38.,abs(ground.x)+5.*sin(ground.y*.13));
  vec3 snow=mix(vec3(.83,.91,.98),vec3(.29,.54,.79),bank);
  vec3 sand=mix(vec3(.96,.73,.47),vec3(.69,.31,.16),bank);
  color=(biome==1?snow:sand)*(0.94-(.16+bank*.35)*a);
  if(abs(ground.x)<11.)color*=.93;
  if(abs(abs(ground.x)-10.9)<.19 && mod(ground.y,7.)<4.)color=vec3(1.);
 }
 frag=vec4(color,1.);
}""",
)
post = ctx.program(
    vertex_shader=quad,
    fragment_shader="""#version 330
in vec2 uv;out vec4 frag;uniform sampler2D frame;
void main(){
 vec3 col=texture(frame,uv).rgb;
 vec3 glow=vec3(0.);
 for(int x=-3;x<=3;x++)for(int y=-3;y<=3;y++){
 vec2 a=vec2(x,y);
 vec3 q=texture(frame,uv+a*vec2(.0031,.00477)).rgb;
 float k=max(q.r,max(q.g,q.b));
 glow+=q*max(k-.79,0.)*exp(-dot(a,a)*.21);
 }
 frag=vec4(col+glow*.063,1.);
}""",
)
skyvao = ctx.vertex_array(sky, [])
postvao = ctx.vertex_array(post, [])
buf = ctx.buffer(reserve=16000000, dynamic=True)
vao = ctx.vertex_array(shader, [(buf, "3f 3f 2f", "point", "rgb", "properties")])


def unit(p):
    return p / np.linalg.norm(p)


def view(batches, a, e, width, aim=(0, 0, 0), distance=43, biome=0, travel=0):
    back = np.array([sin(a) * cos(e), sin(e), cos(a) * cos(e)])
    right = unit(np.cross([0, 1, 0], back))
    up = np.cross(back, right)
    eye = np.array(aim) + distance * back
    shader["camera"].value = tuple(eye)
    shader["forward"].value = tuple(-back)
    shader["rightDir"].value = tuple(right)
    shader["upDir"].value = tuple(up)
    shader["zoom"].value = 2 * distance / width
    target.use()
    target.clear()
    ctx.enable_only(0)
    sky["biome"].value = biome
    sky["distanceZ"].value = travel
    skyvao.render(vertices=3)
    ctx.enable_only(gl.DEPTH_TEST | gl.BLEND | gl.CULL_FACE)
    ctx.blend_func = gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA
    for layer in (0, 1):
        # Keep opaque occlusion while blending the nested glass and luminous cores.
        target.depth_mask = layer == 0
        for batch in batches:
            first, count = batch[layer]
            if count:
                vao.render(vertices=count, first=first)
    ctx.enable_only(0)
    target.depth_mask = True
    ctx.copy_framebuffer(copy, target)
    screen.use()
    texture.use()
    postvao.render(vertices=3)
    return Image.frombytes("RGB", (W, H), screen.read(alignment=1)).transpose(
        Image.Transpose.FLIP_TOP_BOTTOM
    )


def material(name, t):
    key = base_key(name.split("_", 1)[1])
    spec = PAL[key]
    color = (
        list(bytes.fromhex(TIERS[t])) if key in ["Paint", "Glow"] and t in TIERS else spec["color"]
    )
    return color, 1 - spec.get("transparency", 0), int(spec["material"] == "Neon")


def mesh(p, f, col, alpha, neon):
    out = np.empty((len(p), 8), dtype="f4")
    out[:, :3] = p
    out[:, 3:6] = np.array(col) / 255
    out[:, 6:] = alpha, neon
    return out[np.asarray(f).reshape(-1)]


def compile_parts(data, t, tracks, legacy=False):
    result = []
    for name, (p, f) in data.items():
        center = (p.max(0) + p.min(0)) / 2
        result.append((name, p, f, material(name, t), tracks.get(name, []), center, legacy))
    return result


def frame(parts, time):
    out = []
    for name, p, f, (color, alpha, lit), tracks, center, legacy in parts:
        if tracks:
            sign = -1 if legacy else 1
            origin = Vector([sign * center[0], center[2], center[1]])
            classic = []
            for r, i, n in tracks:
                if r["type"] == "fade":
                    vals = r["values"]
                    x = time * r["speed"] * len(vals) % len(vals)
                    alpha = 1 - (
                        (1 - x % 1) * vals[int(x)] + (x % 1) * vals[(int(x) + 1) % len(vals)]
                    )
                else:
                    classic.append((r, i, n))
            m, c = evaluate(classic, time, origin)
            if c is not None:
                color = c
            if not m.is_identity:
                m = np.asarray(m)
                idx = [0, 2, 1]
                s = np.array([sign, 1, 1])
                p = (p * s) @ m[:3, :3][idx][:, idx].T * s + m[idx, 3] * s
        out.append(mesh(p, f, color, alpha, lit))
    return out


def upload(*sets):
    start = 0
    result = []
    for pieces in sets:
        b = []
        for translucent in (False, True):
            arrays = [arr for arr in pieces if (arr[0, 6] < 0.999) == translucent]
            n = sum(map(len, arrays))
            if n:
                buf.write(np.concatenate(arrays).tobytes(), offset=start * 32)
            b.append((start, n))
            start += n
        result.append(b)
    return result


def aircraft(t, donor):
    body = imported(plane(t))
    kit = imported(MODELS / ("Boost_" + donor)) if donor else {}

    def bindings(tier):
        if tier not in TRACKS:
            return {}
        names = body.keys() if tier == t else imported(plane(tier)).keys()
        return bind(tier, names | kit.keys() if tier == donor else names)

    return (
        compile_parts(body, t, bindings(t), True),
        compile_parts(kit, donor, bindings(donor)),
        max(np.ptp(p[:, 0]) for p, f in body.values()),
    )


def movie(path, labels, generate, frames=FRAMES):
    path.parent.mkdir(parents=True, exist_ok=True)
    title = Image.new("RGB", (4 * W, 2 * (H + 32)), (9, 16, 30))
    draw = ImageDraw.Draw(title)
    font = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 16)
    for i, label in enumerate(labels):
        x = i % 4 * W
        y = i // 4 * (H + 32)
        draw.text((x + 14, y + 5), f"{i + 1:02}", font=font, fill="#60deff")
        draw.text((x + 48, y + 5), label, font=font, fill="#e1ecff")
    writer = write_frames(
        str(path),
        title.size,
        fps=FPS,
        codec="libx264",
        output_params=["-crf", "17", "-preset", "veryfast", "-movflags", "+faststart"],
        macro_block_size=1,
        ffmpeg_log_level="error",
    )
    writer.send(None)
    poster = frames // 4
    if path.stem.startswith("Weapon_"):
        poster = 2
    if path.stem.startswith("Roll_") and path.stem[5:] in list(TIERS)[:5]:
        poster = 11
    poster = {
        "Explosion": 8,
        "BombBlast": 12,
        "HitSpark": 4,
        "CoinBurst": 13,
        "LeverSparks": 7,
        "GoldLeverSparks": 8,
        "RollBeam": 14,
        "PadCharge": 13,
        "Roll_Infinite": 54,
    }.get(path.stem, poster)
    for i in range(frames):
        panels = generate(i / FPS)
        for j, im in enumerate(panels):
            title.paste(im, (j % 4 * W, j // 4 * (H + 32) + 32))
        if i == poster:
            title.save(str(path.with_suffix(".jpg")), quality=93)
        writer.send(title.tobytes())
    writer.close()
    print("DONE", path.name, flush=True)


def boost(t, donor):
    body, kit, span = aircraft(t, donor)
    name = t if t == donor else t + "-with-" + donor
    import os

    prior = os.environ.get("BOOST_BEFORE")
    if prior:
        old = imported(Path(prior) / ("Boost_" + donor))
        tracks = read(Path(prior) / "animations.json").get(donor, [])
        old = compile_parts(
            old,
            donor,
            bind(
                donor,
                old.keys(),
                [x for x in tracks if x.get("mesh", x.get("chain", "")).startswith("Boost_")],
            ),
        )

    def show(time):
        b, k, previous = upload(
            frame(body, time), frame(kit, time), frame(old, time) if prior else []
        )
        full = [b, k]
        a = tau * time / 6
        close = (4.6, -0.75, 1.18)
        dist = 35 / cos(tau / 12)

        def chase(biome=0):
            return view(
                full,
                0,
                tau / 12,
                max(span * 1.22, 19),
                distance=dist,
                biome=biome,
                travel=-time * 34,
            )

        def detail(parts):
            return view(parts, 0.23, -0.42, 16.4, (0, -1.05, 1.1), 20)

        return [
            chase(),
            view(full, a, 0.27, max(span * 1.27, 24)),
            view(full, tau / 4, 0.04, 23),
            view(full, 0.83 * sin(a), -0.19, 6.5, close, 10),
            chase(1),
            chase(2),
            detail([b, previous] if prior else [b]),
            detail(full),
        ]

    movie(
        ROOT / "review" / "Boost" / (name + ".mp4"),
        [
            t + "   /   CHASE",
            "ORBIT   /   360°",
            "PROFILE",
            donor.upper() + "   /   THRUSTER",
            "GLACIER",
            "CANYON",
            "BEFORE   /   STRUTS" if prior else "BEFORE   /   FIVE SLOTS",
            "AFTER   /   FLUSH INTAKE",
        ],
        show,
    )


def aura(t):
    import io
    import subprocess

    from PIL import ImageOps, ImageSequence

    raw = subprocess.check_output(
        [
            "git",
            "show",
            "ec9315929970e223ce1aead27c51b33c4ef1d6c2:assets/vfx/auras/previews/" + t + "Chase.gif",
        ]
    )
    baseline = [
        ImageOps.pad(f.convert("RGB"), (W, H), color="#101b2c")
        for f in ImageSequence.Iterator(Image.open(io.BytesIO(raw)))
    ]
    body, _, _span = aircraft(t, None)
    data = imported(VFX / "auras" / ("Aura_" + t))
    tracks = bind(t, data, read(VFX / "auras.json")[t]["tracks"])
    aura = compile_parts(data, t, tracks)
    pts = np.concatenate([p for p, f in data.values()])
    width = max(22, abs(pts[:, 0]).max() * 2.57)
    side = max(26, abs(pts[:, 2]).max() * 2.54, (abs(pts[:, 1]).max() + 1) * 3.16)

    def show(time):
        b, k = upload(frame(body, time), frame(aura, time))
        a = tau * time / 6
        full = [b, k]

        def chase(biome=0):
            return view(
                full,
                0,
                tau / 12,
                width,
                distance=35 / cos(tau / 12),
                biome=biome,
                travel=-time * 34,
            )

        front = chase()
        return [
            front,
            view(full, a, 0.2, max(side, width) * 1.12, distance=58),
            view(full, tau / 4, 0.04, side),
            view(full, -0.56, -0.56, max(width, side) * 1.18, distance=53),
            chase(1),
            chase(2),
            baseline[int(time * 10) % len(baseline)],
            front,
        ]

    movie(
        ROOT / "review" / "Aura" / (t + ".mp4"),
        [
            t + "   /   CHASE",
            "ORBIT   /   360°",
            "PROFILE",
            "UNDERWING",
            "GLACIER",
            "CANYON",
            "BEFORE   /   #62",
            "AFTER   /   WRAP",
        ],
        show,
    )


def interpolate(pairs, t):
    for (a, v), (b, w) in itertools.pairwise(pairs):
        if t <= b:
            return np.asarray(v) + (np.asarray(w) - v) * (t - a) / (b - a)
    return np.asarray(pairs[-1][1])


def history(file, x, y, w, h):
    import io
    import subprocess

    from PIL import ImageOps, ImageSequence

    raw = subprocess.check_output(["git", "show", "f81a92f:assets/vfx/previews/" + file + ".gif"])
    return [
        ImageOps.pad(f.convert("RGB").crop((x, y, x + w, y + h)), (W, H), color="#101b2c")
        for f in ImageSequence.Iterator(Image.open(io.BytesIO(raw)))
    ]


def flame(t):
    from math import floor

    from mathutils import Matrix

    wooden = t == "Wooden"
    body, pods, span = aircraft(t, None if wooden else t)
    data = imported(VFX / "flames" / ("Flame_" + t))
    spec = read(VFX / "flames.json")[t]
    points = [spec["Ref_EngineNozzle"]] + [n["position"] for n in spec.get("nozzles", [])]
    outlet = np.array(points[0])
    trail = spec["trail"]
    tracks = bind(t, data, spec["engine"]["tracks"] + spec.get("burn", {}).get("tracks", []))
    old_index = 0 if wooden else [0, 1, 1, 2, 2, 2, 3, 4, 5, 6, 7, 8, 9][list(TIERS).index(t)]
    old = history("Engines", 520 * (old_index % 2), 188 * (old_index // 2), 516, 184)

    def show(time):
        effects = []
        flight = np.array([0, 0, -450 * time])
        dt = time % 3 - 0.58
        on = 0 <= dt < 1.96 and not wooden
        for name, bindings in tracks.items():
            idx = int(name[-2:]) - 1
            if idx and not on:
                continue
            p, f = data[name]
            pivot = np.array(points[idx])
            col, alpha, lit = material(name, t)
            local = p - pivot
            for r, _, _ in bindings:
                phase = time * r.get("speed", 0)
                if r["type"] == "speedStretch":
                    local[:, 2] *= r["max"]
                if r["type"] == "flicker":
                    s = (
                        0.58 * sin(phase * 3.1 + idx)
                        + 0.28 * sin(phase * 1.71)
                        + 0.14 * cos(phase * 6.41)
                    )
                    local *= 1 + s * np.array(r["scale"])
                if r["type"] == "spin":
                    local = local @ np.asarray(Matrix.Rotation(phase, 3, "Z")).T
                if r["type"] == "pulse":
                    col = interpolate(list(enumerate(r["colors"])), 0.5 + 0.5 * sin(phase))
            effects.append(mesh(local + pivot, f, col, alpha, lit))
        if on and dt < spec["ignite"]["lifetime"]:
            u = dt / spec["ignite"]["lifetime"]
            for part in spec["ignite"]["pieces"]:
                p, f = data[part["mesh"]]
                for pos in points[1:]:
                    effects.append(
                        mesh(
                            (p - points[1]) * interpolate(part["scale"], u) + pos,
                            f,
                            interpolate(part["color"], u),
                            1 - interpolate(part["transparency"], u),
                            1,
                        )
                    )
        # Emit every crossed station in world space, including subframe crossings.
        step = trail["every"]
        for j in range(12):
            stamp = (floor(time * 450 / step) - j) * step / 450
            age = (time - stamp) / trail["life"]
            if age >= 1:
                break
            spawn = outlet + [0, 0, -450 * stamp]
            for key in [n for n in data if n.endswith("90")]:
                p, f = data[key]
                local = (p - outlet) * interpolate(trail["scale"], age)
                if t == "Infinite":
                    local = (
                        local
                        @ np.asarray(
                            Matrix.Rotation(
                                time * 3.1 + round(stamp * 450 / step) * tau / 4, 3, "Z"
                            )
                        ).T
                    )
                color = (
                    interpolate(trail["color"], age) if key == trail["segment"] else [179, 49, 255]
                )
                effects.append(
                    mesh(
                        local + spawn - flight,
                        f,
                        color,
                        1 - interpolate(trail["transparency"], age),
                        int(key != "Fx_Void90"),
                    )
                )
        b, k = upload(frame(body, time) + frame(pods, time), effects)
        full = [b, k]
        a = tau * time / 6

        def chase(biome=0):
            return view(
                full,
                0,
                tau / 12,
                max(29, span * 1.36),
                distance=35 / cos(tau / 12),
                biome=biome,
                travel=flight[2],
            )

        side = view(full, -tau / 4, 0.08, 57, (0, 0, 15), 65)
        aim = (0, 0, 6.6) if wooden else (4.6, -2.16, 4.7)
        return [
            chase(),
            view(full, a, 0.28, 59, (0, 0, 14), 78),
            side,
            view(full, 1.98, -0.28, 15, aim, 20),
            chase(1),
            chase(2),
            old[int(time * 20) % len(old)],
            view(full, -1.88, -0.25, 44, (0, 0, 10), 58),
        ]

    movie(
        ROOT / "review" / "Flame" / (t + ".mp4"),
        [
            t + "   /   CHASE   ·   450 STUDS/S",
            "ORBIT   /   360°",
            "PROFILE   /   450 STUDS/S",
            "STARTER PUFF" if wooden else "STARBOARD   /   IGNITION",
            "GLACIER",
            "CANYON",
            "BEFORE   /   PACK 3",
            "AFTER   /   VOLUME",
        ],
        show,
    )


def main(args):
    if args[0] == "Effects":
        from shots import render

        render(args[1:])
    if args[0] == "Flame":
        for t in args[1:] or ["Wooden", *TIERS]:
            flame(t)
    if args[0] == "Aura":
        for t in args[1:] or TIERS:
            aura(t)
    if args[0] == "Boost":
        for t in args[1:] or TIERS:
            boost(t, t)
        if len(args) == 1:
            for t, d in [
                ("Common", "Infinite"),
                ("Infinite", "Common"),
                ("Godly", "Rare"),
            ]:
                boost(t, d)


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1 :])
