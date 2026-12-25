import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
FRONT = [("front", (.6, -1, .35), .85, None), ("back", (-.8, 1, .5), .9, None), ("close", (.25, -1, .2), .45, None)]
OPENV = [("front", (.55, -1, .3), .85, None), ("back", (-.6, 1, .4), .9, None), ("close", (.3, -1, .35), .5, None)]

def Fridge():
    m = "enamel"
    for s, d in ((-1, [(.2, -.8, .8, .085)]), (1, [(-.2, .6, .9, .09), (.4, -1.5, .5, .07)])):
        panel((s * 1.1, .1, 2.85), (1.95, .1, 5.3), m, (0, 0, s * 90), (5, 10), [(x, z, r, dd) for x, z, r, dd in d], .02)
    panel((0, .1, 5.5), (2.28, .1, 1.95), m, (-90, 0, 0), (5, 4), [(.4, .2, .8, -.1)], .015)
    B((0, 1.02, 2.9), (2.14, .1, 5.15), "steel_dark"); B((0, .1, .3), (2.14, 1.9, .14), "steel_dark")
    B((0, .15, 4.0), (2.12, 1.75, .16), "liner")                                                    # freezer floor
    for s in (-1, 1): B((s * .93, .1, 2.16), (.14, 1.75, 3.6), "liner")
    B((0, .92, 2.16), (1.9, .08, 3.6), "liner"); B((0, .1, .42), (2.0, 1.7, .1), "liner")
    frame((0, -.84, 2.15), (2.18, 3.86), .1, "rubber", depth=.05)
    B((0, -.7, .16), (2.1, .08, .3), "steel_dark")
    for i in range(9): B((-.88 + i * .22, -.76, .16), (.09, .05, .22), "gunmetal", bevel=0)
    for x in (-.9, .9):
        for y in (-.6, .9): g.cyl((x, y, .12), .09, .24, "rubber", 8, bevel=0)
    # wire shelves, one collapsed
    for z, rot in ((2.9, (0, 0, 0)), (1.95, (0, 17, 3))):
        ob = group(lambda: [g.tube([(-.87, -.62, 0), (.87, -.62, 0), (.87, .85, 0), (-.87, .85, 0)], .025, "chrome", 5, True)] + [g.tube([(-.87, y, .02), (.87, y, .02)], .013, "chrome", 4) for y in (-.35, -.1, .15, .4, .62)])
        move(ob, TR((0, 0, z), rot))
    B((-.45, .05, .78), (.92, 1.3, .62), "liner", (0, 0, 2), bevel=.04)                             # crisper drawer, one missing
    B((-.45, -.62, .98), (.7, .06, .08), "chrome")
    can((.5, .1, .47), .14, .4, GOODS[1], (0, 0, 40), 10); can((.45, -.3, .62), .15, .42, GOODS[0], (90, 0, 65), 10)
    g.lathe((.62, .45, .47), [(.13, 0), (.14, .05), (.14, .42), (.05, .58), (.05, .68), (.065, .68), (.065, .74), (0, .74)], "glass", 10)
    # freezer door, stoved in and rusted shut
    panel((.02, -.98, 4.78), (2.26, .22, 1.42), m, (0, 0, -1.5), (9, 7), [(.35, -.1, .75, .17), (-.6, .3, .4, .07)], .02, bevel=.05)
    B((0, -.86, 4.78), (2.12, .06, 1.3), "rubber")
    handle((.95, -1.07, 4.3), (.95, -1.07, 4.95), (0, -.17, 0), .045, "chrome")
    B((-1.05, -.95, 4.02), (.2, .22, .05), "steel"); B((-1.05, -.95, 5.53), (.22, .24, .05), "steel")
    # condenser coil and compressor
    pts = []
    for i in range(8): pts += [((-.85 if i % 2 else .85), 1.12, 1.4 + i * .42), ((.85 if i % 2 else -.85), 1.12, 1.4 + i * .42)]
    g.tube(pts, .03, "steel_dark", 4)
    for x in (-.5, .5): B((x, 1.1, 2.9), (.06, .1, 3.3), "steel_dark", bevel=0)
    g.lathe((.4, .98, .38), [(.2, 0), (.3, .1), (.3, .35), (.15, .5), (0, .52)], "steel_dark", 10)
    fin("Fridge", 3500, 1024, views=OPENV + [("side", (1, -.35, .2), .85, None)])

def FridgeDoor():
    panel((1.13, -.13, 1.83), (2.26, .22, 3.62), "enamel", (0, 0, 0), (9, 13), [(.3, -.5, .85, .13), (-.5, 1.0, .5, .07), (.7, .9, .35, .06)], .03, bevel=.05)
    frame((1.13, .0, 1.83), (2.16, 3.5), .09, "rubber", depth=.06)
    B((1.13, .02, 1.83), (1.9, .1, 3.25), "liner", bevel=.04)
    for z in (.5, 1.5, 2.55):
        B((1.13, .16, z), (1.8, .26, .05), "liner"); 
        if z != 1.5: B((1.13, .28, z + .17), (1.8, .035, .16), "liner", bevel=.01)
        for x in (.23, 2.03): B((x, .16, z + .13), (.05, .28, .28), "liner")
    g.tube([(.23, .28, 1.68), (1.0, .4, 1.6), (2.03, .28, 1.68)], .02, "chrome", 5)
    handle((2.06, -.23, 2.2), (2.06, -.23, 3.2), (0, -.18, 0), .05, "chrome")
    g.lathe((.6, .16, .52), [(.1, 0), (.1, .32), (.04, .44), (.04, .5), (0, .5)], "glass", 8); can((1.5, .15, 2.57), .1, .26, GOODS[2], segs=9)
    fin("FridgeDoor", 1800, 1024, attach={"parent": "Fridge", "at": [-1.13, -.86, .33], "axis": "Z", "open_deg": -105},
        views=FRONT[:1] + [("back", (.5, 1, .3), .9, None)])

def cab_door(w, h, mat, dmg=0, knob=1):
    """Shaker door with real rails and stiles; hinge edge on x=0, z=0 at the bottom, front at -Y"""
    t = .13; r = .32
    for x in (r / 2, w - r / 2): g.plank((x, -t / 2, h / 2), (r, t, h), mat, warp=.012, chip=.01, bevel=.02)
    for z in (r / 2, h - r / 2): g.plank((w / 2, -t / 2, z), (w - 2 * r + .02, t - .01, r), mat, warp=.008, chip=.0, bevel=.015)
    B((w / 2, -.045, h / 2), (w - 2 * r + .04, .06, h - 2 * r + .04), mat, bevel=0, cuts=2, jitter=.02)
    for z in (.35, h - .35): g.cyl((.0, -.06, z), .04, .24, "steel", 6, bevel=0); B((.09, .005, z), (.18, .02, .2), "steel", bevel=.005)
    if knob: g.lathe((w - .16, -t, h * (.75 if knob == 1 else .25)), [(.03, 0), (.03, .05), (.075, .08), (.075, .11), (.03, .14)], "brass", 8, (90, 0, 0))

def KitchenCupboard():
    """Upper wall cabinet; origin = bottom centre of the back, wall at y=0"""
    c, W, H, D = "cupboard", 4.0, 2.8, 1.15
    for s in (-1, 1): B((s * (W / 2 - .05), -D / 2, H / 2), (.1, D, H), c, grain="Z")
    B((0, -.04, H / 2), (W - .1, .06, H - .1), "cup_in", grain="X")
    for z in (.06, H - .06): B((0, -D / 2, z), (W - .1, D - .02, .11), "cup_in" if z < 1 else c)
    g.plank((-.93, -D / 2 + .05, 1.42), (1.9, D - .2, .08), "cup_in", (0, 0, 0), .01, 0)
    g.plank((.97, -D / 2 + .03, 1.18), (1.85, D - .22, .08), "cup_in", (0, 15, 2), .02, .03)       # peg gone
    B((0, -D / 2, H / 2), (.1, D - .04, H - .15), c, grain="Z")
    B((0, -D + .04, H - .08), (W, .1, .16), c); B((0, -D + .04, .07), (W, .1, .14), c)
    g.plank((0, -D - .02, H + .04), (W + .16, .2, .14), c, (0, .8, 0), .01, .02)                  # cornice
    # left door hanging off its bottom hinge
    ob = group(cab_door, 1.93, 2.62, c); move(ob, TR((-1.98, -D - .02, .02), (0, 7, -68)))
    goods_row(-1.8, -.3, -.45, 1.46, "can", 0); goods_row(.2, .9, -.5, .12, "box"); can((1.3, -.6, .27), .15, .42, GOODS[0], (90, 0, 30), 10)
    # jars and a stack of plates
    for i in range(4): g.lathe((-1.2, -.55, .12 + i * .05), [(.2, 0), (.34, .05), (.32, .05)], "porcelain", 12)
    g.lathe((-.55, -.6, .12), [(.13, 0), (.15, .04), (.15, .36), (.1, .44), (.115, .44), (.115, .52), (0, .52)], "glass", 10)
    fin("KitchenCupboard", 2600, 1024, views=OPENV, mud=0)

