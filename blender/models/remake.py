"""Remakes the loose, untextured part models in rodays_assets as one gritty baked mesh each.  -- Name [Name...] [--preview]"""
import bpy, sys, os, math
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import gritkit as g

SRC = os.environ["RODAYS_ASSETS"]                       # the folder with the first, loose-part GLBs
g.OUT = os.path.join(g.HERE, "out", "remade")
plain = lambda c, r=.6: ("plain", c, tuple(int(x * .7) for x in c), {"rough": r})
g.MATS.update({
    "chrome": ("metal", (132, 132, 130), (84, 84, 84), {"rust": .3, "rough": .4}), "copper": ("metal", (140, 84, 54), (92, 54, 36), {"rust": .05}),
    "paint_orange": ("paint", (158, 86, 36), (110, 58, 26), {}), "paint_crimson": ("paint", (104, 30, 28), (70, 22, 20), {}), "paint_black": ("paint", (44, 45, 46), (30, 31, 32), {}),
    "leather": plain((86, 60, 42), .72),
    "cloth_olive": ("cloth", (84, 88, 60), (56, 58, 42), {}), "cloth_white": ("cloth", (172, 162, 142), (128, 118, 100), {}), "cloth_black": ("cloth", (42, 42, 42), (28, 28, 28), {}),
    "lamp": plain((226, 214, 176), .3), "led_red": plain((190, 40, 30), .3), "led_green": plain((96, 190, 104), .3), "arc": plain((150, 206, 226), .3),
    "ceramic": plain((158, 152, 140), .45), "paper": plain((172, 160, 130), .9), "amber": plain((150, 86, 28), .25), "honey": plain((186, 120, 34), .3),
    "food_brown": plain((92, 58, 36), .7), "food_orange": plain((176, 92, 36), .7), "food_green": plain((86, 108, 54), .8), "food_cream": plain((190, 168, 120), .7),
    "liquid_dark": plain((48, 30, 20), .25), "liquid_red": plain((118, 26, 26), .3), "yellow_plastic": plain((180, 140, 40), .55), "white_plastic": plain((186, 180, 168), .55), "blue_plastic": plain((62, 92, 128), .5),
    "flint": ("stone", (78, 78, 80), (52, 52, 56), {"cracks": .2}), "ember": plain((196, 88, 34), .6), "rubber_tread": plain((38, 36, 34), .95), "wood_shaft": ("wood", (140, 112, 78), (88, 66, 44), {}),
})
# first word found in a part's old material name decides
WORDS = [("temperedsteel", "steel"), ("apothglass", "glass"), ("masonglass", "honey"), ("yuccaglass", "food_orange"), ("clamp", "steel_dark"),
    ("cb_up", "cloth_olive"), ("mb_trim", "paint_yellow"), ("rb_up", "cloth_black"), ("sb_toe", "rust"), ("sb_trim", "cloth"), ("cg_base", "cloth_olive"), ("mg_cuff", "paint_yellow"), ("rg_base", "cloth_black"), ("sg_knuck", "rust"), ("sg_cuff", "cloth"),   # each set its own look
    ("tire", "rubber_tread"), ("sole", "rubber"), ("chrome", "chrome"), ("chain", "steel_dark"), ("engine", "gunmetal"), ("lamp", "lamp"), ("beam", "lamp"), ("head", None), ("seat", "leather"), ("leather", "leather"),
    ("bikeolive", "paint_green"), ("miniframe", "paint_black"), ("miniorange", "paint_orange"), ("motoblack", "paint_black"), ("motocrimson", "paint_crimson"),
    ("laser", "led_red"), ("arcglow", "arc"), ("glow", "led_green"), ("dome", "led_green"), ("led", "led_green"), ("emerald", "led_green"), ("ceramic", "ceramic"), ("copper", "copper"), ("coil", "copper"), ("volt", "paint_yellow"),
    ("turretgun", "gunmetal"), ("turretolive", "paint_green"), ("olive", "cloth_olive"), ("yellow", "paint_yellow"), ("hivis", "paint_yellow"), ("tankred", "paint_red"), ("dartarmor", "paint_grey"), ("claimarmor", "paint_green"),
    ("strap", "leather"), ("buckle", "brass"), ("brass", "brass"), ("rivet", "brass"), ("liner", "cloth_white"), ("inner", "cloth_red"), ("gauze", "cloth_white"), ("twine", "cloth"), ("wick", "cloth"), ("cloth", "cloth"),
    ("ember", "ember"), ("flame", "ember"), ("spark", "ember"), ("flint", "flint"), ("shaft", "wood_shaft"), ("pine", "wood_fresh"), ("cork", "wood_fresh"), ("feathercream", "cloth_white"), ("feather", "cloth_red"), ("vanered", "cloth_red"), ("vane", "cloth_black"),
    ("rubber", "rubber"), ("grip", "plastic"), ("poly", "plastic"), ("bumper", "plastic"), ("honeycomb", "honey"), ("honey", "honey"), ("tincture", "liquid_dark"), ("juice", "food_orange"), ("serum", "liquid_red"), ("gasoline", "amber"), ("amber", "amber"), ("gelcap", "amber"), ("coffeemug", "ceramic"), ("mugrim", "ceramic"), ("crema", "food_cream"), ("coffee", "liquid_dark"),
    ("beef", "food_brown"), ("broth", "food_brown"), ("carrot", "food_orange"), ("herb", "food_green"), ("potato", "food_cream"), ("pot", "paint_blue"), ("glass", "glass"), ("visor", "glass"), ("lens", "glass"),
    ("capsuleblue", "blue_plastic"), ("capsule", "white_plastic"), ("rxcap", "white_plastic"), ("vitcap", "white_plastic"), ("rxbottle", "amber"), ("pages", "paper"), ("back", "paper"), ("staple", "steel"), ("red", "paint_red"), ("tape", "tape"), ("stripe", "paint_yellow"), ("rust", "rust"),
    ("hood", "cloth_black"), ("mask", "cloth_black"), ("jacket", "leather"), ("vest", "cloth_olive"), ("carrier", "cloth_olive"), ("molle", "cloth_olive"), ("cmdblack", "plastic"), ("knuck", "steel_dark"), ("toe", "steel_dark"), ("trim", "cloth_black"), ("cuff", "leather"), ("base", "leather"), ("_up", "leather"), ("green", "paint_green"), ("lid", "steel"), ("cap", "steel_dark"),
    ("powdertin", "steel_dark"), ("black", "plastic"), ("bore", "gunmetal"), ("supp", "gunmetal"), ("rad", "gunmetal"), ("", "steel")]
