"""Small player fort from the baked GLBs: renders out/_base/*.png and writes out/layouts_base.json.  -- [quick]"""
import os, sys, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
from mathutils import Euler
QUICK = "quick" in sys.argv; g.start(5); D = os.path.join(g.OUT, "_base"); os.makedirs(D, exist_ok=True)
lib, items = {}, []; sc = bpy.context.scene

def put(name, x, y, z=0.0, yaw=0.0):
    """Blender studs: bottom-centre position, yaw in degrees about up."""
    if name not in lib:
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(g.OUT, name, name + ".glb"))
        ob = next(o for o in set(bpy.data.objects) - old if o.type == "MESH"); m = ob.matrix_world.copy(); ob.parent = None; ob.data.transform(m)
        for o in set(bpy.data.objects) - old: bpy.data.objects.remove(o) if o is not ob else None
        me = ob.data; bpy.data.objects.remove(ob); lib[name] = me
    o = bpy.data.objects.new(name, lib[name]); sc.collection.objects.link(o); o.location = (x, y, z); o.rotation_euler.z = math.radians(yaw)
    items.append({"model": name, "pos": [round(v, 3) for v in (x, y, z)], "yaw": yaw}); return o

def blk(name, c, r, lv, yaw=None):                               # grid cell: column, row (0 = front), level
    put(name, c * 4 - 10, r * 4, lv * 4, R.choice((0, 90, 180, 270)) if yaw is None else yaw)
P, C, N, F = "PlankBlock", "CobbleBlock", "ConcreteBlock", "WoodFrame"
front = [[C, C, "CobbleBlockDamaged", None, C, N], [C, "IronBars", P, None, P, N], [P, P, P, P, P, N]]
for lv, row in enumerate(front):
    for c, n in enumerate(row):
        if n: blk(n, c, 0, lv, 0 if n in ("IronBars", "CobbleBlockDamaged") else None)
left = [[C, C, C, C], [P, "PlankBlockDamaged", P, P], [None, P, None, P]]; right = [[N, C, C, N], [N, "IronBars", P, N], [N, P, None, N]]
for lv in range(3):
    for r in range(4):
        if left[lv][r]: blk(left[lv][r], 0, r + 1, lv, 270 if "Damaged" in left[lv][r] else None)
        if right[lv][r]: blk(right[lv][r], 5, r + 1, lv, 90 if right[lv][r] == "IronBars" else None)
for c in range(1, 5):
    blk(C if c < 4 else N, c, 4, 0); blk(P, c, 4, 1)
put("WoodDoor", 2, -1.35, .03)
# parapet of half panels and frames along the roof edge, corner tower on the right
for c, n in enumerate(("PlankPanel", None, "PlankPanel", "PlankPanel", "WoodFrame")):
    if n: put(n, c * 4 - 10, -1.5 if "Panel" in n else 0, 12, 0)
put("PlankPanel", -11.5, 0.0, 12, 90)
blk(N, 5, 0, 3); blk("SteelBlock", 5, 1, 2); put("ConcretePanel", 10, 1.5, 16); put("ConcretePanel", 11.5, -.5, 16, 90)
for z in (0, 4, 8, 12): put("Ladder", 9.4, -2.36, z, 0)
put("Floodlight", -2.2, .3, 12, 12); put("Barricade", -2, -2.2, 0)
# defences out front
for x, y, w in ((-10.6, -7.4, 0), (-6.4, -7.0, 90), (-2.3, -7.5, 180), (6.6, -7.2, 0), (10.8, -7.6, 270)): put("SpikeTrap", x, y, -.05, w + R.uniform(-5, 5))
put("BarbedWire", -8.5, -12.6, 0, 4); put("BarbedWire", 9.4, -12.8, 0, -5)
put("SandbagWall", -8.4, -4.0, 0, 2); put("Palisade", 16.1, 1.2, 0, 9); put("Palisade", -16.2, 1.0, 0, -10)
for x, y in ((-19.5, -8.2), (19.8, -7.4)): put("FencePost", x, y, -.02, R.uniform(-15, 15))
# yard and inside
put("Campfire", 4.6, -17.5, 0, 25); put("StorageCrate", 7.4, -4.2, 0, -14); put("StorageCrateLid", 7.42, -4.2, 2.0, -11); put("Generator", 13.6, -5.0, 0, -28)
put("Workbench", -6.35, 10.2, 0, 90); put("Forge", 4.4, 11.9, 0, -4); put("CementMixer", 15.5, 9.5, 0, 35)
blk(P, 1, 1, 0); put("PlankStairs", -2, 4, 0, 90)                 # firing step under the barred window
json.dump({"units": "studs", "grid": 4, "axes": "Blender: x right, y away from the front, z up; pos = bottom centre; yaw = degrees about up. Roblox: Vector3(x, z, -y), same yaw",
           "door_hinge_offset": {"WoodDoor": [-1.98, 0, 0], "SteelDoor": [-1.98, 0, 0]}, "items": items}, open(os.path.join(g.OUT, "layouts_base.json"), "w"), indent=1)

# ---- setting: trampled ground, dead grass, haze, low sun
def mat(name, fn):
    m = bpy.data.materials.new(name); m.use_nodes = True; k = g.N(m.node_tree); fn(m, k, m.node_tree.nodes["Principled BSDF"]); return m
