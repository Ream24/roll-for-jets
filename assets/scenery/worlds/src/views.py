"""Preview the saved Blender meshes using an OpenGL depth and sun shadow pass."""

import math
import sys
from pathlib import Path

import bpy
import moderngl as gl
import numpy as np
from imageio_ffmpeg import write_frames
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.dont_write_bytecode = True
from routes import NAMES, THEMES, TITLES

args = sys.argv[sys.argv.index("--") + 1 :]
out = Path(args[0]).resolve()
out.mkdir(exist_ok=True, parents=True)
movie = "movie" in args
W, H = (1280, 720) if movie else (1600, 900)
ctx = gl.create_standalone_context()
target = ctx.simple_framebuffer((W * 2, H * 2), components=3)
shadow = ctx.depth_texture((4096, 4096))
shadow.compare_func = ""
shadow.repeat_x = shadow.repeat_y = False
depth = ctx.framebuffer(depth_attachment=shadow)
shade = """
vec3 light=normalize(vec3(-.69,-.38,.84));
vec3 ea=normalize(cross(light,vec3(0,0,1)));
vec3 eb=cross(ea,light);
vec3 project(vec3 p){
 vec3 d=p-vec3(0,1430,80);
 return vec3(dot(d,ea)/2150.,dot(d,eb)/2060.,-dot(d,light)/3300.);
}
"""
occlusion = ctx.program(
    vertex_shader="""#version 330
in vec3 pos;
"""
    + shade
    + """
void main(){gl_Position=vec4(project(pos),1.);}""",
    fragment_shader="""#version 330
void main(){}""",
)
sky = ctx.program(
    vertex_shader="""#version 330
out vec2 uv;
void main(){
uv=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);
gl_Position=vec4(uv,.99,1.);
}""",
    fragment_shader="""#version 330
in vec2 uv;out vec4 frag;
uniform vec2 solar;uniform vec3 zen,haze,sun,fw,rt,up; uniform float zoom;
void main(){
vec3 V=normalize(fw*zoom+uv.x*rt+uv.y*up*.5625);
vec3 c=mix(haze,zen,smoothstep(-.075,.44,V.z));
float d=length(V-normalize(vec3(solar.x,1.,solar.y)));
c+=sun*(.14*exp(-6.*d)+.14*exp(-17.*d));
c=mix(c,sun,1.-smoothstep(.049,.051,d));
if(zen.r<.05){
 vec2 cell=V.xz*123.;
 float rv=fract(sin(dot(floor(cell),vec2(12.9898,78.233)))*4375.5453);
 c+=vec3(.76,.97,1.)*step(.96,rv)*(1.-smoothstep(.01,.17,length(fract(cell)-.5)));
}
frag=vec4(c,1.);
}""",
)
quad = ctx.vertex_array(sky, [])
scene = ctx.program(
    vertex_shader="""#version 330
in vec3 pos;in vec4 color;
uniform vec3 eye,rt,fw,up,offset;
uniform float zoom,bank;
out vec3 world;out vec4 albedo;
void main(){
world=pos;albedo=color;
if(bank<9.){
 float s=sin(bank),c=cos(bank);
 world=vec3(c*pos.x-s*pos.z,pos.y,s*pos.x+c*pos.z)+offset;
}
vec3 d=world-eye;
float f=dot(d,fw);
gl_Position=vec4(dot(d,rt)*zoom,dot(d,up)*zoom*1.777778,f*1.0003-1.6,f);
}""",
    fragment_shader="""#version 330
in vec3 world;
in vec4 albedo;
uniform vec3 eye,haze,zen,sun;
uniform sampler2D sm;
uniform float bank;
out vec4 frag;
"""
    + shade
    + """
void main(){
 vec3 n=normalize(cross(dFdx(world),dFdy(world)));
 float nl=clamp(dot(n,light),0.,1.);
 vec3 sc=project(world+1.6*n)*.5+.5;
 float sh=0.;
 if(nl>0. && bank>9.){
  for(int j=-1;j<2;j++)for(int k=-1;k<2;k++){
   float dep=texture(sm,sc.xy+vec2(j,k)/4096.).r;
   sh+=smoothstep(.000065,.00021,sc.z-dep)/9.;
  }
 }
 float sunlit=nl*(1.-sh*.9);
 vec3 view=normalize(eye-world);
 float fres=pow(max(1.-abs(dot(n,view)),0.),3.);
 vec3 amb=vec3(.46,.48,.56)+zen*.105+vec3(.09,.1,.11)*n.z;
 vec3 c=albedo.rgb*(amb+mix(vec3(.67,.59,.51),sun*.67,.38)*sunlit);
 c+=vec3(.018,.012,.02)+fres*.036;
 if(zen.r<.05)c*=vec3(.53,.69,.91);
 if(albedo.a>.5)c=albedo.rgb*(1.12+.09*nl)+.035;
 if(world.z<.7 && world.z>-.01 && n.z>.98)c+=.145*fres*mix(haze,zen,.34);
 if(bank<9.)c+=.23*fres+.06;
 float dist=length(world-eye);
 float mist=1.-exp(-pow(dist/1650.,1.62));
 vec3 air=mix(haze,zen,smoothstep(-.075,.44,-view.z)*.61);
 if(world.z>450. && zen.r<.05 && albedo.a>.5)mist*=.36;
 c=mix(c,air,mist);
 frag=vec4(c,1.);
}""",
)


def rgb(c):
    return np.array(list(bytes.fromhex(c[-6:])), dtype="f") / 255.0


def normals(v):
    return v / np.linalg.norm(v)