def KitchenCupboardDoor():
    cab_door(1.95, 2.62, "cupboard", knob=1)
    # opens to the right: hinge on the right edge
    move(g.pieces, Matrix.Scale(-1, 4, (1, 0, 0)))
    for o in g.pieces: o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.data.flip_normals()
    fin("KitchenCupboardDoor", 800, 512, attach={"parent": "KitchenCupboard", "at": [1.98, -1.17, .08], "axis": "Z", "open_deg": 110}, views=FRONT[:2], mud=0)

def KitchenSinkUnit():
    c, W, D, H = "cupboard", 4.0, 2.05, 2.85
    for s in (-1, 1): B((s * (W / 2 - .06), .02, H / 2), (.1, D - .06, H), c, grain="Z")
    B((0, D / 2 - .06, H / 2 + .1), (W - .15, .07, H - .3), "cup_in"); B((0, .05, .42), (W - .15, D - .2, .1), "cup_in")
    B((0, -.75, .2), (W - .2, .08, .4), "varnish_dk")                                                # recessed kick board
    for z in (.42, 2.28, 2.8): B((0, -D / 2 + .06, z), (W - .1, .12, .14), c)
    for x in (0,): B((x, -D / 2 + .06, 1.6), (.16, .12, 2.4), c, grain="Z")
    for x, rz in ((-.98, 0), (.98, 2)):                                                             # drawer fronts, one sprung
        panel((x, -D / 2 - .06 - .03 * rz, 2.54), (1.82, .12, .42), c, (0, rz, rz), (3, 1), warp=.01, bevel=.025); handle((x - .22, -D / 2 - .12 - .03 * rz, 2.54), (x + .22, -D / 2 - .12 - .03 * rz, 2.54), (0, -.1, 0), .025, "chrome", 5)
    ob = group(cab_door, 1.9, 1.78, c, 0); move(ob, TR((-1.95, -D / 2 - .01, .43), (0, 1.5, -9)))
    # worktop with a pressed-steel sink let into it
    x0, x1, y0, y1 = -.35, 1.5, -.62, .62; t = "laminate"; z = H + .08
    B(((x0 - 2.1) / 2, -.03, z), (x0 + 2.1, D + .16, .16), t, bevel=.03); B(((x1 + 2.1) / 2, -.03, z), (2.1 - x1, D + .16, .16), t, bevel=.03)
    for a, b in ((-1.11, y0), (y1, 1.05)): B(((x0 + x1) / 2, (a + b) / 2, z), (x1 - x0 + .02, b - a, .16), t, bevel=.02)
    def rr(w, d, r, z): return [(cx * (w / 2 - r) + r * math.cos(a + k * math.pi / 6) + .575, cy * (d / 2 - r) + r * math.sin(a + k * math.pi / 6), z) for cx, cy, a in ((1, 1, 0), (-1, 1, math.pi / 2), (-1, -1, math.pi), (1, -1, math.pi * 1.5)) for k in range(4)]
    g.loft([rr(1.75, 1.18, .2, 2.05), rr(1.86, 1.26, .2, 2.2), rr(1.9, 1.3, .2, 2.95), rr(2.12, 1.5, .22, 3.02), rr(2.1, 1.48, .2, 3.05), rr(1.84, 1.24, .22, 3.03), rr(1.74, 1.16, .24, 2.3), rr(1.5, .95, .25, 2.2)], "chrome", smooth=45)
    g.cyl((.55, 0, 2.2), .12, .05, "steel_dark", 10, bevel=.01)
    g.tube([(.55, 0, 2.1), (.55, 0, 1.3), (.55, .12, 1.1), (.55, .35, 1.05), (.55, .5, 1.2), (.55, .55, 1.5), (.55, .95, 1.55)], .09, "plastic", 7)
    g.lathe((.55, .84, 3.0), [(.16, 0), (.16, .06), (.08, .1), (.07, .3)], "chrome", 9)
    g.tube([(.55, .84, 3.2), (.55, .84, 3.8), (.53, .74, 3.98), (.5, .5, 4.02), (.47, .28, 3.92), (.46, .24, 3.72)], .05, "chrome", 7)
    for s in (-1, 1): g.lathe((.55 + s * .36, .84, 3.0), [(.07, 0), (.06, .14), (.12, .17), (.12, .23), (0, .25)], "chrome", 7)
    B((0, 1.02, 3.2), (4.15, .09, .44), t, bevel=.02)                                               # splashback
    for i in range(3): g.lathe((-1.35 + .02 * i, -.1 + .03 * i, 3.0 + i * .05), [(.2, 0), (.36, .06), (.33, .06)], "porcelain", 14, (R.uniform(-3, 3), 3 * i, 0))
    can((-.8, .5, 3.005), .15, .42, GOODS[0], segs=12); can((1.8, -.3, 3.155), .15, .42, GOODS[3], (90, 0, 70), 12)
    g.lathe((1.3, .2, .47), [(.17, 0), (.19, .05), (.19, .55), (.07, .7), (.07, .85), (0, .86)], "bk_blue", 9)
    fin("KitchenSinkUnit", 3200, 1024, views=OPENV + [("top", (.2, -.7, 1), .6, (0, 0, 2.6))])

def KitchenSinkDoor():
    cab_door(1.9, 1.78, "cupboard", knob=1); move(g.pieces, Matrix.Scale(-1, 4, (1, 0, 0)))
    for o in g.pieces: o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.data.flip_normals()
    fin("KitchenSinkDoor", 800, 512, attach={"parent": "KitchenSinkUnit", "at": [1.95, -1.04, .43], "axis": "Z", "open_deg": 110}, views=FRONT[:2])

