"""Ruined street from the baked GLBs: renders out/_street/*.png and writes out/layouts_street.json.
Every material is backface-culled like Roblox, so holes and inside-out faces show up here."""
import sys, os, math, json; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy, gritkit as g
from mathutils import Vector
g.start(5); R = g.rng; D = os.path.join(g.OUT, "_street"); os.makedirs(D, exist_ok=True); sc = bpy.context.scene; L = {}
CURB = .5; ITEMS = [("WreckedSedan", -5, -3, 0, -24), ("WreckedPickup", 6.5, 8.5, 0, 158), ("WreckedSedanBurnt", -5.5, 19, 0, 62), ("RoadBarrier", -4, 33, 0, 5), ("RoadBarrier", 7.4, 32, 0, -11),
    ("SawhorseBlock", 6.5, -6.5, 0, 14), ("UtilityPole", 15.5, 9, CURB, 8), ("StopSign", 13.6, -1, CURB, -6), ("FireHydrant", 13.9, -7.5, CURB, -35), ("TrashPile", 17, 2.5, CURB, -20), ("Dumpster", 18, 17, CURB, -86),
    ("FuelPump", -14.6, 4, CURB, 28), ("ChainLinkFence", -18, -4, CURB, 90), ("ChainLinkFence", -18, 8, CURB, 90), ("ChainLinkFence", -18, 20, CURB, 90), ("Mailbox", -13.6, -10, CURB, 60), ("TyreStack", -15, 12, CURB, 20), ("OilDrum", -15.4, 16.6, CURB, 40), ("OilDrumPaint", -13.9, 18.2, CURB, 200), ("Pallet", 14.4, 23, CURB, 70)]
for n, x, y, z, yaw in ITEMS:
    if n not in L:
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(g.OUT, n, n + ".glb")); new = set(bpy.data.objects) - old
        ob = next(o for o in new if o.type == "MESH"); L[n] = ob.data; L[n].transform(ob.matrix_world)
        for o in new: bpy.data.objects.remove(o)
        nt = L[n].materials[0].node_tree; out = next(q for q in nt.nodes if q.type == "OUTPUT_MATERIAL"); mx = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(nt.nodes.new("ShaderNodeNewGeometry").outputs["Backfacing"], mx.inputs[0]); nt.links.new(out.inputs[0].links[0].from_socket, mx.inputs[1]); nt.links.new(nt.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], out.inputs[0])
    o = bpy.data.objects.new(n, L[n]); sc.collection.objects.link(o); o.location = (x, y, z); o.rotation_euler.z = math.radians(yaw)
json.dump({"units": "studs", "axes": "Blender: x right, y away, z up; pos = bottom centre; yaw = degrees about up. Roblox: Vector3(x, z, -y), same yaw", "road_width": 24, "curb_height": CURB,
           "items": [{"model": n, "pos": [x, y, z], "yaw": w} for n, x, y, z, w in ITEMS]}, open(os.path.join(g.OUT, "layouts_street.json"), "w"), indent=1)