def upload(jet=False):
    a = []
    cache = {}
    for o in bpy.context.scene.objects:
        if o.type != "MESH":
            continue
        me = o.data
        if not jet and -o.location.y > 4000:
            continue
        if me.name not in cache:
            n = len(me.vertices)
            m = len(me.polygons)
            verts = np.empty(n * 3, "f")
            me.vertices.foreach_get("co", verts)
            faces = np.empty(m * 3, "i")
            me.polygons.foreach_get("vertices", faces)
            slots = np.empty(m, "i")
            me.polygons.foreach_get("material_index", slots)
            if jet:
                palette = np.array(
                    [
                        [
                            *(np.array(c.diffuse_color[:3]) ** (1 / 2.2)),
                            int("Glow" in c.name),
                        ]
                        for c in me.materials
                    ]
                    or [[0.94, 0.85, 0.82, 0]],
                    "f",
                )
            else:
                palette = np.array(
                    [[*rgb(c.name), float("Glow" in c.name)] for c in me.materials], "f"
                )
            cache[me.name] = (
                verts.reshape(-1, 3),
                faces,
                np.repeat(palette[slots], 3, axis=0),
            )
        v, f, c = cache[me.name]
        matrix = np.array(o.matrix_world, "f")
        points = (v @ matrix[:3, :3].T + matrix[:3, 3]) * np.array([-1, -1, 1], "f")
        a.append(np.column_stack((points[f], c)))
    arr = np.vstack(a)
    if jet:
        print(
            "JET",
            arr[:, :3].min(axis=0),
            arr[:, :3].max(axis=0),
            arr[:, 3:6].mean(axis=0),
            flush=True,
        )
    buf = ctx.buffer(arr.tobytes())
    return (
        buf,
        ctx.vertex_array(scene, [(buf, "3f 4f", "pos", "color")]),
        ctx.vertex_array(occlusion, [(buf, "3f 16x", "pos")]),
    )


if movie:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.fbx_import(filepath=str(Path(args[2]).resolve()))
    bpy.context.view_layer.update()
    plane = upload(True)
    writer = write_frames(
        str(out / "Flight.mp4"),
        (W, H),
        fps=30,
        codec="libx264",
        output_params=["-crf", "16", "-preset", "veryfast", "-movflags", "+faststart"],
        macro_block_size=1,
        ffmpeg_log_level="error",
    )
    writer.send(None)


def shot(eye, look, zoom=1.09, t=0):
    target.use()
    target.clear(1, 1, 1, 1)
    fw = normals(np.array(look, "f"))
    rt = normals(np.cross(fw, [0, 0, 1]))
    up = np.cross(rt, fw)
    for p in (sky, scene):
        for k, v in zip(["zen", "haze", "sun"], THEMES[i][6:]):
            p[k].value = tuple(rgb(v))
        for k, v in zip(["fw", "rt", "up"], [fw, rt, up]):
            p[k].value = tuple(v)
        p["zoom"].value = zoom
    sky["solar"].value = [
        (0.115, 0.165),
        (-0.067, 0.183),
        (-0.062, 0.140),
        (-0.151, 0.21),
        (0.075, 0.111),
        (-0.186, 0.153),
    ][i]
    scene["eye"].value = tuple(eye)
    ctx.disable(gl.DEPTH_TEST)
    quad.render(vertices=3)
    ctx.enable(gl.DEPTH_TEST)
    shadow.use(0)
    scene["sm"].value = 0
    scene["bank"].value = 10
    batch[1].render()
    if movie:
        scene["offset"].value = tuple(np.array(eye) + fw * 38 - up * 5)
        scene["bank"].value = 0.17 * math.sin(6.28 * t)
        plane[1].render()
    return (
        Image.frombytes("RGB", target.size, target.read(alignment=1))
        .transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        .resize((W, H), Image.Resampling.LANCZOS)
    )


def title(im, i):
    d = ImageDraw.Draw(im)
    for y, pt, c, text in [
        (H - 98, 17, "#ffde88", f"0{i + 1}     /     {NAMES[i].upper()}"),
        (H - 78, 34, "white", TITLES[i]),
    ]:
        d.text(
            (43, y),
            text,
            font=ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", pt),
            fill=c,
            stroke_width=2,
            stroke_fill="#17253c",
        )


for i, name in enumerate(NAMES):
    bpy.ops.wm.open_mainfile(filepath=str(ROOT / name / (name + ".blend")))
    batch = upload()
    depth.use()
    depth.clear(depth=1.0)
    ctx.enable(gl.DEPTH_TEST)
    batch[2].render()
    if movie:
        for j in range(150):
            t = j / 150
            im = shot(
                (
                    23 * math.sin(6.28 * t),
                    15 + t * 1230,
                    172 - 65 * math.sin(math.pi * t) + i // 5 * 63,
                ),
                (0.079 * math.cos(6.28 * t), 1, -0.18 - 0.057 * math.cos(t * 6.28)),
                1.12,
                t,
            )
            if j < 98:
                title(im, i)
            if j == 25:
                im.save(out / (name + "_Chase.jpg"), quality=92)
            writer.send(im.tobytes())
    else:
        im = shot((0, 12, 175 if i != 5 else 225), (0, 1, -0.191), 1.08)
        im.save(out / (name + ".jpg"), quality=96, subsampling=0)
        im2 = shot((42, 345, 306), (-0.08, 1, -0.37), 1.1)
        im2.save(out / (name + "_High.jpg"), quality=95)
    print("DRAW", name, flush=True)
    for q in reversed(batch):
        q.release()
if movie:
    writer.close()
