import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
"""Pickups. Built about 5x life size (so procedural detail is fine enough), shrunk by fin(scale=...)."""
IV = [("front", (.5, -1, .6), .8, None), ("back", (-.8, 1, .7), .8, None), ("close", (.3, -1, .35), .5, None)]
def item(name, scale, tex=512, tris=1000, **k): fin(name, tris, tex, scale=scale, mud=.1, views=IV, **k)

def FoodCan():
    labelled("lab_can", [(0, 0, (122, 40, 30)), (.3, .42, (182, 164, 120)), (2.1, 2.2, (182, 164, 120))], torn=.36, ns=1.15, spot=(-.1, 1.3, .52, .55, (156, 92, 44)), zmin=.26, zmax=2.38)
    n = 20; H = 2.65; p = [(.93, 0), (1.0, .03), (1.0, .12), (.96, .16), (.96, .8), (.945, .84), (.945, .92), (.96, .96), (.96, 1.7), (.945, 1.74), (.945, 1.82), (.96, 1.86), (.96, H - .16), (1.0, H - .12), (1.0, H - .02), (.95, H), (.92, H - .07)]
    ob = g.lathe((0, 0, 0), p, "lab_can", n, smooth=40)
    for v in ob.data.vertices:
        t = (Vector((v.co.x, v.co.y, v.co.z)) - Vector((.75, -.75, 1.75))).length / 1.0
        if t < 1: v.co -= Vector((.6, -.6, .05)).normalized() * .26 * (1 - t * t)
    g.lathe((.25, .3, H - .06), [(.1, 0), (.1, .03), (0, .04)], "tin", 8); r = [(.25 + .2 * math.cos(a), .02 + .28 * math.sin(a), H - .01) for a in (2 * math.pi * i / 10 for i in range(10))]; g.tube(r, .035, "tin", 5, True)
    # loose tongue of label peeling off
    s = [[(x, y, z), (x * 1.02, y * 1.02 - .012, z), (x * 1.02, y * 1.02 - .012, z + h), (x, y, z + h)] for x, y, z, h in ((-.60, -.755, .5, .62), (-.72, -.72, .5, .6), (-.86, -.74, .5, .54), (-.97, -.83, .5, .44), (-.98, -.95, .51, .34), (-.9, -1.02, .53, .22))]
    g.loft(s, "paper", smooth=60)
    item("FoodCan", .2)

g.MATS["water"] = ("plain", (72, 94, 98), (54, 76, 80), {"rough": .08}); g.MATS["jarglass"] = ("plain", (150, 168, 166), (122, 142, 140), {"rough": .08})
def waterhook(n, ch, nt):
    s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(n.attr("lco"), s.inputs[0]); z = s.outputs[2]
    c = n.mix(n.rng(z, .1, 2.2), (42, 60, 62), (92, 116, 120)); c = n.mix(n.rng(z, 2.13, 2.17), c, (150, 170, 168)); ch["color"] = n.mix(n.rng(n.noise(n.attr("gco"), 1.3, 5), .5, .75, 0, .4), c, (110, 112, 90))
HOOKS["water"] = waterhook
JAR = [(.8, 0), (.98, .1), (1.02, .25), (1.02, 2.05), (.96, 2.28), (.78, 2.42), (.74, 2.5), (.74, 2.8)]
def WaterJar():
    """Opaque part: water, lid, wire. The glass shell is WaterJarGlass, placed at the same origin with Transparency ~0.65"""
    g.lathe((0, 0, 0), [(.7, .1), (.9, .16), (.94, .3), (.94, 2.02), (.9, 2.15), (0, 2.15)], "water", 20, smooth=40)
    ob = g.lathe((0, 0, 0), [(.7, 2.52), (.84, 2.52), (.86, 2.63), (.84, 2.67), (.84, 2.92), (.8, 2.98), (.7, 2.98), (.68, 2.95), (0, 2.96)], "tin", 24, smooth=40)
    for i in range(18): a = i * math.pi / 9; B((.845 * math.cos(a), .845 * math.sin(a), 2.8), (.03, .06, .2), "tin", (0, 0, math.degrees(a)), bevel=0)
    item("WaterJar", .2, 512)