# longest side in studs, triangle budget, texture size, only the parts whose material matches
BIG = {"Bicycle": (5.8, 5200, 1024), "Minibike": (6.2, 6000, 1024), "Motorcycle": (7.6, 7000, 1024), "AutoTurret": (4.2, 2600, 1024), "BladeTrap": (3.4, 2600, 1024), "BladeTrapRotor": (3.92, 1300, 512),
    "DartTrap": (3.8, 2600, 1024), "ElectricFencePost": (4.4, 2600, 1024), "LandClaimBlock": (3.9, 2800, 1024), "Bedroll": (3.4, 2200, 1024)}
LABELS = ("Label", "MagCover", "LidArt", "Stencil")   # other parts only carry a roughness map
ROTOR = ("Axle", "Blade_", "BVolt", "Edge_")   # object names of everything that spins
# joints the source models left open: (from, to, radius, material), in source units
EXTRA = {"Minibike": [((x, -.39, .84), (x, -.40, 1.0), .02, "chrome") for x in (-.07, .07)] + [((-.15, -.39, .9), (.15, -.39, .9), .022, "steel_dark")],
    "ElectricFencePost": [((-.01, 0, 1.2), (-.01, 0, 1.62), .07, "ceramic")]}
SMALL = (1.6, 1500, 512)

FLIP = ("AutoTurret", "DartTrap")   # these shoot along the way they are placed, so they face away from the maker

def kit(name):
    low = name.lower()
    return next(m for w, m in WORDS if m and w in low)

