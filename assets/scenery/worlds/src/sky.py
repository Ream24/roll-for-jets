"""Blender camera atmosphere for native renders. No image maps or external assets."""

from mathutils import Vector


def install(scene, i, colors, rgb):
    zenith, haze, solar = map(rgb, colors[6:])
    x, h = [
        (0.115, 0.165),
        (-0.067, 0.183),
        (-0.062, 0.14),
        (-0.151, 0.21),
        (0.075, 0.111),
        (-0.186, 0.153),
    ][i]
    nt = scene.world.node_tree

    def add(kind, x, y):
        n = nt.nodes.new("ShaderNode" + kind)
        n.location = (x, y)
        return n

    def join(a, p, b, q):
        nt.links.new(a.outputs[p], b.inputs[q])

    sky = nt.nodes.get("Background")
    tex = add("TexCoord", -1480, 450)
    sep = add("SeparateXYZ", -1290, 450)
    join(tex, "Generated", sep, 0)
    elev = add("MapRange", -1080, 450)
    join(sep, 2, elev, 0)
    elev.inputs[1].default_value = -0.035
    elev.inputs[2].default_value = 0.36
    skycolor = add("MixRGB", -865, 490)
    join(elev, 0, skycolor, 0)
    skycolor.inputs[1].default_value = haze
    skycolor.inputs[2].default_value = zenith
    sun = add("VectorMath", -1220, 66)
    sun.operation = "DISTANCE"
    sun.inputs[1].default_value = Vector((-x, -1, h)).normalized()
    join(tex, "Generated", sun, 0)
    mask = add("Math", -880, 122)
    mask.operation = "LESS_THAN"
    join(sun, "Value", mask, 0)
    mask.inputs[1].default_value = 0.052
    disc = add("MixRGB", -643, 441)
    join(mask, 0, disc, 0)
    join(skycolor, 0, disc, 1)
    disc.inputs[2].default_value = solar
    path = add("LightPath", -610, -8)
    env = add("MixRGB", -389, 473)
    env.inputs[1].default_value = [
        (0.34, 0.44, 0.59, 1),
        (0.48, 0.4, 0.42, 1),
        (0.14, 0.22, 0.46, 1),
        (0.36, 0.48, 0.59, 1),
        (0.49, 0.23, 0.27, 1),
        (0.56, 0.4, 0.64, 1),
    ][i]
    join(path, 0, env, 0)
    join(disc, 0, env, 2)
    join(env, 0, sky, 0)
    sky.location = (0, 477)
    nt.nodes.get("World Output").location = (220, 477)
    for m in {
        mat for o in scene.objects if o.type == "MESH" for mat in o.data.materials
    }:
        nt = m.node_tree
        base = nt.nodes.get("Principled BSDF")
        base.inputs["Specular IOR Level"].default_value = 0.12
        dist = add("CameraData", -570, 430)
        fade = add("MapRange", -350, 430)
        fade.interpolation_type = "SMOOTHSTEP"
        fade.inputs[1].default_value = 50
        fade.inputs[2].default_value = 3200
        join(dist, "View Distance", fade, 0)
        factor = add("Math", 141, 499)
        factor.operation = "MULTIPLY"
        beam = add("LightPath", -98, 477)
        join(fade, 0, factor, 0)
        join(beam, 0, factor, 1)
        mist = add("Emission", 135, -190)
        mist.inputs[0].default_value = haze
        mix = add("MixShader", 358, 222)
        join(factor, 0, mix, 0)
        join(base, 0, mix, 1)
        join(mist, 0, mix, 2)
        out = nt.nodes.get("Material Output")
        out.location = (572, 220)
        join(mix, 0, out, 0)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.cycles.max_bounces = 2
    scene.cycles.use_light_tree = True
    lamp = scene.objects["Sun"]
    lamp.rotation_euler = (
        Vector((-0.69, -0.38, -0.84)).to_track_quat("-Z", "Y").to_euler()
    )
    lamp.data.energy = 2.84
    if i == 2:
        lamp.data.color = (0.29, 0.48, 0.82)
        lamp.data.energy = 1.94
    if i == 4:
        lamp.data.color = (1, 0.68, 0.5)
    if i == 5:
        lamp.data.color = (1, 0.83, 0.77)
