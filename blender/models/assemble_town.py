"""Harlow from the baked GLBs at Town.plan's positions (out/harlow_plan.csv).  -- [view ...]  writes out/_town/*.png"""
import sys, os, math, glob; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy, gritkit as g
from mathutils import Vector, Matrix
g.start(5); R = g.rng; D = os.path.join(g.OUT, "_town"); os.makedirs(D, exist_ok=True); sc = bpy.context.scene; L = {}
TINT = [(255, 255, 255), (222, 226, 214), (196, 212, 218), (232, 206, 170), (206, 190, 178), (182, 190, 176)]     # same as Town.TINTS
HAZE = (150, 152, 150); LAMP = {}
def load(path, name):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new = set(bpy.data.objects) - old; ob = next(o for o in new if o.type == "MESH"); me = ob.data; me.transform(ob.matrix_world)
    for o in new: bpy.data.objects.remove(o)
    for mt in me.materials:
        nt = mt.node_tree; out = next(q for q in nt.nodes if q.type == "OUTPUT_MATERIAL"); bs = next(q for q in nt.nodes if q.type == "BSDF_PRINCIPLED")
        base = bs.inputs["Base Color"].links
        if base: mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 1; src = base[0].from_socket; oi = nt.nodes.new("ShaderNodeObjectInfo"); nt.links.new(src, mul.inputs[6]); nt.links.new(oi.outputs["Color"], mul.inputs[7]); nt.links.new(mul.outputs[2], bs.inputs["Base Color"])
        prev = out.inputs[0].links[0].from_socket
        if "upload_plants" not in path:
            mx = nt.nodes.new("ShaderNodeMixShader"); nt.links.new(nt.nodes.new("ShaderNodeNewGeometry").outputs["Backfacing"], mx.inputs[0]); nt.links.new(prev, mx.inputs[1]); nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mx.inputs[2]); prev = mx.outputs[0]
        nt.links.new(fog(nt, prev), out.inputs[0])
    for im in bpy.data.images:                                        # enough for a street view, a quarter of the memory
        if im.size[0] > 1024 and "Sign" not in name: im.scale(1024, 1024)
    L[name] = me; return me
def fog(nt, sock):
    k = g.N(nt); mx = nt.nodes.new("ShaderNodeMixShader"); e = k.n("ShaderNodeEmission", {"Color": g.rgb(HAZE), "Strength": .72}); nt.links.new(k.rng(k.n("ShaderNodeCameraData", out="View Distance"), 60, 900, 0, .9), mx.inputs[0]); nt.links.new(sock, mx.inputs[1]); nt.links.new(e.node.outputs[0] if hasattr(e, "node") else e, mx.inputs[2]); return mx.outputs[0]
n = 0
for l in open(os.path.join(g.OUT, "harlow_plan.csv")):
    m, x, y, z, t, ti, tn, q, grp = l.strip().split(","); path = os.path.join(g.OUT, m, m + ".glb"); path = os.path.join(os.path.dirname(g.OUT), "..", "upload_plants", m + ".glb") if grp == "Plants" else path
    me = L.get(m) or load(path, m); o = bpy.data.objects.new(m, me); sc.collection.objects.link(o); n += 1
    o.matrix_world = Matrix.Translation((float(x), float(y), float(z))) @ Matrix.Rotation(math.radians(float(t)), 4, "Z") @ Matrix.Rotation(math.radians(float(ti)), 4, "X") @ Matrix.Scale(float(q), 4); c = g.rgb(TINT[int(tn) - 1]); o.color = (*c[:3], 1)
trees = [os.path.join(os.path.dirname(g.OUT), "..", "upload_plants", t + ".glb") for t in ("PineTallA", "PineTallB", "PineTallA", "PineYoung", "DeadTree", "OakBig")]
for i, p in enumerate(trees): load(p, f"tree{i}")
for i in range(900 if trees else 0):
    a = R.uniform(0, 2 * math.pi); d = 330 + 380 * R.random() ** 1.3; x, y = d * math.cos(a) * 1.05, d * math.sin(a) * 1.05
    if max(abs(x), abs(y)) < 325 or min(abs(x), abs(y)) < 18: continue
    o = bpy.data.objects.new("tree", L[f"tree{R.randrange(len(trees))}"]); sc.collection.objects.link(o); o.location = (x, y, -.3); o.rotation_euler.z = R.uniform(0, 6.3); q = R.uniform(.8, 1.25); o.scale = (q, q, q); o.color = (1, 1, 1, 1)