def gondola(broken, bare=False):
    m = "metal_shop"
    for x in (-1.95, 1.95):
        B((x, .72, 2.65), (.14, .12, 5.3), "steel_dark"); 
        for i in range(8): B((x * .985, .652, .9 + i * .55), (.04, .02, .2), "gunmetal", bevel=0)
    panel((0, .74, 2.9), (3.8, .06, 4.6), m, n=(8, 9), dents=[(.6, .5, 1.1, .1), (-1, -1.2, .8, .09)] if broken else [(-.8, -.2, .8, .06)], warp=.04, bevel=0)
    B((0, .73, 5.28), (4.05, .18, .12), m)
    B((0, -.03, .18), (3.9, 1.5, .34), m, bevel=.03); B((0, -.8, .16), (3.95, .05, .28), "steel_dark")
    def shelf(z, dep, rot=(0, 0, 0), at=None, d=()):
        def f():
            panel((0, -dep / 2, 0), (3.84, .05, dep), m, (-90, 0, 0), (6, 2), d, .012, bevel=0)
            B((0, -dep - .02, .0), (3.86, .05, .2), "metal_red", bevel=.015)
            for x in (-1.88, 1.88): g.prism((x, -dep / 2, -.12), [(-dep / 2, -.13), (dep / 2, .1), (-dep / 2, .1)], .05, m, (0, 0, -90), bevel=0)
        ob = group(f); move(ob, TR(at or (0, .68, z), rot)); return ob
    if not broken:
        for z, d in ((1.55, 1.25), (2.75, 1.15), (3.95, 1.05)): shelf(z, d, (0, R.uniform(-.7, .7), 0), d=[(R.uniform(-1, 1), 0, .7, .05)])
        if bare:                                                                                     # nearly stripped: a few leftovers and a pulled-down price rail
            goods_row(.4, 1.5, -.2, .37, "can", .5); goods_row(-1.7, -.9, .1, 1.6, "box"); goods_row(.9, 1.7, .1, 2.8, "can"); can((-.4, .1, 2.93), .15, .42, GOODS[3], (90, 0, 65), 9, simple=True); carton((-.9, -.1, 4.09), (.42, .62, .2), CARTONS[1], (0, 0, 35))
            B((.3, -.98, 1.02), (2.3, .04, .2), "metal_red", (6, 24, 3), bevel=.01); B((-1.1, -.2, .43), (.9, .7, .1), "card2", (0, 0, 20), bevel=0, cuts=2, jitter=.05); return
        goods_row(-1.8, 1.8, -.35, .37); goods_row(-1.8, 1.4, -.1, 1.6, fall=.2); goods_row(-1.7, 1.8, .1, 2.8); goods_row(-1.2, .8, .1, 4.0, "box")
        goods_row(-1.6, .4, .25, 1.6, "can")
    else:
        shelf(3.95, 1.05, (0, -1, 0)); goods_row(-1.7, -.2, .1, 3.99, "box")
        shelf(2.75, 1.15, (0, 19, 4), (0, .62, 2.35), [(.4, 0, .9, .12)])                             # right brackets torn out
        shelf(1.55, 1.25, (38, 4, -3), (0, .55, 1.62), [(-.6, 0, .9, -.12)])                          # hanging by its back edge
        for i in range(9):                                                                             # spill
            x, y = R.uniform(-1.8, 1.9), R.uniform(-1.9, -.95)
            can((x, y, .15), .15, .42, GOODS[i % 5], (90, 0, R.uniform(0, 360)), 10, .35 if i % 3 == 0 else 0, simple=i % 3 != 0)
        for i in range(6): carton((R.uniform(-1.8, 1.8), -1.25 - .22 * (i % 3), .105), (.44, .62, .2), CARTONS[i % 3], (0, 0, R.uniform(0, 180)))
        goods_row(-1.5, 1.5, .1, .36, fall=.5)
def ShelfGondola(): gondola(0); fin("ShelfGondola", 3500, 1024, views=OPENV)
def ShelfGondolaBare(): gondola(0, True); fin("ShelfGondolaBare", 3500, 1024, views=OPENV)
def ShelfGondolaBroken(): gondola(1); fin("ShelfGondolaBroken", 3500, 1024, views=OPENV)

def locker_door(dents):
    w, h = 1.14, 5.35
    panel((w / 2, -.04, h / 2), (w, .06, h), "metal_locker", n=(6, 14), dents=dents, warp=.025, bevel=.012)
    for x in (.05, w - .05): B((x, .02, h / 2), (.05, .1, h - .1), "metal_locker", grain="Z", bevel=0)
    for z0 in (.55, 4.3):
        for i in range(5): B((w / 2, -.085, z0 + i * .13), (.62, .07, .035), "metal_locker", (32, 0, 0), bevel=.01)
    B((w - .17, -.09, 2.75), (.16, .06, .5), "steel"); g.tube([(w - .17, -.1, 2.9), (w - .17, -.2, 2.85), (w - .17, -.2, 2.65), (w - .17, -.1, 2.6)], .025, "steel", 5)
    B((w / 2, -.085, 3.95), (.34, .03, .14), "tin", bevel=.01)
def Locker():
    """Two bays: the left door is jammed shut, the right one is a separate piece"""
    m, D = "metal_locker", 1.55
    for s in (-1, 1): panel((s * 1.2, 0, 3.0), (D, .06, 5.8), m, (0, 0, s * 90), (4, 9), [(.1, .6, .8, .13), (-.3, -1.6, .5, .06)], .02, bevel=.01)
    B((0, .02, 2.95), (.06, D - .05, 5.6), m, grain="Z"); B((0, D / 2 - .03, 2.95), (2.36, .05, 5.7), m, grain="Z")
    panel((0, 0, 5.88), (2.44, .06, D), m, (-90, 0, 0), (5, 3), [(.3, 0, .8, -.09)], .01, bevel=.01); B((0, 0, .33), (2.36, D - .06, .08), m)
    B((0, .05, .16), (2.3, D - .2, .3), "steel_dark")
    for z in (.33, 5.82): B((0, -D / 2 + .05, z), (2.42, .1, .1), m)
    for x in (-1.18, 0, 1.18): B((x, -D / 2 + .05, 3.05), (.09, .1, 5.5), m, grain="Z")
    B((.6, .03, 4.85), (1.12, D - .15, .06), m)
    ob = group(locker_door, [(0, -.6, .55, .17), (.2, 1.3, .4, .09), (-.2, -1.9, .4, .07)]); move(ob, TR((-1.17, -D / 2 - .02, .37), (0, .7, -4)))
    for x in (.35, .85): g.tube([(x, .6, 4.6), (x, .35, 4.55), (x, .3, 4.62)], .02, "steel", 5)
    # coat on the hook, boots, box
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=30, y_segments=38, size=.5)
    for v in bm.verts: a, b = v.co.x, v.co.y; v.co = Vector((.62 + a * .8, .32 - .12 * math.cos(a * 9), 3.4 + b * 2.4 - .35 * abs(a)))
    walls = g.pieces[:]; coat = sim(bm, walls[:4], 45, tris=520, thick=.05, mat="denim", floor=False, shrink=-.05, bend=.15, shake=.12, self_col=True, pins=lambda c: 1 if c.z > 4.36 and abs(c.x - .62) < .16 else 0)
    for v in coat.data.vertices: v.co.x = min(1.1, max(.09, v.co.x)); v.co.y = min(.68, max(-.62, v.co.y))
    for x in (.55, .72): g.tube([(.85, .3, 4.6), (x + .1, .28, 4.56), (x, .28, 4.35)], .035, "denim", 5)
    carton((.55, .1, 5.05), (.6, .5, .34), "card", (0, 0, 14)); g.cyl((.95, .1, 5.02), .12, .28, GOODS[2], 9, bevel=0)
    for x, a in ((.4, 8), (.78, -12)):
        g.loft([[(xx * w, yy * l + o, z) for xx, yy in ((-1, -1), (0, -1.15), (1, -1), (1, .9), (0, 1), (-1, .9))] for z, w, l, o in ((0, .13, .34, 0), (.08, .13, .34, 0), (.18, .12, .3, .03), (.3, .11, .15, .14), (.62, .11, .14, .15), (.6, .08, .11, .15), (.35, .07, .1, .15))], "leather", (x, .05, .37), (0, 0, a), smooth=60)
    fin("Locker", 3400, 1024, views=OPENV)
def LockerDoor():
    locker_door([(.1, .9, .5, .12), (-.15, -1.2, .6, .1)]); move(g.pieces, Matrix.Scale(-1, 4, (1, 0, 0)))
    for o in g.pieces: o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.data.flip_normals()
    fin("LockerDoor", 1300, 1024, attach={"parent": "Locker", "at": [1.17, -.79, .37], "axis": "Z", "open_deg": 110}, views=FRONT[:2])

def Safe():
    m, W, D, H = "safe", 2.3, 2.1, 2.7
    for s in (-1, 1): B((s * (W / 2 - .13), 0, H / 2 + .15), (.26, D, H), m, bevel=.06, cuts=2, jitter=.02, grain="Z")
    for z in (.28, H + .02): B((0, 0, z), (W - .1, D, .26), m, bevel=.06)
    B((0, D / 2 - .13, H / 2 + .15), (W - .1, .26, H - .1), m, grain="Z", bevel=.05)
    frame((0, -D / 2 + .1, H / 2 + .15), (W - .42, H - .42), .08, "steel", depth=.24)
    for x in (-.85, .85):
        for y in (-.75, .75): g.cyl((x, y, .09), .14, .18, "steel_dark", 10)
    B((0, .1, 1.45), (W - .5, D - .55, .07), "steel_dark"); B((.02, .15, .47), (1.7, 1.3, .1), "leather")
    for z in (.75, 2.3): g.cyl((-W / 2 + .06, -D / 2 - .06, z), .085, .4, "steel", 10, bevel=.015)
    # what the last looter left
    for i in range(5): B((-.35 + R.uniform(-.1, .1), .1 + R.uniform(-.2, .2), 1.51 + i * .03), (.62, .85, .025), "paper", (0, 0, R.uniform(-25, 25)), bevel=0)
    carton((.5, .2, 1.63), (.5, .7, .28), "card2", (0, 0, 9)); B((-.3, 0, .62), (.5, .8, .2), "bk_brown", (0, 0, 20))
    for i in range(4): g.cyl((.45 + R.uniform(-.2, .2), -.2 + i * .12, .55), .05, .05, "brass", 8, bevel=0)
    fin("Safe", 1600, 1024, views=OPENV, mud=.2)