def WaterJarGlass():
    inner = [(r - .05, z) for r, z in JAR[::-1]]; inner[-1] = (.75, .08)
    g.lathe((0, 0, 0), JAR + inner, "jarglass", 24, smooth=40)
    g.lathe((0, 0, 0), [(.74, 2.44), (.82, 2.47), (.82, 2.53), (.74, 2.56)], "jarglass", 24, smooth=40)
    for i, z in enumerate((.7, 1.0, 1.3)): g.box((-.0, -1.02, z), (.3 + .1 * (i % 2), .03, .035), "jarglass", bevel=0)      # moulded volume marks
    item("WaterJarGlass", .2, 256, attach={"parent": "WaterJar", "at": [0, 0, 0], "transparency": .65})

def BandageRoll():
    """One continuous strip: spiral, then the tail running out along the ground"""
    n, W, th, T = 50, 1.7, .075, 4.1; sec = []; r1 = .98; zc = r1 + th
    def add(x, z, nx, nz, i):
        w = W / 2 + .035 * noise.noise(Vector((i * .5, 0, 0))); o = .02 * noise.noise(Vector((i * .3, 7, 0)))
        sec.append([(x, o - w, z), (x + nx * th, o - w, z + nz * th), (x + nx * th, o + w, z + nz * th), (x, o + w, z)])
    for i in range(n + 1):
        t = i / n; a = -math.pi / 2 - (1 - t) * T * 2 * math.pi; r = .26 + (r1 - .26) * t; add(r * math.cos(a), zc + r * math.sin(a), math.cos(a), math.sin(a), i)
    for i, (x, z) in enumerate(((.35, .085), (.7, .1), (1.05, .16), (1.35, .2), (1.65, .13), (2.0, .08), (2.35, .11), (2.6, .2))): add(x, z, .02 * i, -1, n + i)
    g.loft(sec, "gauze", smooth=50)
    item("BandageRoll", .16)

def rnd(loc, rot, L=1.5, r=.17, segs=9, base=True):
    p = [(r * 1.04, 0), (r * 1.04, .05), (r * .85, .08), (r, .13), (r, L * .62), (r * .78, L * .7), (r * .78, L * .74)]
    a = [g.lathe((0, 0, 0), p, "brass_shell", segs, smooth=40), g.lathe((0, 0, L * .72), [(r * .74, 0), (r * .7, L * .1), (r * .42, L * .22), (0, L * .3)], "copper", segs, smooth=50)]
    move(a, TR(loc, rot)); return a
