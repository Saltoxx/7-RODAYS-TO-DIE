"""Puts the baked kit GLBs together, writes out/layouts.json, renders. blender ... -- [house shop] [--leaks]
pos = (x, y, z) studs and yaw = degrees about +Z, both in Blender axes (Z up, fronts face -Y)."""
import sys, os, json, math; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import bpy, gritkit as g
from mathutils import Vector
def ring(walls, z):
    """8 wall names clockwise from the front-left: front L R, right side front back, back R L, left side back front."""
    at = [((-6, -12), 0), ((6, -12), 0), ((12, -6), 90), ((12, 6), 90), ((6, 12), 180), ((-6, 12), 180), ((-12, 6), -90), ((-12, -6), -90)]
    return [(n, (*p, z), yaw) for n, (p, yaw) in zip(walls, at)]
CORN = [(-12, -12), (12, -12), (12, 12), (-12, 12)]; CELL = [(-6, -6), (6, -6), (6, 6), (-6, 6)]
F = 1.5                                                     # house floor height
H = ring(["HouseWallWindow", "HouseWallDoor", "HouseWallWindowB", "HouseWallSolid", "HouseWallWindow", "HouseWallDamaged", "HouseWallSolid", "HouseWallWindowB"], F)
H += ring(["HouseFoundation"] * 8, 0) + [("HouseCorner", (*c, F), i * 90) for i, c in enumerate(CORN)] + [("HouseFloor", (*c, F - .5), i * 90) for i, c in enumerate(CELL)]
H += [("HouseInnerWall", (0, -6, F), 90), ("HouseInnerWallSolid", (0, 6, F), 90)]
H += [("HouseRoofDamaged", (-6, -6, F + 12), 0), ("HouseRoof", (6, -6, F + 12), 0), ("HouseRoof", (-6, 6, F + 12), 180), ("HouseRoofDamaged", (6, 6, F + 12), 180)]
H += [("HouseGableEnd", (-12, 0, F + 12), -90), ("HouseGableEnd", (12, 0, F + 12), 90), ("Porch", (6, -12, 0), 0), ("Chimney", (12, 4, 0), 90), ("FrontDoor", (4.2, -11.75, F + .12), 68)]
S = ring(["ShopWallWindow", "ShopWallDoor", "ShopWallWindow", "ShopWallSolid", "ShopWallDoor", "ShopWallBreach", "ShopWallSolid", "ShopWallSolid"], 0)
S += ring(["ShopParapet", "ShopParapetBroken", "ShopParapet", "ShopParapet", "ShopParapet", "ShopParapetBroken", "ShopParapet", "ShopParapet"], 12)
S += [("ShopCorner", (*c, 0), i * 90) for i, c in enumerate(CORN + [(0, -12), (12, 0), (0, 12), (-12, 0)])] + [("ShopFloor", (*c, 0), i * 90) for i, c in enumerate(CELL)]
S += [("ShopRoof", (*c, 12), 180 * (i % 2)) for i, c in enumerate(CELL)] + [("ShopBeam", (0, -6, 0), 90), ("ShopBeam", (0, 6, 0), 90)]
S += [("ShopSign", (0, -12.78, 9.7), 0), ("ShopMetalDoor", (4.25, -11.85, .27), 62), ("ShopMetalDoor", (7.72, 11.95, .27), 176)]
BUILD = {"House": H, "Shop": S}
VIEWS = {"House": [("eye1", (-17, -35, 4.6), (1, -8, 9)), ("eye2", (33, -26, 4.6), (4, -4, 9.5)), ("eye3", (-28, 27, 4.6), (-2, 3, 9)), ("raised", (-30, -34, 27), (0, 0, 7)), ("inside", (-2, 8, 6.1), (-10, -12, 8)), ("door", (4.5, -23, 4.6), (6, -12, 6))],
         "Shop": [("eye1", (-15, -34, 4.6), (1, -8, 7.5)), ("eye2", (31, -29, 4.6), (3, -4, 7.5)), ("eye3", (-28, 29, 4.6), (-2, 4, 7)), ("raised", (32, -32, 27), (0, 0, 5)), ("inside", (9.5, 9.5, 4.9), (-6, -10, 5)), ("door", (2, -22, 4.6), (5, -12, 6))]}