def SafeDoor():
    w, h = 1.82, 2.22
    B((w / 2, -.13, h / 2), (w, .3, h), "safe", bevel=.06, cuts=2, jitter=.015, grain="Z"); B((w / 2, .06, h / 2), (w - .22, .16, h - .22), "steel", bevel=.03, grain="Z")
    frame((w / 2, -.285, h / 2), (w - .3, h - .3), .06, "brass", depth=.03, bevel=.01)
    g.lathe((w / 2 + .1, -.28, h * .64), [(.3, 0), (.3, .05), (.24, .08), (.22, .2), (.13, .23), (0, .23)], "chrome", 20, (90, 0, 0), smooth=30)
    for i in range(20): B((w / 2 + .1 + .27 * math.cos(i * .314), -.345, h * .64 + .27 * math.sin(i * .314)), (.045, .02, .012), "gunmetal", (0, -math.degrees(i * .314), 0), bevel=0)
    g.lathe((w / 2 + .1, -.28, h * .3), [(.13, 0), (.13, .07), (.08, .09), (.08, .28), (.11, .3), (.11, .36), (0, .38)], "chrome", 10, (90, 0, 0))
    for a in (15, 135, 255):
        d = Vector((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))); c = Vector((w / 2 + .1, -.58, h * .3)); g.tube([c, c + d * .33], .035, "chrome", 6); g.lathe(c + d * .36, [(0, -.06), (.055, -.03), (.055, .03), (0, .06)], "chrome", 7)
    for z in (.45, h / 2, h - .45): g.cyl((w - .06, .07, z), .06, .24, "steel", 8, (0, 90, 0), bevel=.01)
    for z in (.45, 1.98): B((.05, -.1, z), (.12, .2, .36), "steel", bevel=.03)
    for x0, z0 in ((1.45, .75), (1.35, 1.75)): B((x0, -.29, z0), (.3, .02, .05), "rust", (0, 40, 0), bevel=.005)
    fin("SafeDoor", 1600, 1024, attach={"parent": "Safe", "at": [-.92, -1.05, .39], "axis": "Z", "open_deg": -110}, views=FRONT[:2] + [("close", (.2, -1, .1), .6, None)], mud=0)

def drawer(w, h, d, mat, papers=True, dent=()):
    panel((0, -.05, 0), (w, .1, h), mat, n=(5, 4), dents=dent, warp=.01, bevel=.025)
    for s in (-1, 1): B((s * (w / 2 - .08), d / 2, -.06), (.05, d, h - .22), "steel", bevel=0, grain="Y")
    B((0, d / 2, -h / 2 + .06), (w - .14, d, .05), "steel", bevel=0); B((0, d, -.06), (w - .12, .05, h - .22), "steel", bevel=0)
    frame((0, -.115, h * .22), (.52, .22), .035, "tin", depth=.035, bevel=.006); B((0, -.105, h * .22), (.46, .02, .16), "paper", bevel=0)
    handle((-.22, -.1, -h * .12), (.22, -.1, -h * .12), (0, -.13, 0), .035, "chrome", 6)
    if papers:
        y = .12
        while y < d - .2:
            k = R.uniform(.02, .05); B((R.uniform(-.04, .04), y + k / 2, -.02 + R.uniform(-.03, .08)), (w - .3, k, h - .34), R.choice(["card", "paper", "card2"]), (R.uniform(-6, 14), 0, 0), bevel=0); y += k + R.uniform(.02, .16)
def FilingCabinet():
    m, W, D, H = "metal_beige", 1.6, 2.1, 4.5
    for s in (-1, 1): panel((s * (W / 2 - .03), 0, H / 2), (D, .06, H), m, (0, 0, s * 90), (5, 8), [(.2, .5, .8, .12), (-.4, -1.3, .5, .07)], .015, bevel=.012)
    B((0, D / 2 - .03, H / 2), (W - .06, .06, H - .04), m, grain="Z"); panel((0, 0, H - .03), (W, .06, D), m, (-90, 0, 0), (3, 4), [(.2, -.4, .5, -.05)], .01, bevel=.012); B((0, 0, .1), (W - .08, D - .1, .2), "steel_dark")
    zs = [.2 + 1.05 * i for i in range(5)]
    for z in zs: B((0, -D / 2 + .1, z), (W - .08, .16, .07), m, bevel=.01)
    for i, (y, rz, rx) in enumerate(((0, 0, 0), None, (-.55, 3, 4), (0, 0, 0))) if False else ((0, (0, 0, 0)), (2, (-.75, 2, 3)), (3, (0, 0, 0))):
        y, rz, rx = rz if isinstance(rz, tuple) else (0, 0, 0)
        ob = group(drawer, W - .12, .96, 1.75, m, i == 2, [(R.uniform(-.3, .3), 0, .45, .07)] if i else [(.2, .1, .6, .12)]); move(ob, TR((0, -D / 2 - .0 + y, zs[i] + .53), (rx, 0, rz)))
    for i in range(6): B((R.uniform(-.4, .4), R.uniform(-.6, .5), H + .012 + i * .012), (.62, .85, .012), "paper", (0, 0, R.uniform(0, 180)), bevel=0)
    B((-.2, .3, H + .2), (.7, .5, .28), "card2", (0, 0, 24))
    fin("FilingCabinet", 2400, 1024, views=FRONT)
def FilingDrawer():
    drawer(1.48, .96, 1.75, "metal_beige", True, [(-.3, -.1, .5, .08)])
    fin("FilingDrawer", 700, 512, attach={"parent": "FilingCabinet", "at": [0, -1.05, 1.78], "slide": [0, -1.45, 0]}, views=[("front", (.6, -1, .6), .9, None), ("back", (-.8, 1, .8), .9, None)], mud=0)

def wrench(loc, L, rz, mat="chrome", rx=0):
    a = [(math.radians(35 + i * 58), .13) for i in range(6)]
    head = [(-L / 2 + .02, -.035)] + [(-L / 2 - .1 + .13 * math.cos(t), .13 * math.sin(t)) for t in (math.radians(x) for x in (-50, -90, -130, -160))] + [(-L / 2 - .1, -.04), (-L / 2 - .1, .04)] + [(-L / 2 - .1 + .13 * math.cos(t), .13 * math.sin(t)) for t in (math.radians(x) for x in (160, 130, 90, 50))] + [(-L / 2 + .02, .035), (L / 2, .05), (L / 2 + .1, .1), (L / 2 + .2, .05), (L / 2 + .2, -.05), (L / 2 + .1, -.1), (L / 2, -.05)]
    return g.prism(loc, head, .045, mat, (90 + rx, 0, rz), bevel=.01)