# ground: road grid, pavement, worn grass
def mat(name, fn):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; k = g.N(nt); b = nt.nodes["Principled BSDF"]; p = nt.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; c, h = fn(k, p); nt.links.new(c, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .93
    nt.links.new(k.n("ShaderNodeBump", {"Height": h, "Distance": .08}), b.inputs["Normal"]); nt.links.new(fog(nt, b.outputs[0]), nt.nodes["Material Output"].inputs[0]); return m
def cracks(k, p, s, w): q = k.n("ShaderNodeVectorMath", {0: p, 1: k.n("ShaderNodeTexNoise", {"Vector": p, "Scale": .7, "Detail": 7}, out="Color")}, operation="ADD"); return k.m("MULTIPLY", k.rng(k.vor(q, s), w * .3, w, 1, 0), k.rng(k.noise(p, .13, 4), .42, .55))
def road(k, p):
    c = k.mix(k.rng(k.noise(p, .25, 8, .7), .36, .64), (58, 57, 55), (86, 84, 80)); c = k.mix(k.rng(k.noise(p, .2, 9, .72), .54, .68, 0, .85), c, (90, 80, 60)); ck = k.m("MAXIMUM", cracks(k, p, .19, .02), cracks(k, p, .8, .035)); return k.mix(ck, c, (20, 19, 18)), k.m("SUBTRACT", k.noise(p, 9, 6, .7), k.m("MULTIPLY", ck, 3.0))
def walk(k, p): c = k.mix(k.rng(k.noise(p, .4, 8, .7), .36, .64), (108, 104, 97), (136, 131, 121)); ck = cracks(k, p, .3, .02); c = k.mix(k.rng(k.noise(p, .3, 9, .72), .5, .66, 0, .85), c, (84, 74, 54)); return k.mix(ck, c, (34, 31, 27)), k.noise(p, 7, 6, .7)
def dirt(k, p): c = k.mix(k.rng(k.noise(p, .06, 9, .75), .38, .62), (74, 74, 46), (98, 88, 62)); return k.mix(k.rng(k.noise(p, 2.2, 8, .8), .45, .7), c, (60, 66, 36)), k.noise(p, 2.5, 9, .8)
bpy.ops.mesh.primitive_plane_add(size=6000); bpy.context.object.data.materials.append(mat("dirt", dirt)); rd, wk = mat("road", road), mat("walk", walk)
def strip(x, y, w, h, z, m): bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, z)); o = bpy.context.object; o.scale = (w, h, 1); o.data.materials.append(m)
for c in (-160, 0, 160):
    E = 330 if c == 0 else 200
    for w, z, m in ((40, .4 if c else .41, wk), (24, .43 if c else .44, rd)): strip(0, c, 2 * E, w, z, m); strip(c, 0, w, 2 * E, z + .005, m)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = g.rgb((158, 164, 168)); w.node_tree.nodes["Background"].inputs[1].default_value = .95
l = bpy.data.lights.new("sun", "SUN"); l.energy = 4.2; l.color = (1, .86, .69); l.angle = .02; o = bpy.data.objects.new("sun", l); o.rotation_euler = [math.radians(a) for a in (52, 0, -36)]; sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 4000; cam.data.clip_start = .05
fill = bpy.data.lights.new("fill", "POINT"); fill.shadow_soft_size = .3; fo = bpy.data.objects.new("fill", fill); sc.collection.objects.link(fo)
V = {"spawn": ((3, -60, 5.2), (6, 20, 9), 24, 0), "main_east": ((-52, -3, 5.2), (40, 10, 9), 24, 0), "main_west": ((52, 2, 5.2), (-40, -8, 8), 24, 0), "garage": ((-88, 10, 5.4), (-108, -50, 6), 24, 0), "houses": ((20, 158, 5.2), (90, 190, 9), 24, 0),
     "yards": ((30, 146, 5.4), (90, 108, 8), 24, 0), "above": ((-250, -300, 170), (0, -10, 0), 30, 0), "tower": ((30, 128, 5.2), (80, 70, 30), 22, 0), "shop_in": ((41, 24, 5.4), (30, 42, 4), 18, 700), "house_in": ((-118, 124, 6.5), (-115, 106, 4.6), 18, 700)}
I = [l.strip().split(",") for l in open(os.path.join(g.OUT, "harlow_plan.csv"))]
def inside(piece, grp, a, b, e):                                      # camera a, target b, relative to that piece
    q = next(i for i in I if i[0] == piece and i[8] == grp); M = Matrix.Translation((float(q[1]), float(q[2]), 0)) @ Matrix.Rotation(math.radians(float(q[4])), 4, "Z"); return (tuple(M @ Vector(a)), tuple(M @ Vector(b)), 17, e)
V["shop_in"] = inside("ShopWallDoor", "Shop1", (1.5, 2.6, 5.2), (-3, 16, 3.4), 1500)
V["garage"] = ((-70, 14, 5.4), (-106, -48, 8), 22, 0); V["house_in"] = inside("Porch", "House2", (1.5, 2.2, 6.6), (-1.5, 20, 4.2), 1500); V["kitchen"] = inside("KitchenSinkUnit", "House2", (.3, -14, 6.6), (.3, -2, 3.6), 1500)
V["office_in"] = inside("Safe", "Shop5", (-7, -14, 5.4), (0, 0, 3), 1500)
a = [x for x in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if x in V] or list(V)
print("LOADED", n, len(L), "models")
for v in a:
    p, t, f, e = V[v]; sc.render.resolution_x, sc.render.resolution_y = 1280, 720; sc.cycles.samples = 40; sc.cycles.use_denoising = True; fill.energy = e; fo.location = (p[0], p[1], p[2] + 1.5)
    cam.location = p; cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = f; sc.render.filepath = os.path.join(D, v + ".png"); bpy.ops.render.render(write_still=True); print("SHOT", v, flush=True)
