"""Places the finished interior GLBs in a looted living room + kitchen corner and a wrecked shop aisle, renders both at eye level
and writes out/layouts_interior.json.   -- [room|shop] [--draft]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
DRAFT = "--draft" in sys.argv; WHICH = [a for a in ("room", "shop") if a in sys.argv] or ["room", "shop"]
JS = os.path.join(g.OUT, "layouts_interior.json"); layouts = json.load(open(JS))["scenes"] if os.path.exists(JS) else {}
cache = {}; items = []
def st(n): return json.load(open(os.path.join(g.OUT, n, "stats.json")))
def place(n, M):
    if n not in cache:
        before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(g.OUT, n, n + ".glb")); new = [o for o in bpy.data.objects if o not in before]
        ob = next(o for o in new if o.type == "MESH"); cache[n] = (ob, ob.matrix_world.copy()); ob.hide_render = True
        if n == "WaterJarGlass":
            for nd in ob.data.materials[0].node_tree.nodes:
                if nd.type == "BSDF_PRINCIPLED": nd.inputs["Alpha"].default_value = .3
    src, m0 = cache[n]; o = bpy.data.objects.new(n, src.data); bpy.context.scene.collection.objects.link(o); o.matrix_world = M @ m0
    e = M.to_euler(); items.append({"model": n, "pos": [round(v, 3) for v in M.translation], "rot_xyz_deg": [round(math.degrees(v), 1) for v in e]}); return M
def put(n, x, y, z=0, rz=0, rx=0, ry=0, parts=()):
    """parts: [(child, 0..1 how far open)]"""
    M = place(n, TR((x, y, z), (rx, ry, rz)))
    for c, k in parts:
        a = st(c)["attach"]; T = Matrix.Translation(a["at"])
        if "slide" in a: T = Matrix.Translation(Vector(a["slide"]) * k) @ T
        elif "open_deg" in a: T = T @ Matrix.Rotation(math.radians(a["open_deg"] * k), 4, a["axis"])
        place(c, M @ T); items[-1].update(parent=n, open=k)
    return M
def scatter(n, x0, x1, y0, y1, mats=("plaster",)):
    for _ in range(n): r = R.uniform(.05, .17); ob = rock((R.uniform(x0, x1), R.uniform(y0, y1), r * .3), r, R.choice(mats), sub=1)
def papers(n, x0, x1, y0, y1):
    for i in range(n): B((R.uniform(x0, x1), R.uniform(y0, y1), .035 + .004 * i), (.6, .82, .012), "paper", (0, 0, R.uniform(0, 360)), bevel=0, cuts=3, jitter=.05)
def shoot(name, cams, expo):
    s = bpy.context.scene; s.render.resolution_x, s.render.resolution_y = (960, 540) if DRAFT else (1600, 900); s.cycles.samples = 48 if DRAFT else 220; s.cycles.use_denoising = True; s.view_settings.exposure = expo; s.view_settings.look = "AgX - Medium High Contrast"
    for i, (loc, tgt, lens) in enumerate(cams):
        c = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); s.collection.objects.link(c); s.camera = c; c.data.lens = lens; c.location = loc; c.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        s.render.filepath = os.path.join(g.OUT, f"interior_{name}_{i + 1}.png"); bpy.ops.render.render(write_still=True); print("DONE", s.render.filepath)
def light(kind, loc, rot, e, col, size=1):
    l = bpy.data.lights.new("l", kind); l.energy = e; l.color = col
    if kind == "SUN": l.angle = .02
    else: l.shape = "RECTANGLE"; l.size, l.size_y = size
    o = bpy.data.objects.new("l", l); o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]; bpy.context.scene.collection.objects.link(o)
def world(col, e): w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = g.rgb(col); b.inputs[1].default_value = e
def wall_y(y, x0, x1, H, holes, mat="wallp"):
    """holes: [(x0, x1, z0, z1)] left to right"""
    x = x0
    for a, b, c, d in holes: B(((x + a) / 2, y, H / 2), (a - x, .4, H), mat, bevel=0, grain="X"); B(((a + b) / 2, y, c / 2), (b - a, .4, c), mat, bevel=0, grain="X"); B(((a + b) / 2, y, (d + H) / 2), (b - a, .4, H - d), mat, bevel=0, grain="X"); x = b
    B(((x + x1) / 2, y, H / 2), (x1 - x, .4, H), mat, bevel=0, grain="X")

g.MATS["wallp"] = ("stone", (158, 148, 122), (124, 112, 88), {"cracks": .8})
def wallhook(n, ch, nt):
    """old painted plaster: damp from the ceiling and skirting, patches fallen off to grey undercoat"""
    p = nt.nodes["Geometry"].outputs["Position"]; s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(p, s.inputs[0]); z = s.outputs[2]
    d = n.noise(p, .42, 8, .62); fall = n.rng(d, .60, .607); c = ch["color"]
    c = n.mix(n.m("MULTIPLY", n.rng(n.noise(n.scale(p, (1.2, 1.2, .16)), 1.0, 6), .46, .7), .6), c, (92, 74, 48))
    c = n.mix(n.m("MULTIPLY", n.rng(z, 0, 2.6, 1, 0), n.rng(n.noise(p, .9, 6), .35, .6)), c, (72, 62, 44)); c = n.mix(n.m("MULTIPLY", n.rng(z, 6.2, 9, 0, .8), n.rng(n.noise(p, .6, 6), .4, .62)), c, (64, 54, 38))
    c = n.mix(n.m("MULTIPLY", n.rng(d, .585, .60), .5), c, (66, 58, 46)); ch["color"] = n.mix(fall, c, n.mix(n.rng(n.noise(p, 5, 5), .35, .65), (96, 90, 80), (128, 122, 110))); bump_add(n, nt, fall, -1.5)
HOOKS["wallp"] = wallhook

def room():
    # shell: boards, plaster, skirting, window, ceiling with fallen patch
    for i in range(22): 
        x = -10.4 + i * .97 + .1; y = R.uniform(-3, 3)
        g.plank((x, (y - 14) / 2, -.06), (.95, y + 14, .12), R.choice(["wood", "wood_old", "wood"]), (0, 0, 0), .012, .02); g.plank((x, (y + 7.2) / 2, -.06), (.95, 7.2 - y, .12), R.choice(["wood", "wood_old", "wood"]), (0, 0, 0), .012, .02)
    B((0, -3, -.3), (24, 24, .3), "steel_dark", bevel=0)
    wall_y(7.2, -10.2, 11, 9, [(2.2, 6.2, 3.3, 7.3)]); B((-10.2, -3, 4.5), (.4, 21, 9), "wallp", bevel=0); B((10.8, 1.5, 4.5), (.4, 12, 9), "wallp", bevel=0)
    B((0, -3, 9.15), (22, 21, .3), "wallp", bevel=0)
    g.plank((-4, 6.94, .3), (12.4, .12, .6), "cupboard", warp=.01); g.plank((6.5, 6.94, .3), (8.4, .12, .6), "cupboard", warp=.01); g.plank((-9.94, 0, .3), (.12, 14, .6), "cupboard", warp=.01); g.plank((10.54, 1.5, .3), (.12, 11, .6), "cupboard", warp=.01)
    for z in (3.25, 7.35): g.plank((4.2, 6.95, z), (4.7, .3, .24), "cupboard", warp=.01)
    for x in (2.1, 6.3): g.plank((x, 6.95, 5.3), (.24, .2, 4.2), "cupboard", warp=.01)
    B((4.2, 7.15, 5.3), (.1, .1, 4), "cupboard"); B((4.2, 7.15, 5.6), (4, .1, .1), "cupboard")
    for z, a in ((4.3, 7), (5.9, -5)): g.plank((4.1, 7.5, z), (4.8, .12, .7), "wood_old", (0, a, 0), .02, .1)
    # kitchen run
    put("Stove", -8.55, 5.9, parts=[("StoveDoor", .9)]); put("KitchenSinkUnit", -5.2, 5.9, parts=[("KitchenSinkDoor", .8)]); put("KitchenCupboard", -4.9, 7.0, 4.9, parts=[("KitchenCupboardDoor", .75)]); put("Fridge", -1.75, 5.75, rz=-4, parts=[("FridgeDoor", .8)])
    put("MedicineCabinet", -9.05, 7.0, 5.1, parts=[("MedicineCabinetDoor", .6)])
    # living side
    put("Curtains", 4.2, 7.0, .95); put("Sofa", 4.6, 5.0, rz=2); put("FloorLamp", 9.3, 5.7, rz=30); put("Armchair", 8.6, .9, rz=-68); put("Rug", 4.4, .9, rz=6); put("Bookshelf", -9.3, 1.0, rz=90)
    put("CRTTelevision", 8.9, -2.3, rz=-62)
    put("TableWood", -3.6, .8, rz=14); put("ChairWood", -5.9, -.9, rz=128); put("ChairBroken", .7, -1.6, rz=35)
    put("TrashCan", 9.2, 3.5, rz=-60); put("TrashCanLid", 1.7, 3.55, .13, rz=20); put("DuffelBag", 4.0, 1.4, .05, rz=-24) ; put("CardboardStack", -8.4, -3.6, rz=70)
    # pickups people would actually find
    for a in (("FoodCan", -5.0, -2.7, 0, 30), ("FoodCan", -1.2, 1.2, 0, 100), ("BandageRoll", 6.2, -.6, .05, 40), ("ClothPile", 1.7, .9, 0, 30), ("Schematic", 6.6, 1.3, .06, -20), ("PillBottle", -3.75, 5.3, 3.02, 0), ("TapeRoll", -1.9, -2.5, 0, 0)): put(*a)
    put("WaterJar", -6.9, 5.35, 3.02); put("WaterJarGlass", -6.9, 5.35, 3.02)
    scatter(60, -9, 9.5, -7, 6); papers(12, -8, 8, -6, 4)
    for i in range(6): g.plank((R.uniform(-7, 8), R.uniform(-5, 3), .08 + .01 * i), (R.uniform(.8, 2.2), .1, .05), "wood_fresh", (0, 0, R.uniform(0, 180)), .02, .15)
    world((150, 162, 172), .9); light("SUN", (0, 0, 0), (-52, 0, 22), 16, (1, .86, .66)); light("AREA", (4.2, 6.6, 5.3), (-90, 0, 0), 500, (.82, .9, 1), (4, 4)); light("AREA", (-2, -9, 8.2), (32, 0, 0), 900, (.95, .93, .88), (9, 3))
    shoot("room", [((1.2, -9.2, 4.6), (.2, 6, 2.7), 21), ((.4, .9, 4.6), (-6.2, 6.3, 2.7), 20), ((0, -3.8, 4.6), (6.4, 4.5, 2.3), 24)], 1.35)

g.MATS["lino"] = ("plain", (142, 138, 116), (112, 106, 86), {"rough": .5}); g.MATS["lino2"] = ("plain", (74, 92, 82), (56, 70, 62), {"rough": .5}); HOOKS["lino"] = HOOKS["lino2"] = grime(amt=1.2)
def shop():
    B((0, 6, -.2), (26, 40, .3), "concrete", bevel=0)
    for i in range(12):
        for j in range(17):
            if noise.noise(Vector((i * .45, j * .45, 3))) > .33: continue                       # tiles lifted
            B((-11 + i * 2, -10 + j * 2, -.02), (1.985, 1.985, .06), "lino" if (i + j) % 2 else "lino2", (R.uniform(-.25, .25), R.uniform(-.25, .25), 0), bevel=0)
    wall_y(20.2, -12, 12, 11, [(-6.5, 5.5, 1.6, 8)], "wallp"); B((-12.2, 6, 5.5), (.4, 30, 11), "wallp", bevel=0); B((12.2, 6, 5.5), (.4, 30, 11), "wallp", bevel=0)
    for x in (-2.5, 1.5): B((x, 20.2, 4.8), (.2, .2, 6.4), "steel_dark", grain="Z")
    for i, (x, z, a) in enumerate(((-4.4, 5.9, 4), (-.5, 3.2, -6), (3.4, 5.2, 8), (3.3, 2.7, -2))): g.plank((x, 20.0, z), (4.6, .12, .8), "wood_old", (0, a, 0), .02, .1)
    # suspended ceiling: grid with missing tiles, hanging tube light
    for i in range(6):
        for j in range(8):
            if noise.noise(Vector((i * .7, j * .7, 9))) > .16: continue
            B((-10 + i * 4, -7 + j * 4, 10.6), (3.9, 3.9, .12), "plaster", (R.uniform(-1, 1), R.uniform(-1, 1), 0), bevel=0)
    for i in range(7): B((-12 + i * 4, 6, 10.55), (.12, 32, .12), "metal_shop", bevel=0)
    for j in range(9): B((0, -9 + j * 4, 10.55), (24, .12, .12), "metal_shop", bevel=0)
    B((0, 6, 11.6), (26, 40, .3), "steel_dark", bevel=0)
    B((.6, 9, 9.0), (1.1, 4.4, .22), "metal_shop", (17, 0, 4)); 
    for y, l in ((7.1, 1.0), (10.9, 2.1)): g.tube([(.6, y, 10.6), (.62, y - .02, 10.6 - l)], .02, "steel_dark", 4)
    for x in (.3, .9): g.cyl((x, 9, 8.86), .09, 4.0, "porcelain", 7, (107, 0, 4), bevel=0)
    # aisle: left run faces +X, right run faces -X
    for j, y in enumerate((-2.4, 1.65, 5.75, 9.8)):
        put(("ShelfGondolaBare", "ShelfGondolaBroken", "ShelfGondola", "ShelfGondolaBare")[j], -4.3, y, rz=90 + (3 if j == 1 else 0)); put(("ShelfGondola", "ShelfGondolaBare", "ShelfGondolaBroken", "ShelfGondola")[j], 3.9, y + .1, rz=-90 + (-4 if j == 2 else 0), ry=0)
    put("ShelfGondolaBroken", .9, 14.0, rz=8)                                             # end of the aisle
    put("Desk", -5.6, 15.2, rz=18); put("CashRegister", -5.3, 15.2, 2.56, rz=8, parts=[("CashRegisterDrawer", .7)])
    put("CardboardStack", -1.2, 7.2, rz=30); put("TrashCan", 2.2, 3.1, .97, rx=88, rz=38); put("TrashCanLid", .4, 1.4, .13, rz=40); put("Backpack", -2.2, 2.2, rz=48, rx=-12); put("FilingCabinet", 8, 17.6, rz=-10, parts=[("FilingDrawer", .8)])
    for a in (("FoodCan", -1.2, -1.8, 0, 20), ("FoodCan", .9, .2, 0, 170), ("FuelCan", 1.7, -1.4, 0, -30), ("CarBattery", -2.3, -.9, 0, 40), ("ClothPile", .3, 4.6, 0, 10), ("ScrapMetalPile", 1.7, 9.4, 0, 60), ("AmmoBox", -1.9, 4.6, 0, 60)): put(*a)
    for i in range(16):
        x, y = R.uniform(-2.9, 2.5), R.uniform(-3, 9)
        if i % 2: can((x, y, .16), .15, .42, GOODS[i % 5], (90, 0, R.uniform(0, 360)), 14, .3)
        else: carton((x, y, .11), (.44, .62, .2), CARTONS[i % 3], (0, 0, R.uniform(0, 180)))
    scatter(90, -3.4, 3, -5, 15); papers(18, -3, 2.8, -4, 12)
    world((150, 162, 172), .32); light("SUN", (0, 0, 0), (-62, 0, 14), 8, (1, .87, .68)); light("AREA", (-.5, 21, 5), (-90, 0, 0), 1500, (.84, .91, 1), (12, 6)); light("AREA", (0, -6, 9.5), (35, 0, 0), 420, (.95, .93, .88), (8, 2)); light("AREA", (0, 5, 10.2), (0, 0, 0), 260, (.9, .94, 1), (3, 8))
    shoot("shop", [((-.3, -8.2, 4.6), (-.2, 10, 3.0), 24), ((1.6, -1.2, 4.6), (-3.6, 6.4, 2.2), 24)], 1.0)

for w in WHICH:
    g.start(11); cache.clear(); items = []; {"room": room, "shop": shop}[w]()
    layouts[w] = items
json.dump({"units": "studs, Blender axes: Z up, fronts face -Y; Roblox position = (x, z, -y)", "rotation": "XYZ euler, degrees, Blender axes", "scenes": layouts}, open(JS, "w"), indent=1)
