import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
FV = [("front", (.6, -1, .5), .85, None), ("back", (-.8, 1, .5), .9, None), ("close", (.3, -1, .55), .5, None)]
def feet(xs, ys, h, mat="varnish_dk", r=.17):
    for x in xs:
        for y in ys: g.lathe((x, y, 0), [(r * .6, 0), (r, h * .7), (r, h)], mat, 8)

def Sofa():
    f = "sofa"
    base = g.box((0, .1, .85), (6.6, 2.7, .55), f, bevel=.08); g.box((0, -1.28, .52), (6.3, .12, .3), "varnish_dk"); feet((-3.05, 3.05), (-1.15, 1.3), .7)
    back = cushion((0, 1.35, 2.0), (6.7, .95, 2.4), f, (-9, 0, 0), 420, colliders=[base], pressure=2, seg=.26, rnd=.36)
    arms = [cushion((s * 3.35, .05, 1.5), (.9, 3.0, 1.85), f, (0, s * 3, 0), 300, pressure=2, seg=.24, rnd=.34) for s in (-1, 1)]
    a = cushion((-1.5, -.2, 1.5), (3.0, 2.75, .75), f, (0, 0, 1), 420, colliders=[base], gravity=1, pressure=1.6)
    b = cushion((1.42, -.38, 1.55), (3.0, 2.75, .75), f, (3, 4, -5), 420, colliders=[base], gravity=1, pressure=1.4)
    cushion((-1.45, .75, 2.55), (2.9, .75, 1.9), f, (-16, 0, 0), 360, pressure=1.6)
    paint(b, [((1.6, -1.1, 1.9), .8)]); tuft((1.6, -1.0, 1.92), .2, n=3, flat=.5, on=b)
    paint(arms[1], [((3.4, -1.3, 2.0), .75)]); tuft((3.35, -1.35, 2.15), .16, n=2, on=arms[1])
    paint(back, [((1.9, .8, 2.7), .7)]); tuft((1.9, .9, 2.6), .16, n=2, on=back)
    fin("Sofa", 3500, 1024, views=FV)

def Armchair():
    f = "chairfab"
    base = g.box((0, .1, .95), (2.5, 2.4, .4), f, bevel=.07); g.box((0, -1.12, .72), (2.6, .12, .28), "varnish")
    for s in (-1, 1):                                                          # show-wood arms, padded rest
        g.tube([(s * 1.38, -1.12, 0), (s * 1.38, -1.18, .8), (s * 1.4, -1.22, 1.6), (s * 1.42, -1.1, 1.92)], .1, "varnish", 7); g.tube([(s * 1.38, 1.35, 0), (s * 1.38, 1.15, .9), (s * 1.36, 1.3, 2.1), (s * 1.3, 1.62, 3.3)], .1, "varnish", 7)
        g.plank((s * 1.42, -.05, 1.95), (.3, 2.6, .13), "varnish", (3, 0, 0), .02, .03); g.box((s * 1.38, .05, .85), (.1, 2.3, .26), "varnish")
        cushion((s * 1.42, -.1, 2.07), (.36, 1.6, .2), f, (3, 0, 0), 130, seg=.13, pressure=1.5)
    back = cushion((0, 1.2, 2.45), (2.45, .6, 2.5), f, (-14, 0, 0), 480, seg=.18, pressure=2, rnd=.4)
    seat = cushion((.04, -.08, 1.42), (2.5, 2.4, .62), f, (0, 0, -3), 520, colliders=[base], gravity=1, pressure=1.4, seg=.17, rnd=.33)
    paint(seat, [((.45, -.9, 1.75), .68)]); tuft((.45, -.85, 1.75), .17, n=3, flat=.5, on=seat); paint(back, [((-.5, .75, 3.3), .55)]); tuft((-.5, .95, 3.35), .12, n=2, on=back)
    strap([(.9, -1.0, 1.05), (.95, -1.25, .9), (.95, -1.27, .5), (.9, -1.35, .1), (.8, -1.6, .03)], .14, "webbing", (0, -1, .3), .02)
    fin("Armchair", 2600, 1024, views=FV)

def BedFrame():
    m = "steel_dark"; L, W = 6.7, 3.4
    for y, h, k in ((-L / 2, 2.3, 5), (L / 2, 3.6, 7)):
        rz = 0; xs = W / 2
        g.tube([(-xs, y, 0), (-xs, y, h - .5), (-xs + .15, y, h - .15), (-xs + .5, y, h), (0, y + .04, h + .03), (xs - .5, y, h), (xs - .15, y, h - .15), (xs, y, h - .5), (xs, y, 0)], .075, m, 7)
        g.tube([(-xs, y, 1.0), (xs, y, 1.0)], .055, m, 6)
        for i in range(k):
            x = -xs + W * (i + 1) / (k + 1)
            if y < 0 and i == 1: g.tube([(x, y, 1.0), (x + .1, y - .25, 1.45), (x + .4, y - .3, 1.8)], .035, m, 5); continue      # sprung bar
            g.tube([(x, y, 1.0), (x, y, h - .02)], .035, m, 5)
        for s in (-1, 1): g.lathe((s * xs, y, 0), [(.1, 0), (.1, .12)], "rubber", 7); g.lathe((s * xs, y, 1.0), [(.0, -.12), (.11, -.06), (.11, .06), (0, .12)], m, 7)
    for s in (-1, 1): g.box((s * (W / 2 - .02), 0, 1.0), (.1, L, .2), m)
    for i in range(8): g.box((0, -L / 2 + .5 + i * .81, 1.0), (W - .1, .32, .06), "wood", (0, 0, R.uniform(-2, 2)), bevel=0)
    bed = g.box((0, 0, 1.0), (W - .1, L - .1, .12), m, bevel=0)
    mt = cushion((.06, -.02, 1.45), (W - .1, L - .15, .72), "ticking", (0, 0, .8), 900, colliders=[bed], gravity=1.6, pressure=1.1, shrink=-.045, seg=.21, rnd=.14, bend=1)
    paint(mt, [((.9, -1.7, 1.85), .7)]); tuft((.9, -1.65, 1.8), .17, n=3, flat=.45, on=mt)
    pil = cushion((-.35, 2.55, 2.15), (2.0, 1.25, .55), "ticking", (6, 0, 12), 330, colliders=[mt], gravity=1, pressure=.9, seg=.13, rnd=.3)
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=44, y_segments=38, size=.5)
    for v in bm.verts: v.co = Matrix.Rotation(.5, 3, "Z") @ Vector((v.co.x * 4.2, v.co.y * 3.6, 0)) + Vector((-.75, -1.3, 2.35 + .25 * noise.noise(Vector((v.co.x * 5, v.co.y * 5, 0)))))
    sim(bm, [mt, bed], 55, tris=850, thick=.05, mat="blanket", shake=.1, bend=.15, self_col=True, shrink=-.06)
    pieces_fix(bed); fin("BedFrame", 3500, 1024, views=FV)