def ToolChest():
    m, W, D = "metal_red", 2.7, 1.6
    for x in (-1.1, 1.1):
        for y in (-.55, .55): g.cyl((x, y, .17), .17, .11, "rubber", 12, (0, 90, 10), bevel=.02); B((x, y, .34), (.24, .26, .06), "steel"); B((x - .08, y, .26), (.03, .14, .2), "steel", bevel=0); B((x + .08, y, .26), (.03, .14, .2), "steel", bevel=0)
    for s in (-1, 1): panel((s * (W / 2 - .03), 0, 1.75), (D, .07, 2.8), m, (0, 0, s * 90), (4, 6), [(0, .4, .7, .1)], .015, bevel=.015)
    B((0, D / 2 - .04, 1.75), (W - .08, .07, 2.75), m); B((0, 0, .42), (W - .06, D - .02, .1), m); B((0, 0, 2.42), (W - .1, D - .1, .06), "steel_dark")
    zz = [(.5, .72), (1.24, .42), (1.68, .34), (2.04, .34)]
    for i, (z, h) in enumerate(zz):
        o, rz = (.55, 2) if i == 2 else (.02 * R.random(), 0)
        def f():
            panel((0, 0, h / 2), (W - .2, .08, h - .04), m, n=(6, 2), dents=[(R.uniform(-.8, .8), 0, .5, .06)], warp=.01, bevel=.015)
            B((0, -.07, h - .1), (W - .34, .09, .045), "chrome", bevel=.012)
            if i == 2: B((0, .55, .05), (W - .35, 1.05, .04), "steel", bevel=0); [B((s * (W / 2 - .17), .55, h / 2 - .02), (.04, 1.05, h - .1), "steel", bevel=0) for s in (-1, 1)]; wrench((.3, .25, .11), .8, 8); wrench((-.5, .3, .11), .6, -20); g.tube([(-.95, .1, .12), (-.8, .45, .12)], .04, "metal_red", 6)
        move(group(f), TR((0, -D / 2 + .04 - o, z), (0, 0, rz)))
    for x in (-W / 2 + .07, W / 2 - .07): B((x, -D / 2 + .05, 1.6), (.09, .09, 2.4), m, grain="Z")
    B((0, -D / 2 + .06, 2.62), (W - .1, .07, .55), m); handle((-W / 2 - .03, -.35, 2.6), (-W / 2 - .03, .35, 2.6), (-.16, 0, 0), .035, "chrome")
    # top tray
    wrench((-.5, 0, 2.48), .9, 25); wrench((.2, .2, 2.48), .7, 70); B((.75, -.1, 2.55), (.5, .3, .2), "metal_blue" if "metal_blue" in g.MATS else "paint_blue", (0, 0, 15))
    g.tube([(-.95, -.4, 2.5), (-.1, -.45, 2.5)], .035, "chrome", 6); g.cyl((-1.08, -.39, 2.5), .06, .35, "bk_red", 7, (0, 90, -3)); g.lathe((.9, .4, 2.45), [(.12, 0), (.12, .3), (.05, .38), (.02, .6), (0, .6)], "steel", 9)
    cl = sim(pillow_bm((.15, -.35, 2.62), (.8, .5, .16), (0, 0, 20), .09, .3), frames=20, pressure=.2, shrink=-.15, tris=160, mat="cloth_red", floor=False, gravity=0, shake=.12)
    fin("ToolChest", 3000, 1024, views=OPENV + [("top", (.2, -.8, 1), .65, (0, 0, 2.2))])
def ToolChestLid():
    """Hinge line on the origin (back top edge); lid lies towards -Y"""
    W, D = 2.72, 1.64
    panel((0, -D / 2, .27), (W, .06, D), "metal_red", (-90, 0, 0), (7, 5), [(.5, .1, .7, .09)], .015, bevel=.015)
    for y in (-D + .03, -.03): B((0, y, .13), (W, .06, .26), "metal_red", bevel=.015)
    for s in (-1, 1): B((s * (W / 2 - .03), -D / 2, .13), (.06, D - .06, .26), "metal_red", bevel=.015)
    handle((-.3, -D, .14), (.3, -D, .14), (0, -.13, 0), .035, "chrome"); B((.85, -D - .02, .06), (.24, .06, .2), "chrome")
    for x in (-.9, .9): g.cyl((x, .0, .0), .035, .4, "steel", 6, (0, 90, 0), bevel=0)
    fin("ToolChestLid", 600, 512, attach={"parent": "ToolChest", "at": [0, .82, 3.16], "axis": "X", "open_deg": -100}, views=[("front", (.6, -1, .7), .9, None), ("back", (.6, -1, -.7), .9, None)], mud=0, floor=False)

def WeaponCrate():
    m, L, D, H = "wood_green", 4.6, 1.75, 1.25
    for s in (-1, 1):
        for i in range(2): g.plank((R.uniform(-.02, .02), s * (D / 2 - .06), .42 + i * .56), (L - .05, .12, .55), m, (0, 0, 0), .012, .02)
        for i in range(2): g.plank((s * (L / 2 - .08), 0, .42 + i * .56), (.12, D - .22, .55), m, (0, 0, 0), .01, .01)
        for x in (-1.55, 1.55): g.plank((x, s * (D / 2 + .05), .7), (.3, .1, 1.12), m, (0, R.uniform(-1, 1), 0), .01, .01)
        g.plank((s * (L / 2 + .02), 0, 1.12), (.12, D - .1, .2), m, (0, 0, 0), .005, .01); g.plank((s * (L / 2 + .02), 0, .3), (.12, D - .1, .2), m, (0, 0, 0), .005, .01)
        # rope handles through the end battens
        pts = [(s * (L / 2 + .02), -.36, 1.08), (s * (L / 2 + .14), -.35, 1.0), (s * (L / 2 + .2), -.22, .78), (s * (L / 2 + .22), .02, .7 + s * .02), (s * (L / 2 + .2), .24, .8), (s * (L / 2 + .14), .35, 1.0), (s * (L / 2 + .02), .36, 1.08)]
        g.tube(pts, .055, "cloth", 7)
        for y in (-.36, .36): g.lathe((s * (L / 2 + .12), y, 1.04), [(0, -.09), (.09, -.04), (.09, .05), (0, .1)], "cloth", 7)
        for x in (-1.6, 1.6): B((x, s * .3, .07), (.35, .9 if s > 0 else .8, .14), "wood_dark")
    B((0, 0, .19), (L - .2, D - .15, .1), "wood")
    for x in (-.95, .95):
        B((x, -D / 2 - .03, 1.1), (.26, .05, .3), "steel"); g.tube([(x - .08, -D / 2 - .06, 1.12), (x - .08, -D / 2 - .12, .95), (x + .08, -D / 2 - .12, .95), (x + .08, -D / 2 - .06, 1.12)], .022, "steel", 5)
    for sx in (-1, 1):
        for sy in (-1, 1): g.mesh([(0, 0, 0), (.34, 0, 0), (.34, .03, 0), (.03, .03, 0), (.03, .34, 0), (0, .34, 0)] + [(a, b, .34) for a, b in ((0, 0), (.34, 0), (.34, .03), (.03, .03), (.03, .34), (0, .34))], [(0, 1, 2, 3, 4, 5), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], "steel", (sx * (L / 2 + .025), sy * (D / 2 + .025), .14), (0, 0, {(-1, -1): 0, (1, -1): 90, (1, 1): 180, (-1, 1): 270}[sx, sy]), bevel=.008)
    # notched racks, packing straw, a few loose rounds
    for x in (-1.3, 1.1): g.prism((x, 0, .62), [(-.72, -.36), (.72, -.36), (.72, .3), (.5, .3), (.42, .06), (.3, .06), (.22, .3), (-.06, .3), (-.14, .06), (-.26, .06), (-.34, .3), (-.72, .3)], .14, "wood", (0, 0, 90), bevel=.01)
    cushion((-.05, .0, .46), (3.7, 1.15, .32), "straw", tris=420, shrink=-.12, pressure=.5, rnd=.1, seg=.15)
    for i in range(7): x, y = R.uniform(-1.8, 1.8), R.uniform(-.5, .5); g.lathe((x, y, .72), [(.05, 0), (.05, .22), (.035, .26), (.035, .3), (0, .42)], "brass", 7, (90, 0, R.uniform(0, 360)))
    fin("WeaponCrate", 2600, 1024, views=OPENV + [("top", (.2, -.8, 1), .7, None)])
def WeaponCrateLid():
    L, D, m = 4.64, 1.8, "wood_green"
    for i in range(3): g.plank((R.uniform(-.02, .02), -.3 - i * .6, .07 + R.uniform(-.005, .01)), (L, .59, .12), m, (0, 0, 0), .015, .04)
    for x in (-1.55, 1.55): g.plank((x, -D / 2, .17), (.3, D, .1), m, (0, 0, R.uniform(-1, 1)), .01, .02)
    for x in (-.95, .95): B((x, -D - .03, .05), (.22, .05, .2), "steel"); B((x, -D + .12, .145), (.22, .32, .03), "steel", bevel=.008); B((x, -.1, .145), (.22, .4, .03), "steel", bevel=.008); g.cyl((x, .02, .02), .04, .3, "steel", 6, (0, 90, 0), bevel=0)
    fin("WeaponCrateLid", 800, 1024, attach={"parent": "WeaponCrate", "at": [0, .92, 1.27], "axis": "X", "open_deg": -105}, views=[("front", (.5, -1, .8), .8, None), ("back", (.5, 1, -.7), .9, None)], mud=0, floor=False)