HAZE = (146, 146, 142)
def mat(name, fn):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; k = g.N(nt); b = nt.nodes["Principled BSDF"]; p = nt.nodes.new("ShaderNodeNewGeometry").outputs["Position"]; s = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(p, s.inputs[0])
    c, h = fn(k, p, s.outputs); nt.links.new(c, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .93; nt.links.new(k.n("ShaderNodeBump", {"Height": h, "Distance": .06}), b.inputs["Normal"])
    mx = nt.nodes.new("ShaderNodeMixShader"); e = k.n("ShaderNodeEmission", {"Color": g.rgb(HAZE), "Strength": .7}); nt.links.new(k.rng(k.n("ShaderNodeCameraData", out="View Distance"), 45, 330), mx.inputs[0]); nt.links.new(b.outputs[0], mx.inputs[1]); nt.links.new(e, mx.inputs[2]); nt.links.new(mx.outputs[0], nt.nodes["Material Output"].inputs[0]); return m
def cracks(k, p, sc_, w):
    q = k.n("ShaderNodeVectorMath", {0: p, 1: k.n("ShaderNodeTexNoise", {"Vector": p, "Scale": .7, "Detail": 7}, out="Color")}, operation="ADD"); return k.m("MULTIPLY", k.rng(k.vor(q, sc_), w * .3, w, 1, 0), k.rng(k.noise(p, .13, 4), .42, .55))
def road(k, p, s):
    c = k.mix(k.rng(k.noise(p, .25, 8, .7), .36, .64), (58, 57, 55), (88, 86, 81)); c = k.mix(k.rng(k.noise(p, 14, 3), .5, .75), c, (116, 112, 104))
    ln = k.m("MULTIPLY", k.rng(k.m("ABSOLUTE", k.m("SUBTRACT", k.m("ABSOLUTE", s[0]), .35)), .14, .16, 1, 0), k.rng(k.noise(p, 1.7, 9, .75), .44, .52)); c = k.mix(k.m("MULTIPLY", ln, .8), c, (150, 122, 58))
    c = k.mix(k.rng(k.noise(p, .45, 9, .72), .54, .68, 0, .85), c, (92, 80, 60)); ck = k.m("MAXIMUM", cracks(k, p, .19, .02), cracks(k, p, .8, .035)); return k.mix(ck, c, (20, 19, 18)), k.m("SUBTRACT", k.noise(p, 9, 6, .7), k.m("MULTIPLY", ck, 3.0))
def walk(k, p, s):
    c = k.mix(k.rng(k.noise(p, .4, 8, .7), .36, .64), (112, 108, 100), (142, 137, 126)); j = k.rng(k.m("ABSOLUTE", k.m("SUBTRACT", k.m("FRACT", k.m("ADD", k.m("DIVIDE", s[1], 5.0), 100.0)), .5)), .487, .492); ck = k.m("MAXIMUM", j, cracks(k, p, .3, .02))
    c = k.mix(k.rng(k.noise(p, .5, 9, .72), .5, .66, 0, .85), c, (86, 74, 54)); return k.mix(ck, c, (34, 31, 27)), k.m("SUBTRACT", k.noise(p, 7, 6, .7), k.m("MULTIPLY", ck, 3.0))
def dirt(k, p, s): return k.mix(k.rng(k.noise(p, .2, 9, .75), .38, .62), (68, 60, 44), (98, 90, 66)), k.noise(p, 1.5, 9, .75)
def slab(x0, x1, z, m, h=.5): bpy.ops.mesh.primitive_cube_add(size=1, location=((x0 + x1) / 2, 60, z - h / 2)); o = bpy.context.object; o.scale = (x1 - x0, 400, h); o.data.materials.append(m)
rd, wk = mat("road", road), mat("walk", walk); slab(-12, 12, 0, rd); slab(-19.5, -12, CURB, wk, 1); slab(12, 21, CURB, wk, 1)
bpy.ops.mesh.primitive_plane_add(size=3000, location=(0, 0, .3)); pl = bpy.context.object; pl.data.materials.append(mat("dirt", dirt))
import bmesh; bm = bmesh.new()                                      # dirt plane with the road corridor left out
for a, b in ((-1500, -19), (20.5, 1500)): bm.faces.new([bm.verts.new(v) for v in ((a, -140, 0), (b, -140, 0), (b, 1500, 0), (a, 1500, 0))])
bm.to_mesh(pl.data)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = g.rgb((148, 154, 158)); w.node_tree.nodes["Background"].inputs[1].default_value = .95
l = bpy.data.lights.new("sun", "SUN"); l.energy = 4.2; l.color = (1, .86, .69); l.angle = .02; o = bpy.data.objects.new("sun", l); o.rotation_euler = [math.radians(a) for a in (52, 0, -36)]; sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 3000; cam.data.clip_start = .05
fill = bpy.data.lights.new("fill", "POINT"); fill.energy = 0; fill.shadow_soft_size = .3; fo = bpy.data.objects.new("fill", fill); sc.collection.objects.link(fo)
def V(n, k, p): return next(o for o in sc.objects if o.name == n and (bpy.context.view_layer.update() or 1)).matrix_world @ Vector(p)
S, T, B = "WreckedSedan", "WreckedPickup", "WreckedSedanBurnt"
VIEWS = [("street", (-1.5, -27, 4.6), (1.5, 6, 3.6), 26, 0), ("street2", (10.5, 29, 4.6), (-3, 3, 2.2), 26, 0)]
VIEWS += [(f"check_{t}_{a}", V(n, 0, p), V(n, 0, q), f, e) for n, t in ((S, "sedan"), (T, "pickup")) for a, p, q, f, e in (("rear", (-7, 14, 4.6), (0, 2, 2), 30, 0), ("side", (15, 1, 4.6), (0, 0, 2), 30, 0), ("inside", (-1.1, .3 if n == S else -.35, 3.75 if n == S else 4.5), (.4, -4, 2.6 if n == S else 3.2), 16, 25))]
VIEWS += [("check_fence", (-9, 0, 4.6), (-18, 1, 4), 30, 0), ("check_sign", (10, -9, 4.6), (13.8, -1, 4.6), 32, 0)]
for n, p, t, f, e in VIEWS:
    big = n.startswith("street"); sc.render.resolution_x, sc.render.resolution_y = (1920, 1080) if big else (800, 520); sc.cycles.samples = 96 if big else 32; sc.cycles.use_denoising = True
    cam.location = p; cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = f; fill.energy = e; fo.location = p
    sc.render.filepath = os.path.join(D, n + ".png"); bpy.ops.render.render(write_still=True)
print("DONE street", len(ITEMS), sum(g._tris(L[i[0]]) for i in ITEMS), "tris")