g.MATS["brass_shell"] = ("metal", (164, 126, 66), (120, 88, 44), {"rust": .06, "rough": .36})
def AmmoBox():
    m = "metal_army"; W, D, H = 3.6, 1.75, 2.1
    for s in (-1, 1): panel((0, s * D / 2, H / 2), (W, .1, H), m, (0, 0, 0 if s < 0 else 180), (3, 2) if s < 0 else (1, 1), (), .01, bevel=0); B((s * (W / 2 - .02), 0, H / 2), (.1, D + .08, H), m, bevel=.02)
    B((0, 0, .07), (W, D, .12), m, bevel=0); frame((0, 0, H - .02), (W + .16, D + .16), .1, m, (90, 0, 0), depth=.1, bevel=0)
    for z in (.55, 1.25): B((-.35, -D / 2 - .06, z), (W - 1.4, .05, .07), m, bevel=0)                                      # pressed ribs
    lid = [B((0, 0, .0), (W + .2, D + .2, .1), m, bevel=.03)] + [B(*a, m, bevel=0) for a in (((-W / 2 - .05, 0, -.12), (.08, D + .18, .22)), ((W / 2 + .05, 0, -.12), (.08, D + .18, .22)), ((0, -D / 2 - .05, -.12), (W + .1, .08, .22)), ((0, D / 2 + .05, -.12), (W + .1, .08, .22)))]
    lid += [g.tube([(-.7, 0, .03), (-.68, 0, .22), (.68, 0, .22), (.7, 0, .03)], .06, "steel_dark", 5)]
    move(lid, Matrix.Translation((-W / 2 - .1, 0, H + .03)) @ TR(rot=(0, -112, 0)) @ Matrix.Translation((W / 2 + .1, 0, 0)))
    B((W / 2 + .1, 0, 1.35), (.08, .5, .8), "steel_dark", (0, -4, 0), bevel=0); g.tube([(W / 2 + .12, -.2, 1.75), (W / 2 + .3, -.2, 1.6), (W / 2 + .3, .2, 1.6), (W / 2 + .12, .2, 1.75)], .035, "steel", 4)
    B((0, 0, 1.0), (W - .15, D - .15, .1), "card", bevel=0)
    for i in range(6):
        for j in range(2):
            if (i, j) in ((4, 0), (5, 1)): continue
            g.lathe((-1.35 + i * .46 + (j * .2), -.36 + j * .62, 1.05), [(.17, 0), (.14, .95), (.08, 1.24), (0, 1.36)], "brass_shell" if (i + j) % 4 else "copper", 5, (R.uniform(-5, 5), R.uniform(-5, 5), 0), smooth=50)
    for x, y, a in ((.3, -1.5, 75), (1.2, -1.8, 20), (-.9, -1.75, 120), (2.2, -1.25, -30))[:2]: rnd((x, y, .175), (90, 0, a), segs=8)
    item("AmmoBox", .28, 1024, 1000)

def NailPile():
    g.MATS["nail"] = ("metal", (112, 110, 106), (76, 74, 72), {"rust": .5, "rough": .45})
    for i in range(25):
        k = i / 25; rad = .95 * math.sqrt(R.random()) * (1.1 - .4 * k); a = R.uniform(0, 6.28); L = R.uniform(1.7, 2.1); yaw = R.uniform(0, 360); z = .16 + (.42 * k * (1 - rad / 1.6)); tilt = R.uniform(-7, 7) * (1 if k > .3 else .4)
        ob = g.lathe((0, 0, -L / 2), [(.15, 0), (.15, .045), (.055, .06), (.055, L - .22), (0, L)], "nail", 5, smooth=30)
        if i % 6 == 0:
            for v in ob.data.vertices: v.co.x += .35 * max(0, v.co.z / L - .45) ** 2 * 3
        move([ob], TR((rad * math.cos(a), rad * math.sin(a), z), (90 + tilt, 0, yaw)))
        lo = low([ob]); 
        if lo < 0 or i < 8: move([ob], Matrix.Translation((0, 0, -lo)))
    item("NailPile", .3)

def ScrapMetalPile():
    s = lambda loc, size, rot, m, d, fn=None: panel(loc, size, m, rot, (5, 4), d, .12, bevel=0, fn=fn)
    s((-.2, .1, .22), (2.8, .05, 2.0), (-84, 3, 20), "rust", [(.3, .2, .9, .25)], lambda x, z: -.5 * max(0, x - .7) ** 1.5)
    s((.5, -.3, .62), (2.0, .05, 1.5), (-74, 8, -35), "metal_red", [(-.3, 0, .8, -.25)], lambda x, z: .35 * z * z - .3 * max(0, -x - .4))
    s((-.75, .1, .75), (1.5, .05, 1.2), (-62, -14, 65), "galv", [], lambda x, z: .16 * math.sin(x * 14))
    g.tube([(-1.8, -.5, .16), (-.4, -.75, .42), (.6, -.95, .62), (1.7, -1.15, .5)], .13, "steel_dark", 9)
    g.prism((.2, .55, .85), [(-.14, -.14), (.14, -.14), (.14, -.08), (-.08, -.08), (-.08, .14), (-.14, .14)], 2.9, "rust", (7, 12, 78), bevel=0)
    n = 12; out = []                                                                                                              # sprocket
    for i in range(n * 2): a = math.pi * i / n; r = .62 if i % 2 else .5; out += [(r * math.cos(a - .07), r * math.sin(a - .07)), (r * math.cos(a + .07), r * math.sin(a + .07))]
    g.prism((.95, -.35, .98), out, .12, "steel", (-68, 10, 15), bevel=0); g.cyl((.96, -.38, 1.02), .2, .3, "steel_dark", 10, (22, 10, 0))
    g.tube([(-1.1 + .2 * math.cos(i * .9), -1.0 + .035 * i, .28 + .2 * math.sin(i * .9)) for i in range(24)], .045, "steel", 4)
    for x, y in ((1.5, .6), (-1.4, .9), (1.1, 1.0)): g.lathe((x, y, 0), [(.17, 0), (.17, .1), (.08, .1), (.08, .3), (0, .3)], "steel", 6, (0, 0, x * 40))
    ob = g.pieces; move(ob, Matrix.Translation((0, 0, -low(ob)))); item("ScrapMetalPile", .42, 1024)