def pieces_fix(o): g.pieces.remove(o); bpy.data.objects.remove(o)

def TableWood():
    """Kitchen table with one leg snapped: it rests on two legs and the stump"""
    m = "varnish"; a, b, H = 4.9, 2.9, 2.55; X, Y = a / 2 - .3, b / 2 - .3
    def f():
        for i in range(5): g.plank((R.uniform(-.03, .03), -b / 2 + .29 + i * .58, H - .07), (a, .57, .14), m, (R.uniform(-.8, .8), 0, 0), .015, .03)
        for s in (-1, 1): g.box((0, s * Y, H - .34), (a - .7, .09, .42), "varnish_dk"); g.box((s * X, 0, H - .34), (.09, b - .7, .42), "varnish_dk")
        for sx in (-1, 1):
            for sy in (-1, 1):
                if (sx, sy) == (1, -1): g.lathe((X, -Y, .78), [(.02, -.2), (.08, -.04), (.13, .1), (.14, .75), (.17, .9), (.17, H - .92)], m, 8, jitter=.04)
                else: g.lathe((sx * X, sy * Y, 0), [(.09, 0), (.1, .12), (.14, 1.3), (.12, 1.42), (.17, 1.55), (.17, H - .14)], m, 9)
    ob = group(f); ax = Vector((X, Y, 0)).normalized(); ang = 0
    corner = lambda: low([o for o in ob])
    # tip about the diagonal through the two sound legs until the stump touches
    d = Vector((X, -Y, 0)); d -= ax * d.dot(ax); ang = math.atan2(.58, d.length); M = Matrix.Rotation(-ang, 4, ax)
    if (M @ Vector((X, -Y, 0))).z > 0: M = Matrix.Rotation(ang, 4, ax)
    move(ob, M); move(ob, Matrix.Translation((0, 0, -low(ob))))
    g.lathe((2.0, -1.9, .115), [(.03, -.65), (.1, -.5), (.13, .0), (.1, .75), (.09, .85)], m, 9, (90, 0, 62), jitter=.03)
    g.plank((.6, -1.75, .05), (1.1, .16, .06), m, (0, 0, 20), .02, .2, 0); g.plank((1.5, -1.3, .04), (.7, .1, .05), m, (0, 0, -40), .02, .2, 0)
    fin("TableWood", 1300, 1024, views=FV)

def chair(skip=(), backbroken=False):
    m = "varnish"; H = 1.55
    g.prism((0, 0, H), [(-.72, -.7), (.72, -.7), (.68, .05), (.62, .7), (-.62, .7), (-.68, .05)], .12, m, (90, 0, 0), bevel=.035)
    for i, (x, y) in enumerate(((-.6, -.58), (.6, -.58))):
        if i in skip: g.lathe((x * 1.0, y * 1.0, H - .06), [(.075, 0), (.08, -.25), (.02, -.45)][::-1], m, 7, jitter=.03); continue
        g.lathe((x * 1.1, y * 1.1, 0), [(.05, 0), (.075, .5), (.09, .9), (.07, 1.0), (.085, H - .05)], m, 7, (4 if y < 0 else -4, 4 if x > 0 else -4, 0)) if False else g.tube([(x * 1.12, y * 1.15, 0), (x * 1.06, y * 1.07, .7), (x, y, H)], .078, m, 7)
    for x in (-.58, .58): g.tube([(x * 1.08, .86, 0), (x * 1.03, .7, .8), (x, .62, H), (x * 1.0, .72, 2.4), (x * 1.02, .92, 3.35)], .082, m, 7)
    if 1 not in skip: g.tube([(-.63, -.6, .62), (.63, -.6, .62)], .045, m, 6); g.tube([(.63, -.6, .5), (.6, .76, .5)], .045, m, 6)
    else: g.tube([(-.63, -.6, .62), (.1, -.6, .6), (.16, -.6, .64)], .045, m, 6)
    g.tube([(-.63, -.6, .5), (-.6, .76, .5)], .045, m, 6); g.tube([(-.6, .75, .75), (.6, .75, .75)], .045, m, 6)
    for z, y, n in ((3.1, .86, 0), (2.55, .77, 1), (2.05, .69, 2)):
        if backbroken and n == 1: g.plank((-.32, y, z), (.6, .07, .24), m, (12, 10, 0), .01, .15); continue
        g.loft([[(x, y + .1 * (1 - (x / .6) ** 2) + d, z + h) for d, h in ((-.035, -.15 + .02 * n), (.035, -.15 + .02 * n), (.05, .15 - .02 * n + .04 * (1 - (x / .6) ** 2)), (-.02, .15 - .02 * n + .04 * (1 - (x / .6) ** 2)))] for x in (-.6, -.3, 0, .3, .6)], m, smooth=50)
def ChairWood():
    chair(); fin("ChairWood", 900, 512, views=FV)