def picture(old, img):
    """A label keeps its own picture, dirtied. Read through the attribute the old UVs were copied to."""
    key = "img_" + old.name
    if key in g._mats: return g._mats[key]
    mt = bpy.data.materials.new(key); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); n = g.N(nt)
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; nt.links.new(n.attr("ouv"), tex.inputs[0])
    v = n.attr("gco"); mud = nt.nodes.new("ShaderNodeValue"); mud.name = "MUD"
    col = n.mix(n.rng(n.noise(v, 2.4, 7), .42, .72, 0, .55), tex.outputs[0], (92, 78, 58))
    bs, em, out = (nt.nodes.new(k) for k in ("ShaderNodeBsdfPrincipled", "ShaderNodeEmission", "ShaderNodeOutputMaterial"))
    ch = {"color": col, "metallic": n.m("ADD", 0.0, 0.0), "roughness": n.m("ADD", .8, 0.0)}
    nt.links.new(col, bs.inputs["Base Color"]); nt.links.new(ch["roughness"], bs.inputs["Roughness"]); nt.links.new(bs.outputs[0], out.inputs[0])
    g._mats[key] = mt; g._chan[key] = (ch, bs, em, out); return mt

def remake(name, preview):
    g.start(sum(map(ord, name)))
    long, budget, tex = BIG.get(name, SMALL)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, name.replace("Rotor", "") + ".glb"))
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if name.startswith("BladeTrap"): obs = [o for o in obs if o.name.startswith(ROTOR) == name.endswith("Rotor")]
    for o in list(bpy.context.scene.objects):
        if o.type == "MESH" and o not in obs: bpy.data.objects.remove(o)
    pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
    size = max(max(p[i] for p in pts) - min(p[i] for p in pts) for i in range(3)); k = long / size
    grain = 1 if name in BIG else 3   # small things are held close, so their patterns are finer
    # bevelled boxes (92 tris) stay whole; the round parts share what is left of the budget
    tri = [g._tris(o.data) for o in obs]; boxes = sum(t for t in tri if t <= 100); rounds = sum(tri) - boxes
    ratio = min(1, max(.12, (budget - boxes) / max(1, rounds)))
    for o in obs:
        me = o.data = o.data.copy(); me.transform(Matrix.Rotation(math.pi if name in FLIP else 0, 4, "Z") @ Matrix.Scale(k, 4) @ o.matrix_world); o.parent = None; o.matrix_world = Matrix()
        old = me.materials[0]; img = next((x.image for x in old.node_tree.nodes if x.type == "TEX_IMAGE" and x.image), None) if old and old.use_nodes else None
        label = img is not None and any(w in old.name for w in LABELS)
        if label and len(me.polygons) > 4:   # a wrapped label sits clear of the bottle, whose sides get flatter
            mid = sum((v.co for v in me.vertices), Vector()) / len(me.vertices)
            for v in me.vertices: v.co.x, v.co.y = mid.x + (v.co.x - mid.x) * 1.07, mid.y + (v.co.y - mid.y) * 1.07
        a = me.attributes.new("ouv", "FLOAT_VECTOR", "CORNER")
        if me.uv_layers:
            for i, u in enumerate(me.uv_layers[0].data): a.data[i].vector = (u.uv.x, u.uv.y, 0)
        n = g._tris(me)
        if not label and n > 100 and ratio < 1:
            bpy.context.view_layer.objects.active = o
            w = o.modifiers.new("w", "WELD"); w.merge_threshold = .0005 * k; bpy.ops.object.modifier_apply(modifier="w")
            d = o.modifiers.new("d", "DECIMATE"); d.ratio = ratio; bpy.ops.object.modifier_apply(modifier="d"); me = o.data
        while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
        off = Vector([g.rng.uniform(-50, 50) for _ in range(3)])
        a = me.attributes.new("gco", "FLOAT_VECTOR", "POINT")
        for i, v in enumerate(me.vertices): a.data[i].vector = v.co * grain + off
        r = g.rng.random(); a = me.attributes.new("pid", "FLOAT", "POINT")
        for d in a.data: d.value = r
        me.materials.clear(); me.materials.append(picture(old, img) if label else g.material(kit(old.name.split(".")[0])))
        for f in me.polygons: f.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(40)); g.pieces.append(o)
    for a, b, rad, mat in EXTRA.get(name, []): g.tube([Vector(a) * k, Vector(b) * k], rad * k, mat, 10)
    s = -1 if name in FLIP else 1
    views = [("front", (.8 * s, -s, .45), 1, None), ("side", (1, 0, .12), .8, None)][:2 if name in BIG else 1]
    g.finish(name, tris=int(budget * 1.35), tex=tex, mud=.35 if name in BIG else .1, views=views, samples=32, preview=preview)

args = sys.argv[sys.argv.index("--") + 1:]
for name in [a for a in args if not a.startswith("--")]: remake(name, "--preview" in args)
