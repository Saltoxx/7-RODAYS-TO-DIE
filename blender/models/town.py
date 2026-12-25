"""Town landmarks and shop signs.  -- [--preview] [Name ...]   Lettering masks need Pillow: run  python models/town.py masks  first."""
import sys, os
ROOT = os.path.dirname(os.path.abspath(__file__))
SIGNS = {"ShopSignHardware": ("HARDWARE", "rockwell", (62, 74, 66), (44, 54, 48), (176, 164, 130)), "ShopSignGrocery": ("GROCERY", "georgiab", (150, 140, 112), (118, 108, 84), (46, 66, 48)),
         "ShopSignGarage": ("AUTO REPAIR", "impact", (94, 50, 40), (66, 36, 30), (188, 174, 140)), "ShopSignDrugs": ("DRUG STORE", "georgiab", (146, 144, 132), (112, 110, 100), (42, 56, 82))}
if "masks" in sys.argv:
    from PIL import Image, ImageDraw, ImageFont
    def mask(name, words, font, W, H, box):
        p = f"C:/Windows/Fonts/{font}.ttf"; p = p if os.path.exists(p) else "C:/Windows/Fonts/cambriab.ttf"; f = ImageFont.truetype(p, 250)
        q = Image.new("L", (10, 10)); b = ImageDraw.Draw(q).textbbox((0, 0), words, font=f); t = Image.new("L", (b[2] - b[0], b[3] - b[1])); ImageDraw.Draw(t).text((-b[0], -b[1]), words, font=f, fill=255)
        im = Image.new("L", (W, H)); w = min(box[0], int(t.width * box[1] / t.height * 1.25)); im.paste(t.resize((w, box[1])), ((W - w) // 2, (H - box[1]) // 2)); im.save(os.path.join(ROOT, f"mask_{name}.png"))
    for n, s in SIGNS.items(): mask(n, s[0], s[1], 2040, 312, (1780, 200))
    mask("WaterTower", "HARLOW", "arialbd", 2040, 512, (1960, 420)); sys.exit()
sys.path.insert(0, ROOT)
from buildings_lib import *
from buildings_lib import _hooks
M = {}
def model(tris, tex, seed, views, **k):
    def d(f): M[f.__name__] = (f, tris, tex, seed, views, k); return f
    return d
V = [("front", (.55, -1, .12), 1.0, None), ("back", (-.8, 1, .3), 1.0, None)]
def pipe(a, b, rad, mat, segs=5): g.tube([a, b], rad, mat, segs)
def ladder(x, y, z0, z1, mat="rust", w=.5):
    for s in (-w, w): pipe((x + s, y, z0), (x + s, y, z1), .06, mat, 4)
    for i in range(int((z1 - z0) / 1.3)):
        if r.random() > .06: pipe((x - w, y, z0 + .6 + i * 1.3), (x + w, y, z0 + .6 + i * 1.3), .045, mat, 4)

@model(5000, 2048, 5, V + [("close", (.3, -1, .1), .4, (0, 0, 47))])
def WaterTower():
    """Steel town tank on four legs, about 60 studs tall."""
    R, Z0, Z1 = 8.5, 38, 50
    g.MATS["tank"] = ("paint", (150, 152, 142), (118, 120, 112), {"rust": .5}); nt, k, hs, bump, pos = _hooks("tank")
    im = nt.nodes.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(os.path.join(ROOT, "mask_WaterTower.png")); im.image.colorspace_settings.name = "Non-Color"; im.extension = "CLIP"
    nd = k.n("ShaderNodeSeparateXYZ", {0: pos}).node; W = 15.5
    ang = k.m("ARCTAN2", nd.outputs[0], k.m("MULTIPLY", nd.outputs[1], -1.0)); u = k.m("ADD", k.m("MULTIPLY", ang, R / W), .5)
    nt.links.new(k.n("ShaderNodeCombineXYZ", {0: u, 1: k.m("DIVIDE", k.m("SUBTRACT", nd.outputs[2], 41.6), 5.5)}), im.inputs["Vector"])
    wear = k.rng(k.m("ADD", k.m("MULTIPLY", k.noise(pos, 1.1, 9, .72), .7), k.m("MULTIPLY", k.noise(pos, .3, 3), .3)), .42, .47)
    nt.links.new(k.mix(k.m("MULTIPLY", k.m("MULTIPLY", im.outputs[0], wear), .85), hs.links[0].from_socket, (48, 56, 60)), hs)
    pr = [(1.0, Z0 - 4.4), (3.6, Z0 - 3.9), (6.2, Z0 - 2.4), (8.0, Z0 - .7), (R, Z0)]
    for i in range(4): z = Z0 + (Z1 - Z0) * i / 4; pr += [(R, z + .12), (R + .09, z + .16), (R + .09, z + .4), (R, z + .44)]
    pr += [(R, Z1), (R + .75, Z1 + .05), (R + .7, Z1 + .3), (4.4, Z1 + 3.9), (1.2, Z1 + 6.0), (1.1, Z1 + 6.6), (0, Z1 + 7.1)]
    g.lathe((0, 0, 0), pr, "tank", 28, smooth=40)
    g.cyl((0, 0, Z1 + 8), .1, 2.4, "rust", 5)
    # walkway
    g.lathe((0, 0, 0), [(R, Z0 - .25), (R + 2.1, Z0 - .25), (R + 2.1, Z0), (R, Z0)], "rust", 28, smooth=30)
    n = 20
    for h in (1.6, 3.1): g.tube([((R + 2) * math.cos(2 * math.pi * i / 28), (R + 2) * math.sin(2 * math.pi * i / 28), Z0 + h - (.9 if i in (4, 5) else 0)) for i in range(28)], .07, "rust", 4, True)
    for i in range(n): a = 2 * math.pi * i / n; pipe(((R + 2) * math.cos(a), (R + 2) * math.sin(a), Z0), ((R + 2) * math.cos(a), (R + 2) * math.sin(a), Z0 + 3.1), .07, "rust", 4)
    # legs lean inwards; braces between them
    B, T = 10.2, 6.1; leg = lambda s, t, z: Vector((s * (B + (T - B) * z / Z0), t * (B + (T - B) * z / Z0), z)); C = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for s, t in C:
        pipe(leg(s, t, 0), leg(s, t, Z0 + .4), .55, "steel", 8); g.box((s * B, t * B, .45), (3, 3, 1.1), "concrete", bevel=.08, jitter=.05); g.box((s * B, t * B, 1.05), (1.8, 1.8, .16), "rust")
    for i in range(4):
        a, b = C[i], C[(i + 1) % 4]
        for z in (13, 25.5): pipe(leg(*a, z), leg(*b, z), .26, "steel", 6)
        for z0, z1 in ((1.5, 13), (13, 25.5), (25.5, 36)):
            pipe(leg(*a, z0), leg(*b, z1), .09, "rust", 4)
            if not (i == 0 and z0 == 13): pipe(leg(*b, z0), leg(*a, z1), .09, "rust", 4)
    g.cyl((0, 0, 17), 1.0, 34.4, "tank", 12); g.lathe((0, 0, 0), [(2.2, 0), (2.1, .9), (1.3, 1.1)], "concrete", 12, jitter=.06)
    x = 0; pipe((-.5, -B + .3, 8), (-.5, -T - 4.2, Z0), .06, "rust", 4); pipe((.5, -B + .3, 8), (.5, -T - 4.2, Z0), .06, "rust", 4)
    for i in range(22): t = i / 22; y = -B + .3 + (B - T - 4.5) * t; pipe((-.5, y, 8 + 30 * t), (.5, y, 8 + 30 * t), .045, "rust", 4)

@model(6000, 2048, 6, V + [("close", (.3, -1, .1), .45, (0, 0, 8))])
def GrainSilo():
    """Ribbed steel bin with a bucket elevator beside it, about 43 studs tall."""
    g.MATS["zinc"] = ("metal", (122, 124, 122), (86, 88, 88), {"rust": .56, "rough": .6}); g.MATS["legpaint"] = ("paint", (112, 48, 38), (80, 36, 30), {"rust": .55})
    R, H = 8, 25; pr = [(R, .7)]; n = 36
    for i in range(n): z = .7 + (H - .7) * (i + 1) / n; pr.append((R + (.27 if i % 2 == 0 else 0), z))
    g.lathe((0, 0, 0), pr + [(R + .4, H + .1), (R + .35, H + .25), (1.4, H + 5.3), (1.4, H + 6.0), (0, H + 6.3)], "zinc", 30, smooth=30)
    g.lathe((0, 0, 0), [(R + .8, 0), (R + .7, .75), (R - .2, .8)], "concrete", 24, bevel=.05, jitter=.05)
    for i in range(10): a = 2 * math.pi * i / 10; g.box(((R + .16) * math.cos(a), (R + .16) * math.sin(a), H / 2 + .4), (.3, .5, H - .8), "steel", (0, 0, math.degrees(a)), bevel=0)
    for i in range(8): a = 2 * math.pi * i / 8 + .2; pipe((8.2 * math.cos(a), 8.2 * math.sin(a), H + .35), (1.4 * math.cos(a), 1.4 * math.sin(a), H + 5.45), .1, "zinc", 4)
    g.box((0, -R - .12, 3.6), (3, .35, 5.2), "legpaint", bevel=.05); g.box((0, -R - .34, 3.6), (2.5, .14, 4.7), "zinc", (0, 0, 0), bevel=.03); g.box((1.0, -R - .5, 3.6), (.14, .3, .9), "rust")
    ladder(-4.4, -7.35, 2.6, H + 1.4)
    for z in range(7, 25, 3): g.tube([(-4.4 + 1.1 * math.sin(a) , -7.35 - 1.3 * math.cos(a), z) for a in [math.radians(q) for q in (-70, -35, 0, 35, 70)]], .06, "rust", 4)
    X = 11.4
    for y in (-.75, .75): g.box((X, y, 20), (1.2, .85, 38), "legpaint", bevel=.03)
    g.box((X, 0, 1.6), (2, 3.4, 3.2), "legpaint", bevel=.06); g.lathe((X, 0, 40.2), [(1.75, -1.0), (1.75, 1.0)], "legpaint", 14, (90, 0, 0)); g.box((X, 0, 39.2), (2.0, 3.4, 2.2), "legpaint", bevel=.05)
    g.tube([(X - .6, 0, 38.8), (X - 3, 0, 36.6), (1.2, 0, H + 6.1)], .5, "zinc", 8)
    for z in (9, 17, 25): pipe((X - .5, 0, z), (R - .2 if z < 25 else 7, 0, z), .16, "rust", 5)
    ladder(X, -1.45, 3.4, 37.5, w=.45); g.box((X, -1.9, 36.6), (3.2, 2.2, .14), "rust")
    for a, b in (((X - 1.5, -2.9), (X + 1.5, -2.9)), ((X + 1.5, -2.9), (X + 1.5, -.9))): pipe((*a, 39.6), (*b, 39.6), .06, "rust", 4); pipe((*a, 36.6), (*a, 39.6), .06, "rust", 4); pipe((*b, 36.6), (*b, 39.6), .06, "rust", 4)

def board(name):
    _, _, c1, c2, ink = SIGNS[name]; sign("signpaint", os.path.join(ROOT, f"mask_{name}.png"), 17, 2.6, c1, c2, ink); gap = r.choice([0, 1, 2, 3])
    for i in range(4):
        L, x = (16.6, 0) if i != gap else (13.4, r.choice([-1.6, 1.6]))
        g.plank((x, -.12, .4 + .6 * i), (L, .12, .585), "signpaint", (r.uniform(-1, 1), r.uniform(-.1, .1), 0), warp=.03, chip=.12 if i != gap else .5, bevel=.012)
    for z in (.08, 2.52): bx(-8.45, 8.45, -.24, 0, z - .1, z + .1, "trim", .02)
    for x in (-8.38, 8.38): bx(x - .1, x + .1, -.23, 0, -.02, 2.6, "trim", .02)
    for x in (-6.5, -2, 2.5, 6.8): bx(x - .1, x + .1, -.07, .5, 0, 2.5, "rust")
for i, n in enumerate(SIGNS): M[n] = ((lambda n: lambda: board(n))(n), 600, 2048, 50 + i, [("front", (.12, -1, .05), .62, None)], {"mud": 0, "floor": False})

a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; pv = "--preview" in a
for n in [x for x in a if x[0] != "-"] or M:
    f, tris, tex, seed, views, k = M[n]; g.start(seed); materials(); f()
    if n not in SIGNS and not pv: cull()
    g.finish(n, tris=tris, tex=tex, origin=(0, 0, 0), views=views, preview=pv, samples=16 if pv else 32, **k)