def ChairBroken():
    ob = group(chair, (1,), True); move(ob, TR(rot=(14, 82, 22))); move(ob, Matrix.Translation((0, 0, -low(ob)))); 
    g.tube([(1.25, -.95, .085), (.65, -1.1, .08), (.1, -1.32, .1)], .078, "varnish", 7); g.plank((-.55, -1.05, .06), (.62, .24, .07), "varnish", (0, 0, 35), .01, .15)
    c = [o.matrix_world @ Vector(b) for o in g.pieces for b in o.bound_box]; mid = Matrix.Translation((-(min(p.x for p in c) + max(p.x for p in c)) / 2, -(min(p.y for p in c) + max(p.y for p in c)) / 2, 0)); move(g.pieces, mid)
    fin("ChairBroken", 1000, 512, views=FV)

def Bookshelf():
    m, W, D, H = "varnish_dk", 3.6, 1.05, 6.2
    for s in (-1, 1): g.plank((s * (W / 2 - .06), 0, H / 2), (.12, D, H), m, (0, 0, 0), .01, .01)
    for i in range(3): g.plank((-W / 2 + .6 + i * 1.2, D / 2 - .03, H / 2 + (.0 if i != 1 else -.05)), (1.19, .05, H - .15), "varnish", (0, 0 if i != 1 else 1.0, 0), .012, .03, 0)
    g.plank((0, -.02, H - .05), (W + .16, D + .08, .13), m, (0, 0, 0), .01, .02); g.box((0, -D / 2 + .1, .15), (W - .2, .08, .3), m)
    zs = [.35, 1.5, 2.65, 3.8, 4.95]
    for z in (zs[0], zs[1], zs[3], zs[4]): g.plank((0, -.02, z), (W - .2, D - .1, .1), m, (0, R.uniform(-.5, .5), 0), .02, .0)
    g.plank((.12, -.1, 2.08), (W - .45, D - .14, .1), m, (6, 17.5, 0), .02, .02)                      # one shelf has dropped at one end
    def row(x, x1, z, lean=0):
        while x < x1:
            t, h, d = R.uniform(.1, .22), R.uniform(.62, .92), R.uniform(.5, .68); a = R.uniform(0, 2)
            if lean and x > x1 - .5: a = -R.uniform(12, 24); x += .16
            book((x + t / 2, -.08 + R.uniform(-.06, .04), z + .05 + h / 2 + (.03 if a < -5 else 0)), (t, d, h), R.choice(BOOKS), (0, a, R.uniform(-3, 3))); x += t + .015
    row(-1.65, -.5, zs[4], 1); row(.2, .85, zs[3], 1); row(-1.6, -.95, zs[1], 1)
    for i in range(3): book((1.1, -.05, zs[4] + .13 + i * .15), (.13, .6, .85), BOOKS[i], (0, 90, 80 + R.uniform(-20, 20)))
    for i in range(3): book((1.05, -.1, zs[0] + .13 + i * .15), (.13, .6, .85), BOOKS[i + 2], (0, 90, 90 + R.uniform(-25, 25)))
    B((-.7, 0, zs[3] + .3), (.7, .5, .5), "card2", (0, 0, 12), bevel=.01)
    for i, (x, y, z) in enumerate(((-1.2, -1.05, 0), (-.5, -.95, 0), (.3, -1.25, 0), (1.1, -1.0, 0), (1.5, -1.5, 0), (-.9, -1.15, .16), (.5, -1.05, .16), (-.2, -1.7, 0))):
        book((x, y, z + .09), (.15, .6, .85), BOOKS[(i * 5 + 1) % 6], (0, 90, R.uniform(0, 360)))
    for i in range(3): B((-1.4 + i * 1.3, -1.75 + .2 * i, .02 + .01 * i), (.55, .72, .02), "paper", (0, 0, R.uniform(0, 180)), bevel=0, cuts=2, jitter=.04)
    fin("Bookshelf", 3000, 1024, views=FV)

def Desk():
    m, W, D, H = "varnish", 4.6, 2.2, 2.55
    for i in range(3): g.plank((0, -D / 2 + .37 + i * .735, H - .06), (W + .1, .73, .14), m, (0, 0, 0), .012, .02)
    def ped(x, w, n):
        for s in (-1, 1): g.box((x + s * (w / 2 - .04), .05, H / 2 + .02), (.08, D - .2, H - .3), m, grain="Z")
        g.box((x, D / 2 - .09, H / 2 + .02), (w - .1, .06, H - .3), m); g.box((x, .05, .22), (w - .1, D - .25, .08), m); g.box((x, .0, .1), (w - .1, D - .4, .2), "varnish_dk")
        h = (H - .5) / n
        for i in range(n):
            z = .28 + h * (i + .5); out = (.75, 3, 5) if i == 1 else ((None if i == 0 else (0, 0, 0)))
            if out is None: continue
            def dr():
                g.plank((0, 0, 0), (w - .2, .1, h - .05), m, (0, 0, 0), .006, .005); handle((-.18, -.05, 0), (.18, -.05, 0), (0, -.1, 0), .03, "brass", 5)
                if i == 1:
                    for s in (-1, 1): g.box((s * (w / 2 - .15), .7, -.03), (.05, 1.35, h - .15), "wood", bevel=0)
                    g.box((0, .7, -h / 2 + .09), (w - .3, 1.35, .04), "wood", bevel=0); g.box((0, 1.36, -.03), (w - .3, .05, h - .15), "wood", bevel=0)
                    for k in range(3): B((R.uniform(-.1, .1), .5 + .15 * k, -h / 2 + .13 + k * .02), (.6, .8, .02), "paper", (0, 0, R.uniform(-20, 20)), bevel=0)
            move(group(dr), TR((x, -D / 2 + .14 - out[0], z), (out[1], 0, out[2])))
    ped(-1.6, 1.3, 3)
    for y in (-.9, .9): g.box((2.15, y, (H - .1) / 2), (.16, .16, H - .1), m, grain="Z")
    g.box((.65, .95, 1.85), (3.0, .07, 1.1), m); g.box((2.15, 0, 2.2), (.09, 1.7, .35), m); g.box((.6, -.92, 2.28), (3.05, .08, .28), "varnish_dk")
    for i in range(6): B((R.uniform(-.6, 1.6), R.uniform(-.7, .5), H + .02 + i * .008), (.62, .85, .008), "paper", (0, 0, R.uniform(0, 180)), bevel=0)
    # overturned goose-neck lamp, mug, books
    for i in range(3): book((-1.7, .35, H + .1 + i * .16), (.14, .62, .85), BOOKS[i + 1], (0, 90, R.uniform(-20, 20) + 90))
    g.lathe((1.6, .5, H + .01), [(.16, 0), (.17, .03), (.17, .36), (.145, .36), (.14, .06)], "porcelain", 10); g.tube([(1.76, .5, H + .3), (1.88, .5, H + .28), (1.88, .5, H + .13), (1.76, .5, H + .09)], .022, "porcelain", 5)
    g.lathe((-.95, -.45, H + .24), [(.3, 0), (.3, .05), (.08, .1)], "metal_army", 12, (0, 78, 20)); g.tube([(-.88, -.42, H + .26), (-.5, -.28, H + .32), (-.1, -.2, H + .42), (.2, -.15, H + .3)], .03, "chrome", 6)
    g.lathe((.18, -.15, H + .32), [(.09, 0), (.13, .12), (.32, .42), (.29, .42), (.1, .1)], "metal_army", 12, (0, 118, 12))
    fin("Desk", 2600, 1024, views=FV)