def PlankBundle():
    L = 5.2; y = [-.62, .0, .62]
    for k in range(3):
        for i in range(3):
            if (k, i) in ((2, 2), (0, 1)): continue
            g.plank((R.uniform(-.18, .18), y[i] + (.04 if k % 2 else 0) + R.uniform(-.02, .02) + (.28 if k == 2 else 0), .1 + k * .2), (L * R.uniform(.9, 1), .58, .18), R.choice(["wood", "wood_old", "wood_fresh"]), (0, 0, R.uniform(-1.6, 1.6)), .02, .18)
    for x in (-1.35, 1.25):
        for d in ((0, .09) if x < 0 else (0,)):
            t = .62; e = .97; X = x + d
            g.tube([(X, -e, .04), (X - .02, -e - .02, .3), (X, -e + .1, .46), (X, -.52, .64), (X + .02, 0, .655), (X, .62, .64), (X, e - .1, .62), (X, e + .03, .4), (X, e, .05), (X, .4, -.02), (X, -.4, -.02)], .05, "cloth", 4, True)
        g.lathe((x + .04, .1, .69), [(0, -.09), (.1, -.03), (.1, .04), (0, .1)], "cloth", 7); g.tube([(x, .1, .7), (x - .2, -.05, .72), (x - .35, -.25, .67)], .035, "cloth", 5)
    for x, yy in ((-2.0, -.55), (2.1, .3)): g.lathe((x, yy, .66 if yy < 0 else .58), [(.03, -.3), (.03, .16), (.07, .16), (.07, .19), (0, .19)], "rust", 6, (18, 12, 0))
    ob = g.pieces; move(ob, Matrix.Translation((0, 0, -low(ob)))); item("PlankBundle", .5, 1024)

def StonePile():
    for loc, r, sub in (((-.62, .1, .42), .8, 3), ((.68, .3, .36), .68, 3), ((.12, -.72, .3), .6, 2), ((.05, .15, .98), .55, 2), ((-1.35, -.5, .2), .38, 2), ((1.3, -.45, .17), .34, 2)):
        ob = rock(loc, r, "stone", sub=sub); lo = low([ob])
        if loc[2] < .9: move([ob], Matrix.Translation((0, 0, -lo - .03)))
    item("StonePile", .4, 1024, 1060)

