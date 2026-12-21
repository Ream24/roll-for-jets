"""Preview the saved Blender meshes using an OpenGL depth and sun shadow pass."""

import math
import sys
from pathlib import Path

import bpy
import moderngl as gl
import numpy as np
from imageio_ffmpeg import write_frames
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True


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
vec3 light=normalize(vec3(-.46,-.51,1.13));
vec3 ea=normalize(cross(light,vec3(0,0,1)));
vec3 eb=cross(ea,light);
vec3 project(vec3 p){
 vec3 d=p-vec3(0,-105,80);
 return vec3(dot(d,ea)/1190.,dot(d,eb)/1360.,-dot(d,light)/3300.);
}
"""
occlusion = ctx.program(
    vertex_shader="""#version 330
in vec3 pos; uniform mat4 model;
"""
    + shade
    + """
void main(){gl_Position=vec4(project((model*vec4(pos,1.)).xyz),1.);}""",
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
in vec3 pos; uniform mat4 model;in vec4 color;
uniform vec3 eye,rt,fw,up,offset;
uniform float zoom,bank;
out vec3 world;out vec4 albedo;
void main(){
world=(model*vec4(pos,1.)).xyz;albedo=color;
if(bank<9.){
 float s=sin(bank),c=cos(bank);
 world=vec3(c*pos.x-s*pos.z,pos.y,s*pos.x+c*pos.z)+offset;
}
vec3 d=world-eye;
float f=dot(d,fw);
gl_Position=vec4(dot(d,rt)*zoom,dot(d,up)*zoom*1.777778,f*1.0002-1.15,f);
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
 vec3 sc=project(world+.71*n)*.5+.5;
 float sh=0.;
 if(nl>0. && bank>9.){
  for(int j=-1;j<2;j++)for(int k=-1;k<2;k++){
   float dep=texture(sm,sc.xy+vec2(j,k)/4096.).r;
   sh+=smoothstep(.000018,.00009,sc.z-dep)/9.;
  }
 }
 float sunlit=nl*(1.-sh*.9);
 vec3 view=normalize(eye-world);
 float fres=pow(max(1.-abs(dot(n,view)),0.),3.);
 vec3 amb=vec3(.45,.475,.5)+zen*.105+vec3(.09,.1,.11)*n.z;
 vec3 c=albedo.rgb*(amb+mix(vec3(.71,.63,.54),sun*.74,.38)*sunlit);
 c+=vec3(.011,.013,.018)+fres*.026;
 if(zen.r<.05)c*=vec3(.53,.69,.91);
 if(albedo.a>.5)c=albedo.rgb*(1.12+.09*nl)+.035;
 if(world.z<.7 && world.z>-.01 && n.z>.98)c+=.053*fres*mix(haze,zen,.34);
 if(bank<9.)c+=.23*fres+.06;
 float dist=length(world-eye);
 float mist=1.-exp(-pow(dist/2990.,1.62));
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


# Read the saved assembly. Only animated models need a matrix update per frame.
bpy.ops.wm.open_mainfile(filepath=str(ROOT / "Kestrel.blend"))
sc = bpy.context.scene
sc.frame_set(1)
bpy.context.view_layer.update()
for o in list(sc.objects):
    if o.type == "FONT":
        me = bpy.data.meshes.new_from_object(
            o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        )
        copy = bpy.data.objects.new("Lettering", me)
        sc.collection.objects.link(copy)
        copy.matrix_world = o.matrix_world
flip = np.diag([1, 1, 1, 1]).astype("f")


def batch(parts, obj=None):
    buf = ctx.buffer(np.concatenate(parts).astype("f").tobytes())
    vis = ctx.vertex_array(scene, [(buf, "3f 4f", "pos", "color")])
    sun = ctx.vertex_array(occlusion, [(buf, "3f 16x", "pos")])
    return obj, buf, vis, sun


fixed = []
batches = []
cache = {}
for o in sc.objects:
    if o.type != "MESH" or -o.location.y > 2400:
        continue
    me = o.data
    if not len(me.vertices) or not len(me.polygons):
        continue
    if me.name not in cache:
        me.calc_loop_triangles()
        verts = np.empty(len(me.vertices) * 3, "f")
        me.vertices.foreach_get("co", verts)
        faces = np.empty(len(me.loop_triangles) * 3, "i")
        me.loop_triangles.foreach_get("vertices", faces)
        slots = np.empty(len(me.loop_triangles), "i")
        me.loop_triangles.foreach_get("material_index", slots)
        colors = np.array(
            [
                [
                    *(np.array(c.diffuse_color[:3]) ** (1 / 2.2)),
                    float(c.name.startswith(("Glow", "Light"))),
                ]
                for c in me.materials
            ]
            or [[1, 1, 1, 1]],
            "f",
        )
        cache[me.name] = (
            verts.reshape(-1, 3),
            faces,
            np.repeat(colors[slots], 3, axis=0),
        )
    p, f, c = cache[me.name]
    if o.animation_data or (o.parent and o.parent.animation_data):
        batches.append(batch([np.column_stack((p[f], c))], o))
    else:
        mat = flip @ np.array(o.matrix_world, "f")
        pos = p @ mat[:3, :3].T + mat[:3, 3]
        fixed.append(np.column_stack((pos[f], c)))
batches.insert(0, batch(fixed))
print("DRAW LIST", len(batches), flush=True)


def draw(ambient):
    for obj, buf, vis, sun in batches:
        mat = flip @ np.array(obj.matrix_world, "f") if obj else np.eye(4, dtype="f")
        (scene if ambient else occlusion)["model"].write(mat.T.copy().tobytes())
        (vis if ambient else sun).render()


def shot(eye, look, zoom):
    depth.use()
    depth.clear(depth=1)
    ctx.enable(gl.DEPTH_TEST)
    draw(False)
    target.use()
    target.clear(1, 1, 1, 1)
    fw = normals(look - eye)
    rt = normals(np.cross(fw, [0, 0, 1]))
    up = np.cross(rt, fw)
    for p in (sky, scene):
        for k, v in zip(["zen", "haze", "sun"], ["2b8cdb", "cbeaf9", "ffefc7"]):
            p[k].value = tuple(rgb(v))
        for k, v in zip(["fw", "rt", "up"], [fw, rt, up]):
            p[k].value = tuple(v)
        p["zoom"].value = zoom
    sky["solar"].value = (0.115, 0.165)
    scene["eye"].value = tuple(eye)
    ctx.disable(gl.DEPTH_TEST)
    quad.render(vertices=3)
    ctx.enable(gl.DEPTH_TEST)
    shadow.use(0)
    scene["sm"].value = 0
    scene["bank"].value = 10
    draw(True)
    return (
        Image.frombytes("RGB", target.size, target.read(alignment=1))
        .transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        .resize((W, H), Image.Resampling.LANCZOS)
    )


if movie:
    writer = write_frames(
        str(out / "Kestrel.mp4"),
        (W, H),
        fps=60,
        codec="libx264",
        output_params=["-crf", "18", "-preset", "veryfast", "-movflags", "+faststart"],
        macro_block_size=1,
        ffmpeg_log_level="error",
    )
    writer.send(None)
for stamp in range(2, 1202) if movie else [2 * int(v) for v in args[1:]]:
    f = stamp // 2
    sc.frame_set(f, subframe=0.5 * (stamp % 2))
    bpy.context.view_layer.update()
    m = np.array(sc.camera.matrix_world)
    eye = m[:3, 3]
    zoom = sc.camera.data.lens / 18
    im = shot(eye, eye - m[:3, 2], zoom)
    if movie:
        writer.send(im.tobytes())
    else:
        im.save(out / ("View" + str(f) + ".jpg"), quality=94)
    if stamp % 120 == 2:
        print("frame", f, flush=True)
if movie:
    writer.close()