g.MATS["screen"] = ("plain", (44, 52, 50), (28, 34, 34), {"rough": .2})
def screenhook(n, ch, nt):
    p = n.attr("lco"); q = n.n("ShaderNodeVectorMath", {0: p, 1: (.2, 0, .12)}, operation="SUBTRACT"); s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(q, s.inputs[0])
    a = n.m("ARCTAN2", s.outputs[0], s.outputs[2]); r = n.n("ShaderNodeVectorMath", {0: q}, out="Value", operation="LENGTH")
    w = n.m("MULTIPLY_ADD", n.noise(p, 1.5, 1), .5, a); fr = n.m("ABSOLUTE", n.m("SUBTRACT", n.m("FRACT", n.m("MULTIPLY", w, 1.75)), .5)); ray = n.m("MULTIPLY", n.rng(n.m("MULTIPLY", fr, r), .002, .008, 1, 0), n.rng(r, .5, .75, 1, 0))
    hole = n.rng(n.m("MULTIPLY_ADD", n.noise(p, 7, 3), .22, r), .22, .235, 1, 0); c = n.mix(n.m("MULTIPLY", ray, .75), ch["color"], (150, 156, 150)); c = n.mix(n.m("MULTIPLY", n.rng(n.noise(p, 2.4, 6), .4, .7), .35), c, (104, 96, 78))
    ch["color"] = n.mix(hole, c, (9, 9, 9)); ch["roughness"] = n.m("MAXIMUM", ch["roughness"], hole); bump_add(n, nt, hole, -4)