def ClothPile():
    """One crumpled sheet dropped over hidden lumps (stacked thin sheets poke through each other once decimated)"""
    for (sx, sy), (x, y), a, m, n in (((2.9, 2.4), (-.45, .1), .4, "denim", 860),):
        lumps = [rock((x + .25 * sx * math.cos(t) * .5, y + .25 * sy * math.sin(t) * .5, .2), .3 * sx / 2.2, "cloth", flat=.8) for t in (.3, 2.4, 4.4)]
        bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=40, y_segments=34, size=.5); M = Matrix.Rotation(a, 3, "Z"); q = Vector([R.random() * 40 for _ in range(3)])
        for v in bm.verts: p = Vector((v.co.x * sx * .72, v.co.y * sy * .72, 0)); v.co = M @ (p + noise.noise_vector(p * 2 + q) * .22) + Vector((x, y, 1.0))
        sim(bm, lumps, 50, tris=n, thick=.045, mat=m, shake=.08, bend=.08, self_col=True, shrink=-.38, gap=.05)
        for l in lumps: g.pieces.remove(l); bpy.data.objects.remove(l)
    item("ClothPile", .42, 1024)

def FuelCan():
    m = "metal_red"; W, H, D = 2.3, 2.9, 1.05; r = .22
    o = [(cx * (W / 2 - r) + r * math.cos(t + k * math.pi / 6), H / 2 + cz * (H / 2 - r) + r * math.sin(t + k * math.pi / 6)) for cx, cz, t in ((1, 1, 0), (-1, 1, math.pi / 2), (-1, -1, math.pi), (1, -1, math.pi * 1.5)) for k in range(4)]
    o = [(x, z - (.32 * max(0, (x - .2)) if z > H * .6 else 0)) for x, z in o]
    body = g.prism((0, 0, 0), o, D, m, bevel=.1)
    for s in (-1, 1):                                                                                                         # pressed cross and panel
        y = s * (D / 2 + .01)
        g.prism((0, y, H * .46), [(-.95, -1.02), (.95, -1.02), (.95, .86), (-.95, .98)], .07, m, bevel=.03)
        for a in (38, -38): B((0, y + s * .04, H * .46), (2.1, .07, .15), m, (0, a, 0), bevel=.03)
    g.prism((0, 0, H / 2), [(x * 1.012, (z - H / 2) * 1.01) for x, z in o], .1, m, bevel=.03)                                    # weld seam
    for y in (-.3, 0, .3): g.tube([(-.72, y, H - .08), (-.62, y, H + .26), (-.4, y, H + .34), (.18, y, H + .24), (.34, y, H + .1), (.38, y, H - .14)], .075, m, 7)
    g.lathe((.83, 0, H - .32), [(.2, 0), (.2, .22), (.25, .24), (.25, .42), (.2, .46), (0, .47)], "steel_dark", 12, (0, 28, 0)); B((1.05, 0, H + .07), (.38, .12, .06), "steel", (0, 28, 0)); g.tube([(.62, -.23, H - .02), (.62, -.3, H + .1), (.7, 0, H + .24), (.62, .3, H + .1), (.62, .23, H - .02)], .03, "steel", 5)
    item("FuelCan", .42, 1024)

def TapeRoll():
    g.MATS["duct"] = ("plain", (122, 124, 124), (92, 94, 96), {"rough": .38}); g.MATS["core"] = g.MATS["card"]; n = 30
    g.lathe((0, 0, .5), [(.62, -.48), (.7, -.48), (.7, .49), (.62, .49)] + [(.62, -.48)], "core", n, smooth=40)
    g.lathe((0, 0, .5), [(.7, -.5), (1.12, -.49), (1.16, -.47), (1.16, .46), (1.12, .49), (.86, .5), (.7, .47), (.7, -.5)], "duct", n, smooth=30)
    # pulled end, wrinkled and torn
    s = [];  t = [math.radians(a) for a in (-150, -130, -110, -95)]
    pts = [(1.175 * math.cos(a), 1.175 * math.sin(a)) for a in t] + [(.25, -1.28), (.6, -1.42), (.95, -1.5), (1.2, -1.72), (1.42, -1.74)]
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]; d = Vector((b[0] - a[0], b[1] - a[1], 0)).normalized(); nn = Vector((d.y, -d.x, 0)) * .018; k = .02 * math.sin(i * 2.3); z0, z1 = .03 + max(0, i - 7) * .1, .96 - max(0, i - 7) * .06
        p = Vector((x, y, 0)); s.append([p - nn + Vector((0, 0, z0)), p + nn + Vector((0, 0, z0)), p + nn * (1 + k) + Vector((k, k, z1)), p - nn + Vector((k, k, z1))])
    g.loft(s, "duct", smooth=50)
    item("TapeRoll", .22)