g.MATS["straw"] = ("wood", (150, 124, 74), (84, 64, 34), {})

def cardhook(n, ch, nt):
    s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(n.attr("lco"), s.inputs[0]); c = ch["color"]; v = n.attr("gco")
    fl = n.m("SINE", n.m("MULTIPLY", n.m("ADD", s.outputs[0], s.outputs[1]), 62)); bump_add(n, nt, n.m("MULTIPLY", n.rng(fl, -1, 1), n.rng(n.noise(v, 1.5, 4), .4, .6)), .18)
    p = nt.nodes["Geometry"].outputs["Position"] if "Geometry" in nt.nodes else n.attr("lco")
    z = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(p, z.inputs[0])
    wet = n.m("MULTIPLY_ADD", n.noise(v, 1.2, 6), 1.8, n.m("MULTIPLY", z.outputs[2], -.45)); m = n.rng(wet, .62, .66); rim = n.m("MULTIPLY", m, n.rng(wet, .66, .74, 1, 0))
    c = n.mix(n.m("MULTIPLY", m, .5), c, (74, 54, 34)); c = n.mix(n.m("MULTIPLY", rim, .4), c, (48, 34, 22))
    ch["color"] = n.mix(n.m("MULTIPLY", n.rng(n.noise(v, 11, 5, .7), .56, .72), .4), c, (178, 152, 114))
HOOKS["card"] = HOOKS["card2"] = cardhook
def cbox(loc, size, rot=(0, 0, 0), mat="card", open=False, sag=.08, tape=True, fill=False):
    w, d, h = size; t = .035
    if not open:
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=5, use_grid_fill=True); s = Vector([R.random() * 40 for _ in range(3)])
        for v in bm.verts:
            x, y, z = v.co * 2; v.co = Vector((x * w / 2, y * d / 2, z * h / 2)); bulge = .045 * (1 - z * z)
            v.co.x += math.copysign(bulge * (1 - y * y), x) if abs(x) > .99 else 0; v.co.y += math.copysign(bulge * (1 - x * x), y) if abs(y) > .99 else 0
            if z > .99: v.co.z -= sag * (1 - x * x) * (1 - y * y)
            v.co += noise.noise_vector(v.co * 1.3 + s) * .05
            if z < -.99: v.co.z = -h / 2
        ob = [g._add(bm, mat, (0, 0, 0), (0, 0, 0), "X", .02, 50)]
        if tape: ob.append(strap([(x * w / 2 * 1.02, 0, z) for x, z in ((-1, h * .15), (-1, h * .5), (-.5, h * .5), (0, h * .5), (.5, h * .5), (1, h * .5), (1, h * .2))], .2, "tape_brown", t=.012, on=ob[0], lift=.012))
        move(ob, TR(loc, rot)); return ob
    ob = []
    for s in (-1, 1):
        ob.append(panel((s * w / 2, 0, 0), (d, t, h), mat, (0, 0, s * 90), (3, 3), warp=.09, bevel=0)); ob.append(panel((0, s * d / 2, 0), (w, t, h), mat, (0, 0, 0 if s < 0 else 180), (4, 3), warp=.09, bevel=0))
    ob.append(B((0, 0, -h / 2 + .03), (w - .02, d - .02, .05), mat, bevel=0))
    for s in (-1, 1):                                                                    # flaps fold out and droop
        a = R.uniform(25, 70); f = d * .46
        k = panel((0, 0, 0), (w * .97, t, f), mat, n=(4, 3), warp=.05, bevel=0, fn=lambda x, z: -.12 * (z / f + .5) ** 2); move([k], Matrix.Translation((0, s * d / 2, h / 2 - .02)) @ TR(rot=(0, 0, 0 if s < 0 else 180)) @ TR(rot=(a, 0, 0)) @ Matrix.Translation((0, 0, f / 2))); ob.append(k)
        a = R.uniform(40, 115); k = panel((0, 0, 0), (d * .97, t, f), mat, n=(3, 2), warp=.05, bevel=0); move([k], Matrix.Translation((s * w / 2, 0, h / 2 - .02)) @ TR(rot=(0, 0, s * 90)) @ TR(rot=(a, 0, 0)) @ Matrix.Translation((0, 0, f / 2))); ob.append(k)
    if fill:
        for i in range(6): ob += book((R.uniform(-.25, .25) * w, R.uniform(-.2, .2) * d, -h * .5 + .2 + i * h * .11), (.13, .5, .7), BOOKS[i % 6], (R.uniform(-15, 15), 90 + R.uniform(-20, 20), R.uniform(0, 360)))
    move(ob, TR(loc, rot)); return ob
g.MATS["tape_brown"] = ("plain", (128, 98, 62), (100, 74, 44), {"rough": .35})
def CardboardStack():
    cbox((-.75, .15, .75), (1.9, 1.6, 1.5), (0, 0, 4), sag=.16); cbox((1.15, .2, .6), (1.6, 1.5, 1.2), (0, 0, -8), "card2", sag=.1)
    cbox((-.62, .2, 1.98), (1.6, 1.35, 1.1), (4, -5, -11), "card2", sag=.14)
    cbox((1.05, .2, 1.62), (1.3, 1.1, .9), (-2, 5, 14), "card", True, fill=True)
    cbox((.1, -1.25, .4), (1.2, 1.0, .8), (0, 0, 24), "card", True)
    a = panel((-1.55, -1.05, .05), (1.1, .035, 1.0), "card2", (-90, 0, 18), (5, 4), warp=.12, bevel=0)
    fin("CardboardStack", 3200, 1024, views=OPENV)

def hugline(ob, pts, w, mat, **k): return strap(pts, w, mat, on=ob, **k)
def DuffelBag():
    m = "canvas"
    b = sim(pillow_bm((0, 0, .85), (3.4, 1.5, 1.45), seg=.12, rnd=.62), frames=45, pressure=1.1, shrink=-.09, bend=.4, tris=1100, mat=m, shake=.05, gravity=1.3)
    top = max(v.co.z for v in b.data.vertices); w = max(v.co.y for v in b.data.vertices)
    hugline(b, [(-1.45 + i * .29, .03 * math.sin(i), top + .3) for i in range(11)], .2, "webbing", t=.03); hugline(b, [(-1.4 + i * .28, .03 * math.sin(i), top + .3) for i in range(11)], .05, "steel_dark", t=.04, lift=.03)
    B((1.32, .02, top - .1), (.2, .05, .1), "steel", (0, 20, 10))
    for x in (-.75, .72):                                                                  # straps run right round the bag
        hugline(b, [(x, 1.6 * math.sin(a), .8 + 1.6 * math.cos(a)) for a in (math.radians(20 + i * 22) for i in range(7))], .2, "webbing", t=.035)
        hugline(b, [(x, -1.6 * math.sin(a), .8 + 1.6 * math.cos(a)) for a in (math.radians(20 + i * 22) for i in range(7))], .2, "webbing", t=.035)
    for s, dy in ((-1, .05), (1, -.12)):                                                     # carry loops flop over the top
        z = top; pts = [(-.75, s * .52, z - .12), (-.72, s * .5, z + .12), (-.5, s * .38 + dy, z + .3), (-.1, s * .16 + dy, z + .27), (.25, s * .22 + dy, z + .3), (.55, s * .4 + dy, z + .27), (.7, s * .5, z + .1), (.72, s * .52, z - .12)]
        strap(pts, .16, "webbing", (0, s, .6), .04)
    # shoulder strap trailing on the floor
    strap([(-1.6, -.25, .95), (-1.85, -.45, .75), (-1.95, -.8, .25), (-1.7, -1.2, .04), (-1.0, -1.45, .03), (-.1, -1.35, .03), (.8, -1.55, .03), (1.5, -1.25, .04), (1.9, -.75, .28), (1.8, -.4, .75), (1.58, -.2, .95)], .17, "webbing", (0, -.35, 1), .035)
    pk = cushion((0, -w - .02, .62), (1.25, .22, .72), m, tris=150, pressure=1, seg=.12); hugline(pk, [(-.55 + i * .22, -w - .5, .86) for i in range(6)], .14, "webbing", t=.03)
    fin("DuffelBag", 2400, 1024, scale=.72, views=OPENV + [("top", (.1, -.6, 1), .8, None)])