HOOKS["screen"] = screenhook
def CRTTelevision():
    W, H, D = 2.3, 1.75, 1.0; w = "varnish"
    for z in (.18, .18 + H): B((0, 0, z), (W + .08, D, .1), w, bevel=.025)
    for s in (-1, 1): B((s * W / 2, 0, .18 + H / 2), (.1, D, H), w, grain="Z", bevel=.025)
    for x in (-.85, .85):
        for y in (-.35, .35): g.lathe((x, y, 0), [(.05, 0), (.09, .14)], "plastic", 8)
    g.loft([[(sx * a, y, .18 + H / 2 + sz * b) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, a, b in ((.44, 1.12, .84), (.55, 1.05, .8), (.95, .62, .5), (1.2, .52, .42), (1.22, .4, .3))], "plastic", bevel=.03)
    for i in range(5): B((0, .72 + .03 * i, 1.72 - i * .035), (.9, .03, .06), "gunmetal", bevel=0)
    B((0, -.1, .18 + H / 2), (W - .06, .7, H - .06), "plastic", bevel=0)                                 # chassis behind the bezel
    cx, cz, a, b = -.33, .18 + H / 2, .72, .68; fr = []
    def loop(a, b, y, r): return [(cx + sx * (a - r) + r * math.cos(t + k * math.pi / 6), y, cz + sz * (b - r) + r * math.sin(t + k * math.pi / 6)) for sx, sz, t in ((1, 1, 0), (-1, 1, math.pi / 2), (-1, -1, math.pi), (1, -1, math.pi * 1.5)) for k in range(4)]
    v = loop(a + .08, b + .08, -.44, .16) + loop(a + .06, b + .06, -.52, .16) + loop(a, b, -.52, .16) + loop(a - .04, b - .04, -.42, .14); n = 16
    g.mesh(v, [(i * n + k, i * n + (k + 1) % n, ((i + 1) % 4) * n + (k + 1) % n, ((i + 1) % 4) * n + k) for i in range(4) for k in range(n)], "liner", bevel=0, smooth=50)
    bm = bmesh.new(); N = 8; vs = {}
    for i in range(N + 1):
        for j in range(N + 1):
            x, z = (i / N - .5) * 2, (j / N - .5) * 2; k = 1 - .05 * x * x * z * z; vs[i, j] = bm.verts.new((x * a * k, .1 * (x * x + z * z) * .5 - .0, z * b * k))
    for i in range(N):
        for j in range(N): bm.faces.new((vs[i, j], vs[i + 1, j], vs[i + 1, j + 1], vs[i, j + 1]))
    r0 = [vs[i, 0] for i in range(N)] + [vs[N, j] for j in range(N)] + [vs[i, N] for i in range(N, 0, -1)] + [vs[0, j] for j in range(N, 0, -1)]; bk = [bm.verts.new((q.co.x, .16, q.co.z)) for q in r0]
    for i in range(len(r0)): bm.faces.new((r0[i], r0[(i + 1) % len(r0)], bk[(i + 1) % len(r0)], bk[i]))
    bm.faces.new(bk); g._add(bm, "screen", (cx, -.53, cz), (0, 0, 0), "X", 0, 60)
    B((.78, -.47, cz), (.52, .06, 1.5), "chrome", grain="Z", bevel=.01)
    for z in (1.5, 1.08): g.lathe((.78, -.5, z), [(.16, 0), (.16, .05), (.12, .06), (.11, .16), (0, .17)], "plastic", 12, (90, 0, 0)); B((.78, -.68, z), (.03, .03, .2), "chrome", (0, 30 * z, 0), bevel=0)
    for i in range(6): B((.78, -.51, .82 - i * .07), (.42, .03, .035), "gunmetal", bevel=0)
    g.lathe((.1, .1, .18 + H + .05), [(.22, 0), (.2, .07), (.06, .12), (0, .13)], "plastic", 10); g.tube([(.05, .1, 2.05), (-.45, .2, 3.1)], .018, "chrome", 5); g.tube([(.15, .1, 2.05), (.5, .05, 2.6), (.95, -.1, 2.75)], .018, "chrome", 5)
    g.tube([(.3, 1.2, .5), (.3, 1.4, .2), (.1, 1.45, .035), (-.6, 1.35, .035), (-1.0, 1.1, .035)], .03, "rubber", 5)
    fin("CRTTelevision", 1700, 1024, views=FV, mud=.1)

def Stove():
    m, W, D, H = "enamel", 2.6, 2.1, 3.0
    for s in (-1, 1): panel((s * (W / 2 - .04), .02, H / 2 + .05), (D - .06, .08, H - .15), m, (0, 0, s * 90), (4, 6), [(.1, .3, .8, .1)], .012, bevel=.015)
    B((0, D / 2 - .05, H / 2), (W - .1, .08, H - .1), "steel_dark"); B((0, 0, .18), (W - .1, D - .15, .1), "steel_dark"); B((0, .08, .06), (W - .3, D - .4, .14), "steel_dark")
    B((0, 0, H), (W + .06, D + .06, .12), m, bevel=.03); B((0, -D / 2 + .05, 2.62), (W, .12, .66), m, bevel=.03)
    B((0, 0, .88), (W - .12, D - .2, .07), "bake"); B((0, 0, 2.3), (W - .12, D - .2, .07), "bake"); B((0, .86, 1.6), (W - .12, .06, 1.45), "bake")
    for s in (-1, 1): B((s * (W / 2 - .24), 0, 1.6), (.06, D - .2, 1.45), "bake")
    for z, rx in ((1.35, 0), (1.85, 9)): move(group(lambda: [g.tube([(-1.04, -.8, 0), (1.04, -.8, 0), (1.04, .7, 0), (-1.04, .7, 0)], .025, "chrome", 5, True)] + [g.tube([(-1.04 + i * .26, -.8, 0), (-1.04 + i * .26, .7, 0)], .014, "chrome", 4) for i in range(1, 8)]), TR((0, 0, z), (rx, 0, 1)))
    panel((0, -D / 2 - .0, .5), (W - .04, .14, .58), m, n=(6, 2), dents=[(-.4, 0, .6, .07)], warp=.01, bevel=.03); handle((-.4, -D / 2 - .06, .62), (.4, -D / 2 - .06, .62), (0, -.1, 0), .03, "chrome")
    # four electric rings, one torn out
    for i, (x, y, r) in enumerate(((-.68, -.52, .42), (.68, -.52, .33), (-.68, .45, .33), (.68, .45, .42))):
        g.lathe((x, y, H + .05), [(r + .06, 0), (r + .07, .03), (r + .02, .035), (r * .4, .015), (0, .012)], "chrome", 16)
        if i == 1: continue
        n = 30; t = 2.6; move([g.tube([((.07 + (r - .07) * k / n) * math.cos(k / n * t * 2 * math.pi), (.07 + (r - .07) * k / n) * math.sin(k / n * t * 2 * math.pi), 0) for k in range(n + 1)], .032, "steel_dark", 4)], TR((x, y, H + .11), (4 if i == 2 else 0, 3 if i == 2 else 0, i * 50)))
    B((0, D / 2 - .1, H + .5), (W, .2, .95), m, bevel=.05); B((0, D / 2 - .21, H + .58), (.7, .04, .34), "screen" if False else "glass", bevel=.01)
    for i, x in enumerate((-1.02, -.6, .6, 1.02)):
        if i == 2: g.cyl((x, D / 2 - .22, H + .58), .04, .08, "steel", 6, (90, 0, 0), bevel=0); continue
        g.lathe((x, D / 2 - .19, H + .58), [(.15, 0), (.15, .03), (.11, .05), (.1, .14), (0, .15)], "plastic", 12, (90, 0, 0)); B((x, D / 2 - .345, H + .58), (.03, .02, .16), "liner", (0, 35 * i, 0), bevel=0)
    # saucepan left on the ring
    g.lathe((-.68, -.52, H + .145), [(.3, 0), (.34, .04), (.35, .42), (.37, .43), (.33, .43), (.31, .06)], "galv", 16, smooth=45); g.tube([(-.98, -.66, H + .5), (-1.3, -.84, H + .58), (-1.62, -1.0, H + .56)], .04, "plastic", 6)
    fin("Stove", 3200, 1024, views=FV + [("side", (.2, -1, .15), .7, (0, 0, 1.8))])
def StoveDoor():
    """Hinge on the bottom edge; closed = upright"""
    W, H = 2.52, 1.42
    panel((0, -.08, H / 2), (W, .15, H), "enamel", n=(8, 5), dents=[(.7, .1, .55, .08)], warp=.012, bevel=.035); B((0, .02, H / 2), (W - .3, .1, H - .25), "bake")
    frame((-.05, -.17, .68), (1.55, .72), .07, "chrome", depth=.05, bevel=.012); B((-.05, -.158, .68), (1.44, .03, .62), "screen", bevel=0)
    handle((-.95, -.15, 1.27), (.95, -.15, 1.27), (0, -.17, 0), .045, "chrome", 7)
    fin("StoveDoor", 600, 512, attach={"parent": "Stove", "at": [0, -1.02, .82], "axis": "X", "open_deg": 88}, views=FV[:2], mud=.2)

def ell(a, b, z, y=0, n=18, p=2.0, front=1.0):
    r = []
    for i in range(n):
        t = 2 * math.pi * i / n; c, s = math.cos(t), math.sin(t); yy = math.copysign(abs(s) ** (2 / p), s) * b
        r.append((math.copysign(abs(c) ** (2 / p), c) * a, y + (yy * front if yy < 0 else yy), z))
    return r
def Toilet():
    m = "porcelain"
    g.loft([ell(.44, .62, 0, .1), ell(.42, .6, .12, .1), ell(.33, .5, .35, .12), ell(.36, .55, .7, .05), ell(.55, .8, 1.05, -.15), ell(.62, .95, 1.25, -.25), ell(.63, .97, 1.33, -.25), ell(.5, .8, 1.33, -.28), ell(.44, .7, 1.1, -.25), ell(.25, .4, .85, -.15), ell(.12, .15, .7, 0)], m, smooth=50)
    B((0, .72, 1.12), (.85, .8, .4), m, bevel=.08); g.loft([ell(.42, .66, .86, -.24, 14), ell(.40, .64, .87, -.24, 14)], "sludge")
    # seat ring and cracked-open lid
    a, b = ell(.64, .98, 1.35, -.26), ell(.4, .62, 1.35, -.3); up = lambda l, h: [(x, y, z + h) for x, y, z in l]; n = 18
    v = a + up(a, .07) + up(b, .07) + b; ob = [g.mesh(v, [(i * n + k, i * n + (k + 1) % n, ((i + 1) % 4) * n + (k + 1) % n, ((i + 1) % 4) * n + k) for i in range(4) for k in range(n)], "liner", bevel=0, smooth=50)]; move(ob, TR((.05, 0, 0), (0, 0, 5)))
    lid = [g.loft([ell(.62, .96, 0, -.96, 16), ell(.64, .98, .03, -.96, 16), ell(.6, .94, .07, -.96, 16)], "liner", smooth=40)]; move(lid, TR((.02, .5, 1.38), (-86, 3, 2)))
    for x in (-.25, .25): g.cyl((x, .64, 1.42), .05, .2, "chrome", 7, (0, 90, 0), bevel=0)
    t = [ell(.8, .32, z, 1.0, 20, 5) for z in (0, 0)]
    g.loft([ell(.74, .3, 1.28, .98, 20, 5), ell(.8, .34, 1.4, .98, 20, 5), ell(.84, .36, 2.5, .98, 20, 5), ell(.76, .29, 2.5, .98, 20, 5), ell(.72, .27, 1.6, .98, 20, 5)], m, smooth=45)
    ld = [g.loft([ell(.88, .39, 0, 0, 20, 5), ell(.9, .41, .05, 0, 20, 5), ell(.88, .39, .13, 0, 20, 5), ell(.8, .33, .16, 0, 20, 5)], m, smooth=45)]; move(ld, TR((.1, .92, 2.53), (0, 0, -9)))
    g.cyl((-.55, .6, 2.25), .06, .06, "chrome", 8, (90, 0, 0)); g.tube([(-.55, .56, 2.25), (-.4, .54, 2.24), (-.22, .54, 2.2)], .035, "chrome", 6)
    g.tube([(-.6, 1.05, 1.35), (-.62, 1.08, .8), (-.75, 1.2, .5), (-.78, 1.33, .45)], .03, "chrome", 6)
    # grime and a roll left on the cistern
    fin("Toilet", 1900, 1024, views=FV + [("top", (.2, -.6, 1), .6, None)])
g.MATS["sludge"] = ("plain", (58, 48, 28), (34, 28, 16), {"rough": .12})
def ceramic(n, ch, nt):
    """limescale and rust runs over chipped enamel"""
    v = n.attr("gco"); geo = nt.nodes["Geometry"].outputs["Position"]
    run = n.noise(n.scale(geo, (4, 4, .4)), 1.0, 5); m = n.rng(run, .52, .72, 0, .75); ch["color"] = n.mix(m, ch["color"], (112, 78, 42))
    chip = n.rng(n.noise(v, 2.6, 7, .7), .685, .69); ch["color"] = n.mix(chip, ch["color"], (44, 36, 31)); bump_add(n, nt, chip, -.8); ch["roughness"] = n.m("MAXIMUM", ch["roughness"], n.m("MULTIPLY", chip, .8))
    cr = n.rng(n.vor(n.scale(v, (1, 1, 1)), .7), .002, .006, 1, 0); ch["color"] = n.mix(n.m("MULTIPLY", cr, .55), ch["color"], (52, 44, 36))
HOOKS["porcelain"] = ceramic
def Bathtub():
    m = "porcelain"; n = 26
    g.loft([ell(1.0, 2.2, .42, 0, n, 2.6), ell(1.15, 2.42, .7, 0, n, 2.8), ell(1.24, 2.58, 1.3, 0, n, 3), ell(1.28, 2.66, 1.82, 0, n, 3), ell(1.4, 2.8, 1.88, 0, n, 3), ell(1.44, 2.84, 1.95, 0, n, 3), ell(1.38, 2.78, 2.0, 0, n, 3), ell(1.18, 2.55, 1.96, 0, n, 3), ell(1.1, 2.42, 1.3, 0, n, 2.9), ell(.98, 2.2, .75, 0, n, 2.7), ell(.7, 1.8, .6, 0, n, 2.5)], m, smooth=45)
    g.loft([ell(1.02, 2.27, .84, 0, n, 2.8), ell(1.0, 2.25, .86, 0, n, 2.8)], "sludge")
    for sx in (-1, 1):
        for sy in (-1, 1):                                                                                 # claw feet
            g.tube([(sx * .85, sy * 1.75, .66), (sx * 1.1, sy * 1.85, .5), (sx * 1.12, sy * 1.88, .28), (sx * 1.0, sy * 1.84, .14)], .11, "steel_dark", 7); g.lathe((sx * 1.05, sy * 1.86, 0), [(.1, 0), (.17, .08), (.15, .2), (0, .26)], "steel_dark", 8)
    for s in (-1, 1):
        g.tube([(s * .35, 2.98, 0), (s * .35, 2.98, 2.35)], .055, "copper" if s < 0 else "chrome", 7); g.lathe((s * .35, 2.98, 2.3), [(.08, 0), (.08, .16), (.05, .2), (.14, .22), (.14, .28), (0, .3)], "chrome", 9)
    g.tube([(-.35, 2.96, 2.38), (.35, 2.96, 2.38)], .06, "chrome", 7); g.tube([(0, 2.96, 2.38), (0, 2.75, 2.48), (0, 2.45, 2.42), (0, 2.38, 2.25)], .07, "chrome", 7)
    cl = _drape((1.0, 1.0), (1.05, -.7, 2.3), 26, "cloth", 420, .035, [g.pieces[0]])
    fin("Bathtub", 2600, 1024, views=FV + [("top", (.6, -.7, 1), .7, None)])
def _drape(size, loc, n, mat, tris, thick, cols, rot=.3, frames=45, **k):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=n, y_segments=n, size=.5); M = Matrix.Rotation(rot, 3, "Z"); q = Vector([R.random() * 40 for _ in range(3)])
    for v in bm.verts: v.co = M @ Vector((v.co.x * size[0] * 2, v.co.y * size[1] * 2, 0)) + Vector(loc) + Vector((0, 0, .2 * noise.noise(v.co * 4 + q)))
    return sim(bm, cols, frames, tris=tris, thick=thick, mat=mat, shake=.06, bend=.12, self_col=True, shrink=-.05, **k)