HAZE = (150, 148, 140)
def ground(m, k, b):
    p = m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; L = m.node_tree.links
    c = k.mix(k.rng(k.noise(p, .16, 8, .7), .38, .62), (70, 60, 44), (96, 86, 62)); c = k.mix(k.rng(k.noise(p, .07, 5), .5, .62), c, (74, 74, 46)); c = k.mix(k.rng(k.noise(p, 2.4, 8, .75), .5, .68, 0, .7), c, (46, 38, 29))
    L.new(c, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 1
    L.new(k.n("ShaderNodeBump", {"Height": k.noise(p, 1.3, 10, .72), "Distance": .5, "Strength": .9}), b.inputs["Normal"])
    d = k.n("ShaderNodeCameraData", out="View Distance"); mx = m.node_tree.nodes.new("ShaderNodeMixShader"); e = k.n("ShaderNodeEmission", {"Color": g.rgb(HAZE), "Strength": .62})
    L.new(k.rng(d, 60, 420), mx.inputs[0]); L.new(b.outputs[0], mx.inputs[1]); L.new(e, mx.inputs[2]); L.new(mx.outputs[0], m.node_tree.nodes["Material Output"].inputs[0])
bpy.ops.mesh.primitive_plane_add(size=3000); bpy.context.object.data.materials.append(mat("ground", ground))
def gm(col): return mat("grass", lambda m, k, b: (setattr(b.inputs["Base Color"], "default_value", g.rgb(col)), setattr(b.inputs["Roughness"], "default_value", .9)))
clumps = []
for col in ((108, 98, 62), (84, 84, 48), (122, 108, 76)):
    v, f = [], []
    for _ in range(26):
        x, y, a, h, l = R.gauss(0, .3), R.gauss(0, .3), R.uniform(0, 6.3), R.uniform(.5, 1.5), R.uniform(.1, .6); cx, cy = math.cos(a), math.sin(a); n = len(v)
        v += [(x - cy * .024, y + cx * .024, -.05), (x + cy * .024, y - cx * .024, -.05), (x + cx * l * .4 + cy * .025, y + cy * l * .4, h * .6), (x + cx * l, y + cy * l, h)]; f += [(n, n + 1, n + 2), (n, n + 2, n + 3)]
    me = bpy.data.meshes.new("grass"); me.from_pydata(v, [], f); me.materials.append(gm(col)); clumps.append(me)
for _ in range(5200):
    x, y = R.uniform(-60, 60), R.uniform(-34, 70)
    if -14 < x < 14 and -10 < y < 20 or noise.noise(Vector((x * .09, y * .09, 3))) < -.05: continue
    o = bpy.data.objects.new("grass", R.choice(clumps)); sc.collection.objects.link(o); o.location = (x, y, 0); o.rotation_euler.z = R.uniform(0, 6.3); o.scale = [R.uniform(.3, .8)] * 3
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; k = g.N(w.node_tree); tc = w.node_tree.nodes.new("ShaderNodeTexCoord").outputs["Generated"]
sx = w.node_tree.nodes.new("ShaderNodeSeparateXYZ"); w.node_tree.links.new(tc, sx.inputs[0])
sky = k.mix(k.rng(sx.outputs[2], 0, .5), HAZE, (104, 116, 128)); sky = k.mix(k.rng(k.noise(k.scale(tc, (1, 1, 3.2)), 2.1, 8, .6), .45, .7, 0, .6), sky, (176, 174, 168))
bg = w.node_tree.nodes["Background"]; w.node_tree.links.new(sky, bg.inputs[0]); bg.inputs[1].default_value = 1.05
l = bpy.data.lights.new("sun", "SUN"); l.energy = 6.0; l.color = (1, .84, .66); l.angle = .02; o = bpy.data.objects.new("sun", l); o.rotation_euler = [math.radians(a) for a in (56, 0, -38)]; sc.collection.objects.link(o)
for p, e, c, rad in (((4.3, 10.9, 3.5), 260, (1, .42, .14), .5), ((-5.6, 8.6, 7.2), 420, (1, .78, .5), .25), ((3.5, 6.5, 7.5), 200, (1, .82, .6), .4)):   # forge glow, work lamps
    l = bpy.data.lights.new("p", "POINT"); l.energy = e * 1.6; l.color = c; l.shadow_soft_size = rad; o = bpy.data.objects.new("p", l); o.location = p; sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 5000
sc.render.resolution_x, sc.render.resolution_y = (1100, 620) if QUICK else (1920, 1080); sc.cycles.samples = 48 if QUICK else 128; sc.cycles.use_denoising = True
for n, p, t, f in (("eye", (-9, -31, 4.6), (.5, 0, 7.4), 25), ("raised", (-27, -33, 31), (0, 2, 5), 31), ("inside", (.2, 13.4, 5.0), (-1.6, 0, 4.6), 17)):
    sc.view_settings.exposure = .7 if n == "inside" else .45; cam.location = p; cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = f
    sc.render.filepath = os.path.join(D, f"fort_{n}.png"); bpy.ops.render.render(write_still=True)
print("DONE base", len(items), "items", sum(g._tris(lib[i["model"]]) for i in items), "tris")