def Backpack():
    m = "canvas_tan"
    def tp(x, y, z): k = 1 - .16 * max(0, z) ** 2; return x * k, y * (1 - .22 * max(0, z)), z
    b = sim(pillow_bm((0, 0, 1.15), (1.75, 1.0, 2.2), (4, 2, 0), .12, .42, tp), frames=30, pressure=1.4, shrink=-.1, tris=720, mat=m, shake=.05, bend=.5)
    y0 = min(v.co.y for v in b.data.vertices); top = max(v.co.z for v in b.data.vertices)
    pk = cushion((0, y0 + .0, .72), (1.3, .42, 1.0), m, tris=260, seg=.12, pressure=1.4, rnd=.35)
    for s in (-1, 1): cushion((s * .9, -.02, .62), (.36, .62, .9), "canvas", tris=170, seg=.1, pressure=1.3, rnd=.4)
    # lid folds over the front, two buckled straps
    lid = cushion((.02, -.1, top - .04), (1.85, 1.35, .34), m, (12, 2, 0), tris=300, seg=.12, pressure=1, rnd=.4)
    for x in (-.42, .42):
        yf = y0 - .3; strap([(x, -.45, top + .06), (x, y0 - .02, top - .22), (x, y0 - .06, top - .55), (x, y0 - .16, 1.35), (x, yf + .03, 1.0), (x, yf + .02, .7)], .15, "leather", (0, -1, .3), .035); frame((x, y0 - .23, 1.12), (.24, .2), .035, "brass", (-12, 0, 0), bevel=.006)
    ph = min(v.co.y for v in pk.data.vertices); g.cyl((0, y0 - .3, top - .3), .01, .01, "brass", 4, bevel=0) if False else None
    # bedroll on top
    r = .27; zc = top + .16; g.lathe((0, .02, zc), [(.05, -.98), (.2, -1.0), (r, -.95), (r * .98, -.5), (r * 1.03, 0), (r * .97, .5), (r, .95), (.2, 1.0), (.05, .98)], "blanket", 14, (0, 90, 2), smooth=60, jitter=.05)
    for x in (-.5, .5): strap([(x + .01 * i, .02 + (r + .02) * math.sin(a), zc + (r + .02) * math.cos(a)) for i, a in enumerate(2 * math.pi * k / 12 for k in range(13))], .1, "leather", (1, 0, 0), .03) if False else g.lathe((x, .02, zc), [(r + .0, -.06), (r + .045, -.05), (r + .045, .05), (r, .06)], "leather", 14, (0, 90, 0))
    for s in (-1, 1): strap([(s * .3, .3, top - .1), (s * .38, .62, top - .3), (s * .5, .78, 1.45), (s * .62, .78, .9), (s * .72, .58, .4), (s * .7, .42, .2)], .24, "webbing", (0, 1, 0), .07)
    handle((-.16, .42, top - .02), (.16, .42, top - .02), (0, .05, .2), .035, "webbing")
    fin("Backpack", 2600, 1024, scale=.72, views=FRONT)