def FloorLamp():
    g.lathe((0, 0, 0), [(.62, 0), (.64, .05), (.6, .1), (.3, .16), (.1, .24), (.06, .32)], "brass", 18, smooth=40)
    g.tube([(0, 0, .2), (.0, .0, 1.6), (.05, .02, 2.8), (.2, .05, 3.8), (.34, .06, 4.7)], .05, "brass", 7)
    for z, x in ((1.6, 0), (3.0, .07)): g.lathe((x, .01, z), [(.05, -.08), (.09, -.04), (.09, .04), (.05, .08)], "brass", 8)
    g.lathe((.36, .06, 4.72), [(.08, -.05), (.1, .05), (.1, .18), (.05, .2), (.09, .32), (.12, .42), (.08, .53), (0, .57)], "liner", 9, (0, 9, 0))
    # shade: dented drum on wire, torn open on one side
    n, bm = 26, bmesh.new(); rows = []; prof = [(1.02, -.62), (.93, -.3), (.82, .05), (.72, .38), (.68, .5)]
    for sk in (0, .035):
        rr = []
        for j, (r, z) in enumerate(prof):
            row = []
            for i in range(n + 1):
                a = math.radians(18 + (324 - (14 if j in (1, 2) else 0) - (10 if j == 0 else 0)) * i / n); q = r - sk + .05 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, z * 2))) - (.22 * max(0, 1 - abs(a - 4.2) / .6) * (1 - abs(z)))
                row.append(bm.verts.new((q * math.cos(a - 1.1), q * math.sin(a - 1.1), z + .05 * noise.noise(Vector((a * 2, j, 5))))))
            rr.append(row)
        rows.append(rr)
    J = len(prof)
    for s in range(2):
        for j in range(J - 1):
            for i in range(n): bm.faces.new((rows[s][j][i], rows[s][j][i + 1], rows[s][j + 1][i + 1], rows[s][j + 1][i]))
    for i in range(n): 
        for j in (0, J - 1): bm.faces.new((rows[0][j][i], rows[0][j][i + 1], rows[1][j][i + 1], rows[1][j][i]))
    for j in range(J - 1):
        for i in (0, n): bm.faces.new((rows[0][j][i], rows[0][j + 1][i], rows[1][j + 1][i], rows[1][j][i]))
    sh = [g._add(bm, "shade", (0, 0, 0), (0, 0, 0), "X", 0, 55)]
    for r, z in ((1.0, -.62), (.67, .5)): sh.append(g.tube([(r * math.cos(a), r * math.sin(a), z) for a in (2 * math.pi * i / 20 for i in range(20))], .022, "steel_dark", 4, True))
    for a in (0, 2.1, 4.2): sh.append(g.tube([(.67 * math.cos(a), .67 * math.sin(a), .5), (.05 * math.cos(a), .05 * math.sin(a), .42)], .02, "steel_dark", 4)); sh.append(g.tube([(1.0 * math.cos(a), 1.0 * math.sin(a), -.62), (.67 * math.cos(a), .67 * math.sin(a), .5)], .018, "steel_dark", 4))
    sh.append(g.cyl((0, 0, .42), .07, .06, "steel_dark", 7, bevel=0)); move(sh, TR((.46, .07, 4.9), (6, 16, 0)))
    g.tube([(-.5, .1, .06), (-.75, .25, .03), (-.7, .7, .03), (-.2, .95, .03), (.4, .8, .03), (.9, 1.0, .03)], .025, "rubber", 5)
    fin("FloorLamp", 1500, 1024, views=FV, mud=.1)