a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; leaks = "--leaks" in a; which = [n for n in BUILD if n.lower() in a] or list(BUILD)
for n, ps in BUILD.items():
    bad = {p[0] for p in ps if not os.path.exists(os.path.join(g.OUT, p[0], p[0] + ".glb"))}; assert not bad, f"{n} needs {bad}"
json.dump({"axes": "Blender: Z up, fronts face -Y, 1 unit = 1 stud, yaw degrees about +Z", "buildings": {n: [{"piece": p, "pos": list(c), "yaw": y} for p, c, y in ps] for n, ps in BUILD.items()}}, open(os.path.join(g.OUT, "layouts.json"), "w"), indent=1)
os.makedirs(os.path.join(g.OUT, "Buildings"), exist_ok=True)
for name in which:
    g.start(); s = bpy.context.scene; lib = {}; tris = 0
    for piece, pos, yaw in BUILD[name]:
        if piece not in lib:
            bpy.ops.import_scene.gltf(filepath=os.path.join(g.OUT, piece, piece + ".glb")); o = bpy.context.selected_objects[0]
            bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); lib[piece] = o.data; bpy.data.objects.remove(o)
        o = bpy.data.objects.new(piece, lib[piece]); s.collection.objects.link(o); o.location = pos; o.rotation_euler = (0, 0, math.radians(yaw)); tris += g._tris(o.data)
    print("ASSEMBLED", name, len(BUILD[name]), "pieces", tris, "tris")
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes["Background"]
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.clip_start = .05
    s.render.resolution_x, s.render.resolution_y = 1600, 900; s.cycles.samples = 8 if leaks else 64; s.cycles.use_denoising = not leaks
    if leaks:                                                # black building, red outside: any red seen from indoors that is not an opening is a leak
        m = bpy.data.materials.new("k"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.35, .35, .35, 1); s.view_layers[0].material_override = m
        bg.inputs[0].default_value = (1, 0, 0, 1); bg.inputs[1].default_value = 1; l = bpy.data.objects.new("l", bpy.data.lights.new("l", "POINT")); l.data.energy = 3000; s.collection.objects.link(l)
        cam.data.type = "PANO"; cam.data.panorama_type = "EQUIRECTANGULAR"; s.render.resolution_y = 800
        for i, p in enumerate([(-6, 0, 6.5), (6, 0, 6.5)] if name == "House" else [(-5, -5, 5), (5, 5, 5)]):
            cam.location = p; l.location = p; cam.rotation_euler = (math.pi / 2, 0, 0); s.render.filepath = os.path.join(g.OUT, "Buildings", f"{name}_leak{i}.png"); bpy.ops.render.render(write_still=True)
        continue
    bg.inputs[0].default_value = g.rgb((150, 160, 168)); bg.inputs[1].default_value = 1.05
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = 5.2; l.data.color = (1, .87, .7); l.data.angle = .03; l.rotation_euler = (math.radians(52), 0, math.radians(-38 if name == "House" else 35)); s.collection.objects.link(l)
    bpy.ops.mesh.primitive_plane_add(size=900); f = bpy.context.object; m = bpy.data.materials.new("floor"); m.use_nodes = True; f.data.materials.append(m)
    k = g.N(m.node_tree); b = m.node_tree.nodes["Principled BSDF"]; p = m.node_tree.nodes.new("ShaderNodeNewGeometry").outputs["Position"]
    c = k.mix(k.rng(k.noise(p, .25, 10, .7), .4, .62), (66, 57, 43), (96, 88, 68)); c = k.mix(k.rng(k.noise(p, 3, 8, .75), .5, .7), c, (58, 58, 38)); m.node_tree.links.new(c, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 1
    m.node_tree.links.new(k.n("ShaderNodeBump", {"Height": k.noise(p, 2, 10, .7), "Distance": .5}), b.inputs["Normal"])
    lamp = bpy.data.objects.new("lamp", bpy.data.lights.new("lamp", "POINT")); lamp.data.shadow_soft_size = .3; s.collection.objects.link(lamp)
    for suf, loc, tgt in [v for v in VIEWS[name] if "--inside" not in a or v[0] == "inside"]:
        lamp.location = loc; lamp.data.energy = 2500 if suf == "inside" else 0                 # hand lamp, so the room can be judged
        cam.location = loc; cam.data.lens = 18 if suf == "inside" else 26; cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(g.OUT, "Buildings", f"{name}_{suf}.png"); bpy.ops.render.render(write_still=True)
print("DONE")