def CarBattery():
    W, D, H = 3.3, 2.1, 2.2
    labelled("lab_bat", [(0, 0, (126, 42, 34)), (-.55, -.3, (178, 160, 110)), (.42, .5, (178, 160, 110))], "plastic", torn=.32)
    B((0, 0, H * .42), (W, D, H * .84), "plastic", grain="Z", bevel=.07); B((0, 0, H * .87), (W + .1, D + .1, .14), "plastic", bevel=.04); B((0, 0, H * .93), (W - .15, D - .15, .22), "plastic", bevel=.05)
    B((0, -D / 2 - .005, H * .42), (W - .5, .03, 1.2), "lab_bat", bevel=0, cuts=2)
    B((0, .32, H + .04), (W - .7, .55, .1), "plastic", bevel=.03)
    for i in range(6): g.lathe((-1.1 + i * .44, .32, H + .07), [(.17, 0), (.17, .06), (.13, .09), (0, .09)], "plastic", 7)
    for x, m in ((-1.25, "bk_red"), (1.25, "plastic")):
        g.lathe((x, -.55, H * .97), [(.3, 0), (.3, .08), (.2, .1), (.17, .38), (0, .38)], "lead", 12, smooth=40)
    # corroded clamp with a cut cable
    B((1.25, -.55, H + .2), (.55, .5, .17), "corrode", (0, 0, 20), bevel=.05); g.cyl((1.5, -.32, H + .22), .06, .36, "steel", 6); g.tube([(1.45, -.6, H + .22), (1.75, -.75, H + .3), (1.95, -.95, H + .05), (1.98, -1.1, H - .5)], .13, "rubber", 7); g.tube([(1.98, -1.09, H - .48), (1.99, -1.12, H - .72)], .08, "copper", 6)
    tuft((-1.25, -.5, H + .1), .16, "corrode", 2)
    strap([(-.95, .85, H + .05), (-.85, .9, H + .35), (-.4, .9, H + .55), (.4, .9, H + .53), (.85, .9, H + .35), (.95, .85, H + .05)], .26, "plastic", (0, 0, 1), .07)
    for s in (-1,):
        for i in range(3): B((s * (W / 2 + .01), -.7 + i * .7, H * .4), (.05, .1, H * .6), "plastic", bevel=0)
    item("CarBattery", .3, 1024)
g.MATS["lead"] = ("metal", (120, 122, 126), (80, 82, 86), {"rust": 0, "rough": .55}); g.MATS["corrode"] = ("stone", (142, 160, 150), (96, 122, 112), {"cracks": 0})

def PillBottle():
    g.MATS["amber"] = ("plain", (146, 80, 34), (108, 54, 22), {"rough": .18}); labelled("lab_pill", [(0, 0, (176, 170, 152)), (.62, .72, (70, 88, 110)), (.86, .9, (120, 114, 100)), (1.0, 1.04, (120, 114, 100)), (1.14, 1.18, (120, 114, 100))], "amber", torn=.12, zmin=.42, zmax=1.62)
    g.lathe((0, 0, 0), [(.62, 0), (.68, .05), (.68, .38), (.69, .42), (.69, 1.62), (.68, 1.66), (.68, 1.8), (.58, 1.92), (.58, 2.0)], "lab_pill", 18, smooth=40)
    g.lathe((0, 0, 1.95), [(.7, 0), (.74, .03), (.74, .4), (.7, .46), (.6, .46), (.57, .43), (0, .43)], "capw", 18, smooth=40)
    for i in range(12): a = i * math.pi / 6; B((.735 * math.cos(a), .74 * math.sin(a), 2.17), (.04, .07, .34), "capw", (0, 0, math.degrees(a)), bevel=0)
    for x, y, a in ((.95, -.5, 20), (1.2, .15, 80), (.55, -1.0, 140), (1.35, -.75, 0)): g.lathe((x, y, .06), [(.09, -.06), (.14, -.03), (.14, .03), (.09, .06)], "capw", 9, (0, 0, a), smooth=50)
    item("PillBottle", .19, 512)