def TrashCan():
    segs, H = 28, 2.7; bm = bmesh.new(); s = Vector((3, 9, 1))
    prof = [(.78, 0, 0), (.82, .05, 0), (.83, .18, 0), (.84, .22, 1), (.88, .8, 1), (.92, 1.4, 1), (.96, 2.0, 1), (.99, 2.4, 1), (1.0, 2.45, 0), (1.0, 2.62, 0), (1.05, 2.66, 0), (1.05, 2.72, 0), (.97, 2.72, 0), (.9, 2.4, 0), (.85, 2.0, 0), (.81, 1.4, 0), (.77, .8, 0), (.7, .12, 0)]
    rings = []
    for r, z, c in prof:
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs; rr = r - (.045 if (c and i % 2) else 0); p = Vector((rr * math.cos(a), rr * math.sin(a), z))
            for q, rad, dep in ((Vector((.7, -.7, 1.6)), .95, .3), (Vector((-.95, -.3, .9)), .7, .16)):
                d = (Vector((math.cos(a) * .94, math.sin(a) * .94, z)) - q).length / rad
                if d < 1: p -= Vector((math.cos(a), math.sin(a), .1)) * dep * (1 - d * d) ** 1.5
            if z > 2.4: p.x *= 1.04; p.y *= .95
            ring.append(bm.verts.new(p))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for i in range(segs): bm.faces.new((a[i], a[(i + 1) % segs], b[(i + 1) % segs], b[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); g._add(bm, "galv", (0, 0, 0), (0, 0, 0), "Z", 0, 40)
    for s in (-1, 1): B((s * 1.0, 0, 2.1), (.08, .7, .26), "galv"); g.tube([(s * 1.04, -.26, 2.12), (s * 1.17, -.24, 2.0), (s * 1.19, 0, 1.94), (s * 1.17, .24, 2.0), (s * 1.04, .26, 2.12)], .04, "steel", 6)
    # bag of rubbish swelling over the rim
    bag = cushion((.0, .0, 2.76), (1.45, 1.4, .95), "binbag", tris=420, seg=.11, shrink=-.08, pressure=.5, rnd=.6)
    top = max(v.co.z for v in bag.data.vertices); can((.42, -.5, top - .22), .15, .42, GOODS[0], (70, 20, 40), 10); g.lathe((-.35, .1, top - .3), [(.11, 0), (.12, .4), (.045, .6), (.045, .75), (0, .75)], "glass", 9, (25, 30, 0))
    strap([(.05 + .1 * i, .3 - .02 * i, top + .1) for i in range(6)], .42, "paper", on=bag, t=.015)
    can((1.15, -.9, .15), .15, .42, GOODS[2], (90, 0, 30), 10, .5); B((-.8, -1.1, .03), (.6, .5, .03), "paper", (0, 0, 40), bevel=0, cuts=3, jitter=.08)
    fin("TrashCan", 2600, 1024, views=OPENV)
g.MATS["keyred"] = ("plain", (116, 44, 36), (88, 32, 28), {"rough": .5}); HOOKS["binbag"] = creased; g.MATS["binbag"] = ("plain", (30, 30, 32), (20, 20, 22), {"rough": .38})
def TrashCanLid():
    ob = g.lathe((0, 0, 0), [(1.02, 0), (1.09, -.1), (1.12, -.1), (1.1, .02), (1.02, .06), (.8, .16), (.78, .2), (.5, .27), (.48, .31), (.0, .34)], "galv", 26, smooth=30)
    for v in ob.data.vertices: v.co += noise.noise_vector(v.co * .9) * .09; v.co.z -= .16 * max(0, 1 - (Vector((v.co.x - .45, v.co.y + .3)).length / .6) ** 2)
    # underside closed by the sheet itself being two-sided: inner skin
    g.lathe((0, 0, -.03), [(1.02, 0), (.8, .1), (.5, .2), (0, .26)], "galv", 26, smooth=30)
    handle((-.24, 0, .3), (.24, 0, .3), (0, 0, .2), .04, "steel")
    fin("TrashCanLid", 500, 512, attach={"parent": "TrashCan", "at": [0, 0, 2.75], "axis": "lift off"}, views=[("front", (.6, -1, .7), .9, None), ("back", (.6, -1, -.7), .9, None)], mud=0, floor=False)

def CashRegister():
    m, W, D = "metal_beige", 1.75, 1.75
    for s in (-1, 1): B((s * (W / 2 - .05), 0, .27), (.1, D, .5), m)
    B((0, D / 2 - .05, .27), (W - .1, .1, .5), m); B((0, 0, .05), (W, D, .09), m); B((0, 0, .54), (W + .06, D + .04, .1), m, bevel=.03)
    for x in (-.7, .7):
        for y in (-.7, .7): g.cyl((x, y, .01), .07, .05, "rubber", 8, bevel=0)
    # sloped keyboard housing and hood
    g.prism((0, 0, .58), [(-.72, 0), (.8, 0), (.8, 1.0), (.42, 1.02), (.3, .62), (-.72, .24)], W - .12, m, (0, 0, 90), bevel=.04)
    sl = math.degrees(math.atan2(.38, 1.02))
    P = lambda x, u: (x, -.72 + u * math.cos(math.radians(sl)), .58 + .24 + u * math.sin(math.radians(sl)))
    B(P(-.02, .53), (W - .3, 1.0, .03), "gunmetal", (sl, 0, 0), bevel=.005)
    for i in range(7):
        for j in range(5):
            if (i, j) in ((2, 1), (5, 3), (3, 4)): continue
            x, y, z = P(-.6 + i * .19 + (.06 if i > 4 else 0), .15 + j * .19); mt = "keyred" if i == 6 else ("plastic" if i > 4 else "liner")
            B((x, y - .015, z + .055), (.14, .14, .09), mt, (sl + R.uniform(-3, 3), 0, R.uniform(-3, 3)), bevel=0)
    B((0, .22, 1.34), (1.3, .05, .26), "glass", (-17, 0, 0), bevel=.01); frame((0, .205, 1.34), (1.42, .38), .06, "gunmetal", (-17, 0, 0), depth=.07, bevel=.01)
    B((.45, .62, 1.62), (.5, .36, .07), "gunmetal"); strap([(.45, .55, 1.62), (.45, .5, 1.82), (.45, .36, 1.92), (.45, .2, 1.86), (.46, .12, 1.7), (.47, .16, 1.56)], .3, "paper", (0, -1, .5), .01)
    g.lathe((-.55, .82, .9), [(.05, 0), (.05, .05), (.12, .07), (.12, .1), (0, .1)], "chrome", 8, (-90, 0, 0)); g.tube([(-.3, .86, .3), (-.3, 1.05, .12), (-.1, 1.15, .03), (.4, 1.2, .03)], .03, "rubber", 5)
    fin("CashRegister", 1900, 1024, views=[("front", (.6, -1, .75), .85, None), ("back", (-.8, 1, .6), .9, None), ("close", (.1, -1, .9), .5, None)], mud=0)
def CashRegisterDrawer():
    W, D = 1.5, 1.45
    panel((0, -.04, .19), (1.56, .08, .38), "metal_beige", n=(6, 2), dents=[(.4, .1, .35, .05)], warp=.01, bevel=.02); g.lathe((.5, -.08, .22), [(.06, 0), (.06, .03), (0, .03)], "chrome", 8, (90, 0, 0))
    B((0, D / 2, .04), (W, D, .05), "plastic", bevel=0)
    for s in (-1, 1): B((s * W / 2, D / 2, .16), (.05, D, .28), "plastic", bevel=0)
    B((0, D, .16), (W, .05, .28), "plastic", bevel=0); B((0, .55, .14), (W - .05, .04, .2), "plastic", bevel=0)
    for i in range(4): B((-.45 + i * .3, D / 2, .14), (.03, D - .05, .2), "plastic", bevel=0)
    for i in range(8): g.cyl((R.choice([-.6, -.3, 0, .3]) + R.uniform(-.06, .06), R.uniform(.12, .42), .085 + .008 * i), .05, .018, R.choice(["copper", "chrome"]), 7, (R.uniform(-12, 12), 0, 0), bevel=0)
    for i, x in enumerate((-.6, .3)): B((x, .98, .09 + .02 * i), (.22, .6, .03), "money", (R.uniform(-2, 5), 0, R.uniform(-8, 8)), bevel=0, cuts=2, jitter=.03)
    fin("CashRegisterDrawer", 700, 512, attach={"parent": "CashRegister", "at": [0, -.86, .1], "slide": [0, -1.1, 0]}, views=[("front", (.6, -1, .8), .9, None)], mud=0)
g.MATS["money"] = ("cloth", (112, 122, 94), (82, 92, 70), {})

def MedicineCabinet():
    """Origin = bottom centre of the back, wall at y=0"""
    W, H, D, m = 1.7, 2.1, .55, "enamel"
    for s in (-1, 1): B((s * (W / 2 - .03), -D / 2, H / 2), (.06, D, H), m, grain="Z", bevel=.015)
    for z in (.03, H - .03): B((0, -D / 2, z), (W - .02, D, .06), m, bevel=.015)
    B((0, -.03, H / 2), (W - .06, .05, H - .06), m); frame((0, -D + .02, H / 2), (W + .08, H + .08), .09, "chrome", depth=.06, bevel=.015)
    B((0, -.26, .72), (W - .1, .4, .03), "glass", bevel=0); B((.05, -.26, 1.3), (W - .14, .4, .03), "glass", (0, 5, 0), bevel=0)
    def bot(x, z, r, h, mt, cap="porcelain", rot=(0, 0, 0)): g.lathe((x, -.25, z), [(r, 0), (r, h * .75), (r * .7, h * .8)], mt, 10, rot, smooth=40); g.lathe((x, -.25, z), [(r * .8, h * .8), (r * .8, h), (0, h)], cap, 10, rot)
    bot(-.55, .74, .1, .36, "pillo"); bot(-.28, .74, .08, .3, "pillo"); bot(.45, .74, .12, .4, "bk_brown", "plastic"); bot(-.5, .06, .13, .5, "glass", "tin"); bot(.2, .17, .1, .4, "pillo", rot=(90, 0, 60)); carton((.52, -.28, .2), (.42, .24, .28), CARTONS[2], (0, 0, 10))
    g.lathe((-.35, -.25, 1.28), [(.12, 0), (.12, .24), (.05, .24), (.05, 0)], "gauze", 10); bot(.3, 1.34, .07, .3, "liner", "bk_blue")
    fin("MedicineCabinet", 1500, 1024, views=OPENV, mud=0)
g.MATS["pillo"] = ("plain", (160, 84, 30), (116, 54, 20), {"rough": .3})
g.MATS["mirror"] = ("plain", (118, 126, 126), (92, 100, 102), {"rough": .12})
def mirrorhook(n, ch, nt):
    """radial crack star, flaking silver at the edges"""
    p = n.attr("lco"); q = n.n("ShaderNodeVectorMath", {0: p, 1: (.25, 0, .3)}, operation="SUBTRACT"); s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(q, s.inputs[0])
    a = n.m("ARCTAN2", s.outputs[0], s.outputs[2]); r = n.n("ShaderNodeVectorMath", {0: q}, out="Value", operation="LENGTH")
    w = n.m("MULTIPLY_ADD", n.noise(p, 1.2, 1), .5, a); fr = n.m("ABSOLUTE", n.m("SUBTRACT", n.m("FRACT", n.m("MULTIPLY", w, 1.75)), .5)); ray = n.rng(n.m("MULTIPLY", fr, r), .002, .007, 1, 0)
    ringc = n.rng(n.m("ABSOLUTE", n.m("SUBTRACT", n.m("FRACT", n.m("MULTIPLY", n.m("MULTIPLY_ADD", n.noise(p, 3, 1), .25, r), 3.3)), .5)), .01, .025, 1, 0); ringc = n.m("MULTIPLY", ringc, n.rng(r, .5, .6, 1, 0))
    m = n.m("MAXIMUM", ray, ringc); c = n.mix(m, ch["color"], (24, 26, 26)); fl = n.rng(n.noise(n.attr("gco"), 2.5, 7, .7), .55, .6)
    ch["color"] = n.mix(n.m("MULTIPLY", fl, .7), c, (58, 50, 40)); ch["roughness"] = n.m("MAXIMUM", ch["roughness"], n.m("MULTIPLY", fl, .8)); bump_add(n, nt, m, -1.0)
HOOKS["mirror"] = mirrorhook
def MedicineCabinetDoor():
    W, H = 1.72, 2.12
    B((W / 2, -.05, H / 2), (W - .06, .05, H - .06), "enamel", grain="Z"); B((W / 2, -.085, H / 2), (W - .16, .03, H - .16), "mirror", bevel=.008, grain="Z")
    frame((W / 2, -.07, H / 2), (W, H), .09, "chrome", depth=.09, bevel=.02); g.lathe((W - .06, -.11, H * .45), [(.03, 0), (.05, .05), (.05, .08), (0, .09)], "chrome", 8, (90, 0, 0))
    for z in (.4, H - .4): g.cyl((0, -.03, z), .03, .22, "steel", 6, bevel=0)
    fin("MedicineCabinetDoor", 300, 512, attach={"parent": "MedicineCabinet", "at": [-.86, -.56, -.01], "axis": "Z", "open_deg": -115}, views=FRONT[:2], mud=0)

run_main(globals())