g.MATS["curtain"] = ("cloth", (122, 96, 70), (92, 70, 50), {})
def Curtains():
    """Origin = bottom centre on the wall (y=0); covers a 4-stud window"""
    HOOKS["curtain"] = fabric(stripes(0, 11, (92, 60, 44), .8, .4))
    g.tube([(-2.45, -.28, 6.6), (-.6, -.28, 6.58), (.9, -.28, 6.5), (2.45, -.28, 6.6)], .055, "steel_dark", 7)
    for s in (-1, 1): g.lathe((s * 2.45, -.28, 6.6), [(.055, 0), (.11, .05), (.11, .14), (0, .2)], "steel_dark", 8, (0, s * 90, 0)); g.box((s * 2.2, -.14, 6.6), (.09, .28, .12), "steel_dark")
    def cur(x0, w0, w1, H, seed, drop):
        n, m = 40, 14; bm = bmesh.new(); G = {}
        for j in range(m + 1):
            t = j / m
            for i in range(n + 1):
                u = i / n; hem = H * (1 - .16 * max(0, noise.noise(Vector((u * 5, seed, 0)))) - .1 * abs(noise.noise(Vector((u * 21, seed, 3))))); z = 6.62 - t * hem - drop * max(0, u - .62) ** 1.3 * (1 - t * .5)
                ph = u * 4 * 2 * math.pi + 3.2 * noise.noise(Vector((u * 3, t * 1.2, seed))); A = (.1 + .09 * t) * (.65 + .6 * abs(noise.noise(Vector((u * 4, seed, 1))))); w = w0 + (w1 - w0) * t
                G[i, j] = bm.verts.new((x0 + (u - .5) * w + .05 * math.sin(ph * 2), -.28 + A * math.sin(ph) + .1 * noise.noise(Vector((u * 2, t * 3, seed + 8))) * t, z))
        for i in range(n):
            for j in range(m):
                if (seed == 2 and j in (8, 9, 10) and 22 < i < 27 + (j == 9)): continue           # rip
                bm.faces.new((G[i, j], G[i + 1, j], G[i + 1, j + 1], G[i, j + 1]))
        for v in [v for v in bm.verts if not v.link_faces]: bm.verts.remove(v)
        me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); return bake_down(me, 1050, .035, "curtain", 88, "Z")
    cur(-1.38, 1.75, 2.1, 6.35, 2, 0); cur(1.4, 1.75, 1.9, 5.9, 5, 3.0)
    for x in (-2.05, -1.75, -1.45, -1.15, -.9, .85, 1.15, 1.45, 1.65): g.lathe((x, -.28, 6.58), [(.085, -.02), (.085, .02), (.06, .02), (.06, -.02)], "brass", 8, (0, 90, 0))
    fin("Curtains", 3000, 1024, mud=.1, views=FV)