g.MATS["capw"] = ("plain", (178, 174, 160), (150, 144, 126), {"rough": .45})

g.MATS["blueprint"] = ("plain", (52, 76, 108), (40, 60, 90), {"rough": .9})
def bphook(n, ch, nt):
    """generic drawing: grid, a cog and dimension lines; no text"""
    p = n.attr("uvw"); s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(p, s.inputs[0]); x, y = s.outputs[0], s.outputs[1]
    ln = lambda v, w: n.rng(n.m("ABSOLUTE", v), w, w + .008, 1, 0); grid = n.m("MAXIMUM", ln(n.m("PINGPONG", x, .125), .003), ln(n.m("PINGPONG", y, .125), .003))
    r = n.n("ShaderNodeVectorMath", {0: p}, out="Value", operation="LENGTH"); a = n.m("ARCTAN2", y, x); teeth = n.m("MULTIPLY", n.rng(n.m("SINE", n.m("MULTIPLY", a, 12)), -.15, .15), .1)
    k = ln(n.m("SUBTRACT", n.m("SUBTRACT", r, teeth), .55), .011)
    for rr in (.16, .4): k = n.m("MAXIMUM", k, ln(n.m("SUBTRACT", r, rr), .011))
    k = n.m("MAXIMUM", k, n.m("MULTIPLY", ln(n.m("SUBTRACT", n.m("ABSOLUTE", y), .82), .009), n.m("LESS_THAN", n.m("ABSOLUTE", x), .95))); k = n.m("MAXIMUM", k, n.m("MULTIPLY", ln(n.m("SUBTRACT", n.m("ABSOLUTE", x), 1.05), .009), n.m("LESS_THAN", n.m("ABSOLUTE", y), .9)))
    c = n.mix(n.m("MULTIPLY", grid, .25), ch["color"], (150, 164, 176)); c = n.mix(n.m("MULTIPLY", k, .85), c, (188, 194, 190)); fold = n.m("MAXIMUM", ln(x, .012), ln(y, .012)); c = n.mix(n.m("MULTIPLY", fold, .6), c, (160, 162, 156))
    ch["color"] = n.mix(n.rng(n.noise(n.attr("gco"), 1.6, 6), .48, .7, 0, .6), c, (112, 92, 62))
HOOKS["blueprint"] = bphook
def Schematic():
    # worn manual, blueprint sheet folded round it and springing open
    book((0, .1, .3), (.5, 1.9, 2.5), "bk_brown", (0, 90, 88))
    N, M_ = 14, 10; bm = bmesh.new(); at = bm.verts.layers.float_vector.new("uvw"); G = {}
    for i in range(N + 1):
        for j in range(M_ + 1):
            x, y = (i / N - .5) * 2.6, (j / M_ - .5) * 2.1; z = .60 + .03 * noise.noise(Vector((x * 2, y * 2, 0))) + .11 * abs(x) ** 1.6 * (1 if x > 0 else .6) + .05 * abs(y) + (.32 * max(0, x + y - 1.5)) ; v = bm.verts.new((x, y, z)); v[at] = (x, y, 0); G[i, j] = v
    for i in range(N):
        for j in range(M_): bm.faces.new((G[i, j], G[i + 1, j], G[i + 1, j + 1], G[i, j + 1]))
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); ob = [bake_down(me, 700, .025, "blueprint", 40)]; move(ob, TR((.12, -.08, 0), (0, 0, 9)))
    g.tube([(-1.02, -.9, .1), (-.95, -.98, .5), (-.6, -1.02, .69)], .03, "cloth_red", 5)
    item("Schematic", .3, 1024)

run_main(globals())
