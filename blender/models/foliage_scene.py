"""Eye-level views of the exported plants standing together, one per region (review only). -- region ..."""
import bpy, sys, os, math, random
from mathutils import Vector, Matrix, noise
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); import gritkit as g
FO = os.path.join(g.OUT, "foliage")
# region: ground colours, sky, {plant: how many}, {ground plant: how many}
S = {
 "forest": ((74, 80, 44), (92, 78, 54), (158, 172, 182), {"PineTallA": 70, "PineTallB": 70, "PineYoung": 60, "OakBig": 26, "OakAutumn": 10, "DeadTree": 8, "BushGreen": 60, "FallenLog": 10, "Stump": 9, "BoulderA": 8, "BoulderB": 14}, {"GrassTall": 2300, "GrassDry": 260, "WeedFlower": 260, "Fern": 600}),
 "snow": ((196, 202, 210), (168, 172, 176), (176, 186, 196), {"PineSnowA": 90, "PineSnowB": 100, "DeadTree": 14, "BushDead": 25, "FallenLog": 9, "BoulderA": 14, "BoulderB": 16}, {"GrassDry": 90, "WeedDead": 40}),
 "burnt": ((52, 48, 45), (78, 68, 58), (150, 138, 124), {"BurntPine": 110, "BurntTreeA": 80, "Stump": 22, "BushBurnt": 50, "FallenLog": 10, "BoulderB": 18}, {"GrassBurnt": 900, "WeedDead": 200}),
 "desert": ((150, 112, 78), (132, 88, 60), (178, 188, 192), {"Saguaro": 34, "DeadTree": 6, "Yucca": 60, "BushDead": 34, "BoulderRedA": 14, "BoulderRedB": 24}, {"DesertScrub": 700, "GrassDry": 160}),
 "waste": ((92, 80, 60), (70, 62, 48), (164, 156, 118), {"DeadTree": 55, "BurntTreeA": 16, "Stump": 16, "BushDead": 60, "BoulderA": 12, "BoulderB": 20}, {"GrassSick": 1000, "WeedDead": 500}),
}
for reg in sys.argv[sys.argv.index("--") + 1:] or S:
    a, b, sky, big, small = S[reg]; g.start(); s = bpy.context.scene; R = random.Random(11); src = {}
    for n in {**big, **small}:
        before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(FO, n, n + ".glb")); new = [o for o in bpy.data.objects if o not in before]; c = bpy.data.collections.new(n); src[n] = c
        for o in new:
            for u in list(o.users_collection): u.objects.unlink(o)
            c.objects.link(o)
            if not o.name.split(".")[0].endswith("Leaves"): continue
            im = next(x.image for x in o.data.materials[0].node_tree.nodes if x.type == "TEX_IMAGE" and x.image.colorspace_settings.name == "sRGB"); m = bpy.data.materials.new("l"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); k = g.N(nt)
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = im; df = k.n("ShaderNodeBsdfDiffuse", {"Color": t.outputs[0]}); tl = k.n("ShaderNodeBsdfTranslucent", {"Color": t.outputs[0]}); mx = k.n("ShaderNodeMixShader", {0: .45, 1: df, 2: tl})
            o_ = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(k.n("ShaderNodeMixShader", {0: k.m("GREATER_THAN", t.outputs[1], .4), 1: k.n("ShaderNodeBsdfTransparent"), 2: mx}), o_.inputs[0]); o.data.materials[0] = m
    H = lambda x, y: 5 * noise.noise(Vector((x / 90, y / 90, 3))) + .5 * noise.noise(Vector((x / 14, y / 14, 7)))
    def put(n, x, y, sc):
        e = bpy.data.objects.new(n, None); e.instance_type = "COLLECTION"; e.instance_collection = src[n]; e.location = (x, y, H(x, y) - .1); e.rotation_euler.z = R.uniform(0, 6.28); e.scale = (sc,) * 3; s.collection.objects.link(e)
    for n, k in big.items():
        for _ in range(k):
            for _ in range(30):      # groves, and an open lane in front of the camera
                y = R.uniform(22, 420); x = R.uniform(-1, 1) * (30 + y * .6)
                if noise.noise(Vector((x / 70, y / 70, 1))) > -.12 and (abs(x) > 9 + y * .05 or y > 190): break
            put(n, x, y, R.uniform(.78, 1.25))
    for n, k in small.items():
        for _ in range(k): y = 5 + 150 * R.random() ** 1.5; put(n, R.uniform(-1, 1) * (6 + y * .55), y, R.uniform(.65, 1.2))
    N = 160; vs = [(x, y, H(x, y)) for j in range(N) for i in range(N) for x, y in [((i / (N - 1) - .5) * 700, j / (N - 1) * 620 - 30)]]
    me = bpy.data.meshes.new("g"); me.from_pydata(vs, [], [(j * N + i, j * N + i + 1, (j + 1) * N + i + 1, (j + 1) * N + i) for j in range(N - 1) for i in range(N - 1)]); [setattr(p, "use_smooth", True) for p in me.polygons]
    gr = bpy.data.objects.new("g", me); s.collection.objects.link(gr); m = bpy.data.materials.new("g"); m.use_nodes = True; k = g.N(m.node_tree); p = m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; bs = m.node_tree.nodes["Principled BSDF"]
    col = k.mix(k.rng(k.noise(p, .12, 8, .7), .4, .6), a, b); col = k.mix(k.rng(k.noise(p, 2.5, 6, .7), .4, .75, 0, .5), col, tuple(c * .55 for c in b)); m.node_tree.links.new(col, bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = 1; me.materials.append(m)
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = g.rgb(sky); bg.inputs[1].default_value = 1.3
    l = bpy.data.lights.new("l", "SUN"); l.energy = 5.5; l.color = (1, .88, .72); l.angle = .02; lo = bpy.data.objects.new("l", l); lo.rotation_euler = (math.radians(52), 0, math.radians(48)); s.collection.objects.link(lo)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 24; cam.data.clip_end = 3000; cam.location = (0, 0, H(0, 0) + 5.2); cam.rotation_euler = (math.radians(94), 0, 0)
    s.render.resolution_x, s.render.resolution_y = 1280, 720; s.cycles.samples = 48; s.cycles.use_denoising = True; s.cycles.transparent_max_bounces = 40
    f = os.path.join(FO, f"_scene_{reg}.png"); s.render.filepath = f
    s.render.image_settings.file_format = "PNG"; bpy.ops.render.render(write_still=True); print("SCENE", reg)