g.MATS["rug"] = ("cloth", (104, 48, 38), (76, 34, 30), {})
def rughook(n, ch, nt):
    s = n.nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(n.attr("uvw"), s.inputs[0]); x, y = s.outputs[0], s.outputs[1]; w = n.m("MULTIPLY", n.m("SUBTRACT", n.noise(n.attr("uvw"), 3, 3), .5), .06)
    ax, ay = n.m("ADD", n.m("ABSOLUTE", x), w), n.m("ADD", n.m("ABSOLUTE", y), w); e = n.m("MINIMUM", n.m("SUBTRACT", 3.4, ax), n.m("SUBTRACT", 2.3, ay)); c = ch["color"]
    band = lambda a, b: n.m("MULTIPLY", n.rng(e, a, a + .03), n.rng(e, b, b + .03, 1, 0))
    c = n.mix(n.m("MULTIPLY", band(.12, .22), .8), c, (158, 134, 92)); c = n.mix(n.m("MULTIPLY", band(.3, .75), .85), c, (44, 50, 62))
    tri = n.m("ADD", n.m("PINGPONG", ax, .28), n.m("PINGPONG", ay, .28)); c = n.mix(n.m("MULTIPLY", n.m("MULTIPLY", band(.36, .68), n.rng(tri, .3, .32)), .8), c, (150, 122, 80)); c = n.mix(n.m("MULTIPLY", band(.8, .88), .8), c, (158, 134, 92))
    dm = n.m("ADD", n.m("MULTIPLY", ax, .62), ay); med = lambda a, b: n.m("MULTIPLY", n.rng(dm, a, a + .03), n.rng(dm, b, b + .03, 1, 0))
    c = n.mix(n.m("MULTIPLY", med(.0, .95), .8), c, (52, 54, 62)); c = n.mix(n.m("MULTIPLY", med(.6, .7), .8), c, (158, 134, 92)); c = n.mix(n.m("MULTIPLY", med(-.1, .35), .8), c, (120, 54, 40))
    v = n.attr("gco"); c = n.mix(n.rng(n.noise(v, .7, 7, .65), .42, .68, 0, .7), c, (66, 54, 42)); wear = n.rng(n.noise(v, 1.6, 8, .7), .56, .62, 0, .75); ch["color"] = n.mix(wear, c, (122, 106, 82))
HOOKS["rug"] = rughook
def Rug():
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=56, y_segments=38, size=.5); s = Vector((4, 7, 2)); uv = {}; W, D = 6.8, 4.6
    for v in bm.verts:
        x, y = v.co.x * W, v.co.y * D; uv[v.index] = (x, y, 0); z = .03
        for a, c, h, w in ((.35, .9, .26, .22), (.2, 1.5, .17, .18), (-1.2, -1.3, .12, .25)): d = x * math.cos(a) + y * math.sin(a) - c; z += h * math.exp(-(d / w) ** 2) * max(0, min(1, .7 + noise.noise(Vector((x * .5, y * .5, h * 9)))))
        fold = (-x * .7 - y * .72) - 3.1                                                            # corner flipped back on itself
        px, py = x, y
        if fold > 0:
            r = .16; a = min(fold / r, math.pi); ex = max(0, fold - math.pi * r); dd = fold - r * math.sin(a) + ex; px += .7 * dd; py += .72 * dd; z = .03 + r * (1 - math.cos(a)) + .02
        v.co = Vector((px + .06 * noise.noise(Vector((y * 1.2, 1, 0))), py + .06 * noise.noise(Vector((x * 1.2, 5, 0))), z))
    me = bpy.data.meshes.new("rug"); at = bm.verts.layers.float_vector.new("uvw"); 
    for v in bm.verts: v[at] = uv[v.index]
    bm.to_mesh(me); bm.free(); bake_down(me, 1500, .05, "rug", 60)
    for s in (-1, 1):
        for i in range(16):
            y = -D / 2 + .15 + i * .29
            if s < 0 and y < -.9: continue
            g.mesh([(0, -.05, 0), (0, .05, 0), (.3, .09, 0), (.3, -.02, 0), (0, -.05, .03), (0, .05, .03), (.3, .09, .015), (.3, -.02, .015)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], "gauze", (s * (W / 2 - .03), y, .012), (0, 0, (0 if s > 0 else 180) + R.uniform(-22, 22)), bevel=0)
    fin("Rug", 2000, 1024, mud=.15, views=[("front", (.4, -1, .9), .8, None), ("close", (-.6, -1, .6), .4, (-2, -1.2, .1))])

run_main(globals())
