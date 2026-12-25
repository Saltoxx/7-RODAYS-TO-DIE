import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
pi = math.pi

def lash(c, ax, r, n=4, w=.09, mat="rope", t=.045, squash=1.0):
    """Rope wound round a log at c whose axis is `ax`; r = radius of the bundle."""
    ax = Vector(ax).normalized(); u = ax.orthogonal().normalized(); v = ax.cross(u); P = []
    for i in range(int(n * 8) + 1):
        a = 2 * pi * i / 8; P.append(Vector(c) + ax * ((i / 8 - n / 2) * w) + (u * math.cos(a) + v * math.sin(a) * squash) * (r + R.uniform(-.01, .015)))
    g.tube(P, t, mat, 4)

def iron_bars():
    for z in (.14, 3.86): g.box((0, 0, z), (4, .42, .28), "plate", bevel=.02)
    for x in (-1.9, 1.9): g.box((x, 0, 2), (.2, .4, 3.6), "plate", bevel=.02)
    for i in range(6):
        x = -1.45 + i * .58; j = lambda a: R.uniform(-a, a)
        if i == 3: P = [(x, 0, .1), (x + .02, -.03, 1.0), (x + .13, -.16, 1.7), (x + .17, -.2, 2.1), (x + .1, -.12, 2.7), (x, 0, 3.4), (x, 0, 3.9)]      # someone tried
        elif i == 2: P = [(x, 0, .1), (x - .03, .02, 1.1), (x - .13, .05, 1.9), (x - .06, .03, 2.8), (x, 0, 3.9)]
        else: P = [(x, 0, .1), (x + j(.02), j(.02), 1.4), (x + j(.03), j(.03), 2.6), (x, 0, 3.9)]
        g.tube(P, .085, "steel" if i % 2 else "rust", 8)
    for z, r in ((1.18, .5), (2.95, -.6)):
        g.box((0, -.1, z), (3.7, .07, .3), "plate", (0, r, 0), bevel=.015); g.box((0, .1, z + .01), (3.7, .07, .3), "plate", (0, r, 0), bevel=.015)
        for i in range(5): nail((-1.16 + i * .58 + R.uniform(-.02, .02), -.13, z), (0, -1, 0), .07, .04, "steel_dark", 6)
    for x in (-1.9, 1.9):
        for z in (.7, 2.0, 3.3): nail((x, -.2, z), (0, -1, 0), .07, .04, "steel_dark", 6); nail((x, .2, z), (0, 1, 0), .07, .04, "steel_dark", 6)
    fit((4, .5, 4))

def strap(z, y, L=3.4, x0=-1.98, tilt=0, mat="rust"):
    """Forged strap hinge: tapered strap with a spade end, and the knuckle at the hinge edge."""
    o = [(0, -.2), (L * .8, -.13), (L * .86, -.24), (L * .95, -.17), (L, 0), (L * .95, .17), (L * .86, .24), (L * .8, .13), (0, .2)]
    g.prism((x0, y, z), o, .07, mat, (0, tilt, 0), .012)
    for u in (.35, 1.1, 1.85, 2.5, L * .9): nail((x0 + u, y - .035, z - u * math.sin(math.radians(tilt))), (0, -1, 0), .075, .045, "steel_dark", 6)
def knuckle(z, y=-.27, x=-1.93):
    g.cyl((x, y, z), .11, .52, "rust", 9, bevel=0, smooth=50); g.cyl((x, y, z), .06, .66, "steel_dark", 7, bevel=0, smooth=50)

def wood_door():
    xs = courses_(3.92, 6)
    for i, (x, w) in enumerate(xs):
        x -= 1.96; bot = R.uniform(0, .1); m = R.choice(("plank_a", "plank_b", "plank_c", "plank_a"))
        g.plank((x, R.uniform(-.02, .02), 3.98 + bot / 2), (w - .035, .22, 7.86 - bot), m, (0, R.uniform(-.2, .2), 0), warp=.02, chip=.09, bevel=.02)
    for z in (1.0, 3.95, 6.9): g.plank((0, .2, z), (3.75, .2, .62), "plank_c", (0, R.uniform(-.6, .6), 0), warp=.01, chip=.03)
    for z, s in ((2.47, 1), (5.42, 1)): g.plank((0, .195, z), (4.35, .17, .5), "plank_b", (0, -s * 34, 0), warp=.01, chip=.02)
    for z in (1.0, 6.9): strap(z, -.14, tilt=R.uniform(-.6, .6)); knuckle(z)
    strap(3.95, -.14, 3.1, tilt=.4); knuckle(3.95)
    jag((.35, -.17, 5.35), 3.0, .58, .12, "plank_a", (0, -9, 0), .15, .3); jag((.1, -.165, 2.45), 3.3, .55, .11, "plank_b", (0, 7, 0), .3, .1)     # scrap boards nailed on
    for x, z in ((-.9, 5.13), (1.5, 5.52), (1.35, 5.68), (-1.2, 2.72), (1.35, 2.3), (1.5, 2.2)): nail((x, -.235, z), (0, -1, 0), .045, .035)
    g.box((1.62, -.16, 4.35), (.34, .08, .95), "steel_dark", bevel=.02)                                                         # pull handle and latch
    g.tube([(1.62, -.18, 4.02), (1.62, -.4, 4.08), (1.62, -.44, 4.35), (1.62, -.4, 4.62), (1.62, -.18, 4.68)], .06, "steel", 6)
    g.box((1.5, .36, 4.45), (.95, .14, .26), "steel_dark", (0, 1, 0), bevel=.02); g.box((1.2, .36, 4.45), (.14, .24, .5), "rust", bevel=.02)
    g.tube([(1.62, .28, 3.9), (1.62, .48, 3.95), (1.62, .48, 4.2), (1.62, .28, 4.24)], .05, "steel", 6)
    fit((3.96, .8, 7.94))

def courses_(total, n, s=.2):
    w = [R.uniform(1 - s, 1 + s) for _ in range(n)]; k = total / sum(w); z = 0; o = []
    for x in w: o.append((z + x * k / 2, x * k)); z += x * k
    return o

g.MATS["door_paint"] = ("paint", (82, 88, 82), (56, 62, 58), {})
def steel_door():
    leaf = g.box((0, 0, 3.97), (3.9, .26, 7.9), "door_paint", bevel=.03)
    cut(leaf, g.box((.25, 0, 6.35), (1.5, 1, .42), "steel_dark", bevel=0))                                                  # view slot
    for y in (-.16, .16):
        for x in (-1.78, 1.78): g.box((x, y, 3.97), (.36, .1, 7.9), "plate", bevel=.015)
        for z in (.24, 7.7, 3.2): g.box((0, y, z), (3.3, .09, .44), "plate", bevel=.015)
        n = (0, math.copysign(1, y), 0)
        for z in (.8, 2.1, 4.6, 5.8, 7.1):
            for x in (-1.78, 1.78): nail((x, y * 1.31, z), n, .085, .05, "steel_dark", 6)
        for z in (.24, 3.2, 7.7):
            for x in (-1.0, 0, 1.0): nail((x, y * 1.28, z), n, .085, .05, "steel_dark", 6)
        for z in (6.08, 6.62): g.box((.25, y * .95, z), (1.8, .08, .13), "steel_dark", bevel=.01)
        for x in (-.57, 1.07): g.box((x, y * .95, 6.35), (.14, .08, .5), "steel_dark", bevel=.01)
    for i in range(4): g.box((-.2 + i * .3, 0, 6.35), (.07, .07, .5), "rust", bevel=0)
    g.box((-.45, -.155, 1.75), (1.7, .07, 1.5), "rust", (0, 4, 0), bevel=.02); g.box((.65, -.15, 5.0), (1.2, .06, 1.1), "steel", (0, -7, 0), bevel=.02)   # welded scrap
    g.box((-.6, -.2, 4.9), (.26, .16, 2.3), "steel", (0, 28, 0), bevel=.02)
    for z in (1.1, 3.97, 6.9): knuckle(z, -.24, -1.93); g.box((-1.6, -.225, z), (.66, .05, .42), "steel_dark", bevel=.012)
    g.cyl((1.45, -.2, 4.1), .2, .12, "steel_dark", 10, (90, 0, 0), bevel=.02)                                                  # lever and plate
    g.tube([(1.45, -.2, 4.1), (1.45, -.42, 4.1), (1.3, -.45, 4.08), (.8, -.44, 4.0)], .06, "steel", 6)
    for z in (2.75, 5.35): g.box((1.35, .28, z), (1.1, .16, .3), "steel_dark", (0, R.uniform(-1, 1), 0), bevel=.02); g.box((.95, .27, z), (.16, .22, .5), "plate", bevel=.015); g.box((1.6, .27, z), (.16, .22, .5), "plate", bevel=.015)
    g.tube([(1.45, .1, 4.1), (1.45, .42, 4.1), (1.0, .42, 4.05)], .06, "steel", 6)
    fit((3.96, .9, 7.94))

def ladder():
    for x in (-.86, .86): g.box((x, 0, 2), (.2, .34, 4), R.choice(WOODS), (0, 0, 0), bevel=.03, cuts=3, jitter=.02)
    for i in range(4):
        z = .5 + i; t = R.uniform(-2.5, 2.5)
        if i == 2: g.cyl((0, -.04, z), .095, 1.95, "rust", 8, (0, 90 + t, 0), bevel=0, smooth=50)                                  # replaced rung
        else: g.plank((0, -.12 + R.uniform(-.02, .02), z), (R.uniform(1.95, 2.12), .16, .3), R.choice(WOODS), (0, t, R.uniform(-1, 1)), warp=.015, chip=.05)
        if i != 2:
            for x in (-.86, .86):
                nail((x - .04, -.2, z + .06), (0, -1, 0), .045, .03); nail((x + .05, -.2, z - .06), (0, -1, 0), .045, .03)
    lash((-.86, 0, 2.5), (0, 0, 1), .23, 3); lash((.86, 0, 2.5), (0, 0, 1), .23, 2)
    for x in (-.86, .86):
        for z in (.95, 3.05): g.box((x, .22, z), (.16, .3, .24), "plate", bevel=.015)                                              # stand-off brackets
    fit((2.1, .72, 4))

def barb(p, t, s=.2):
    p, t = Vector(p), Vector(t).normalized(); u = t.orthogonal().normalized(); a = R.uniform(0, 2 * pi); w = t.cross(u)
    for k in (0, 1):
        d = u * math.cos(a + k * 1.5) + w * math.sin(a + k * 1.5); d = (d + t * R.uniform(-.3, .3)).normalized(); e = d.orthogonal().normalized(); f = d.cross(e); bm = bmesh.new()
        ring = [bm.verts.new(p + (e * math.cos(i * 2 * pi / 3) + f * math.sin(i * 2 * pi / 3)) * .042) for i in range(3)]; A, B = bm.verts.new(p + d * s), bm.verts.new(p - d * s)
        for i in range(3): bm.faces.new((ring[i], ring[(i + 1) % 3], A)); bm.faces.new((ring[(i + 1) % 3], ring[i], B))
        g._add(bm, "steel", (0, 0, 0), (0, 0, 0), "X", 0, 30)

def barbed_wire():
    def wire(P, r, every, off=0):
        g.tube(P, r, "wire", 4); P = [Vector(p) for p in P]
        for i in range(off, len(P) - 1, every): barb(P[i].lerp(P[i + 1], .5), P[i + 1] - P[i])
    n, per = 8, 13; P = []
    for i in range(n * per + 1):
        a = 2 * pi * i / per; k = i / (n * per); r = 1.22 + .12 * math.sin(k * 11) + R.uniform(-.04, .04); lean = .34 * math.sin(a + 1)
        P.append((-3.85 + 7.7 * k + lean, .1 * math.sin(k * 7) + r * math.cos(a) * .95, 1.3 + r * math.sin(a) * (.98 if math.sin(a) > 0 else 1.0)))
    wire(P, .043, 2)
    for x, l, y in ((-3.75, 3, .06), (.05, -4, -.06), (3.75, 5, .0)):                                                              # rough X-frames
        for s in (-1, 1): g.cyl((x + s * .09, y, 1.42), .12, 3.5, "plank_b" if s > 0 else "plank_c", 7, (s * 31, l, 0), r2=.085, bevel=0, jitter=.05)
        lash((x, y, 1.42), (1, 0, 0), .2, 3, .07)
    for y, z, sag in ((-.72, 2.62, .16), (.72, 2.62, .2), (0, 1.62, .1)):
        Q = [(-3.85 + 7.7 * i / 12, y + R.uniform(-.03, .03), z - sag * abs(math.sin(pi * i / 6)) + R.uniform(-.02, .02)) for i in range(13)]; wire(Q, .036, 2, 1)
    fit((8, 3.0, 3.0))
g.MATS["insul"] = ("plain", (92, 58, 42), (56, 36, 28), {"rough": .35})
g.MATS["wire"] = ("metal", (104, 98, 92), (64, 55, 48), {"rust": .6, "rough": .55})

def stake(loc, r, h, t, bark, tip, rot, segs=9, blunt=False):
    """One log: bark below, axe-cut faces above, no join between them."""
    top = [(r * .62, h - t * .62), (r * .2, h - .1), (0, h)] if not blunt else [(r * .8, h - t * .4), (r * .55, h - t * .3)]
    ob = g.lathe(loc, [(r * 1.04, 0), (r, h * .3), (r * .98, h * .62), (r * .95, h - t)] + top, bark, segs, rot, smooth=38, jitter=.1)
    ob.data.materials.append(g.material(tip)); sharp = ob.data.attributes.get("sharp_edge") or ob.data.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
    tx, ty = R.uniform(-.12, .12), R.uniform(-.12, .12)
    for v in ob.data.vertices:                                    # ragged start of every axe cut, point off the axis
        if abs(v.co.z - (h - t)) < .12: v.co.z += R.uniform(-.42, .2)
        elif v.co.z > h - t * .7: k = (v.co.z - h + t) / t; v.co.x += tx * k; v.co.y += ty * k
    cut_ = {i for i, v in enumerate(ob.data.vertices) if v.co.z > h - t * .8}
    for f in ob.data.polygons:
        if any(i in cut_ for i in f.vertices): f.material_index = 1
    for e in ob.data.edges:                                       # facets left by the axe
        if any(i in cut_ for i in e.vertices): sharp.data[e.index].value = True
    return ob

def palisade():
    ws = courses_(8, 11, .22)
    for i, (c, w) in enumerate(ws):
        r = w / 2 + .03; h = 5.5 if i == 7 else R.uniform(6.3, 7.7)
        stake((c - 4, R.uniform(-.07, .07), 0), r, h, .5 if i == 7 else R.uniform(1.3, 1.9), ("bark", "bark", "plank_b", "plank_c")[i % 4], "tip_blood" if i % 4 == 1 else "cutwood", (R.uniform(-1.4, 1.4), R.uniform(-.9, .9), R.uniform(0, 90)), blunt=i == 7)
    for z, a in ((1.7, .8), (4.7, -1.0)):
        g.cyl((0, .58, z), .25, 7.9, "plank_c", 9, (0, 90 + a, 0), bevel=0, smooth=50, jitter=.08)
        for k in range(0, 11, 2):
            c, w = ws[k]; x = c - 4; zz = z - x * math.sin(math.radians(a)); q = w / 2 + .1
            for d in (-1, 1):                                     # hugs the front of the log, crosses behind the rail
                g.tube([(x + q * math.cos(t), q * math.sin(t), zz + d * (.1 + .14 * math.cos(t))) for t in [pi + pi * j / 5 for j in range(6)]] + [(x + .24, .62, zz + d * .3), (x, .9, zz + d * .05), (x - .24, .62, zz - d * .3)], .045, "rope", 4, True)
    for x in (-2.6, 2.5): g.cyl((x, 1.65, 2.2), .19, 5.1, "plank_b", 8, (27, 0, 0), bevel=0, smooth=50, jitter=.06)                      # rear props
    fit((8, 3.3, 7.7))
g.MATS["cutwood"] = ("wood", (134, 114, 86), (82, 65, 47), {})
g.MATS["tip_blood"] = ("wood", (150, 122, 88), (92, 68, 46), {"blood": .9})

def bag(loc, L, W, H, mat, rot):
    """Filled sack: pillow cross sections, pinched and folded at the sewn ends, sagging."""
    S = []; sd = Vector((R.random() * 90, 0, 0))
    for t, k, w in ((-.5, .22, .8), (-.45, .72, .95), (-.24, 1.02, 1), (.22, 1.0, 1.02), (.45, .74, .94), (.5, .2, .82)):
        o = []
        for i in range(8):
            a = 2 * pi * (i + .5) / 8; c, s = math.cos(a), math.sin(a); f = lambda q, e: math.copysign(abs(q) ** e, q)
            p = Vector((t * L, f(c, .75) * W / 2 * w, f(s, .7) * H / 2 * k * (1.04 if s > 0 else .98))); p += noise.noise_vector(p * 2.1 + sd) * .06; o.append(p)
        S.append(o)
    return g.loft(S, mat, loc, rot, smooth=75)

def sandbags():
    H = .6; rows = 6
    for k in range(rows):
        off = .85 if k % 2 else 0; n = 5 if k % 2 == 0 else 4; z = H * .45 + k * (H * .86)
        xs = [-3.25 + i * 1.62 for i in range(5)] if k % 2 == 0 else [-2.44 + i * 1.62 for i in range(4)]
        for i, x in enumerate(xs):
            if k == rows - 1 and i in (1,): continue
            bag((x + R.uniform(-.05, .05), R.uniform(-.08, .08), z + R.uniform(-.02, .02)), 1.74, 1.12, H, R.choice(("burlap", "burlap", "burlap_b")), (R.uniform(-4, 4), R.uniform(-3, 3), R.uniform(-5, 5)))
        if k % 2:
            for s in (-1, 1): bag((s * 3.6, R.uniform(-.05, .05), z), 1.05, .95, H, R.choice(("burlap", "burlap_b")), (R.uniform(-3, 3), 0, 90 + R.uniform(-6, 6)))
    bag((2.6, -.98, .27), 1.74, 1.05, .5, "burlap_b", (0, 0, 14)); bag((-3.0, -1.0, .27), 1.7, 1.05, .5, "burlap", (0, 0, 82))                 # slipped bags
    fit((8, 2.6, 3.7))

def barricade():
    for x, l in ((-1.55, 3.9), (1.6, 3.7)): g.plank((x, .12, 2), (.5, .16, l), R.choice(WOODS), (0, R.uniform(-1.5, 1.5), 0), warp=.02, chip=.1, bevel=.02)
    y = -.03
    for z, a, L, w, m in ((.5, 2, 3.9, .62, "plank_a"), (1.35, -5, 3.95, .55, "plank_c"), (2.2, 3, 3.8, .68, "plank_b"), (3.45, -3, 3.9, .6, "plank_a"), (2.95, 9, 3.85, .45, "plank_c")):
        jag((R.uniform(-.05, .05), y, z), L, w, .13, m, (R.uniform(-1, 1), a, 0), R.uniform(.05, .2), R.uniform(.08, .4)); y -= .012
        for x in (-1.5, 1.55): nail((x, y - .055, z - x * math.sin(math.radians(a))), (0, -1, 0), .045, .04); nail((x + .16, y - .055, z + .13 - x * math.sin(math.radians(a))), (0, -1, 0), .045, .04)
    jag((-.1, -.2, 2.0), 4.6, .52, .13, "plank_b", (0, -42, 0), .1, .35); jag((.95, -.19, 1.05), 1.5, .5, .12, "splinter", (0, 24, 0), .35, .2)
    for x, z in ((-1.45, .8), (-1.6, .62), (1.4, 3.32), (1.25, 3.2), (.1, 2.18), (.6, .9), (1.5, 1.3)): nail((x, -.26, z), (0, -1, 0), .045, .04)
    fit((4, .5, 4))

def fence_post():
    f = g.lathe((0, 0, 0), [(.62, 0), (.6, .32), (.5, .42)], "concrete", 9, bevel=.03, jitter=.09)
    p = g.box((0, 0, 3.1), (.42, .42, 5.8), "plank_b", (1.2, -1.5, 0), bevel=.04, cuts=3, jitter=.05)
    g.box((-.13, -.02, 6.03), (.5, .5, .08), "rust", (2, 9, 4), bevel=.01)                                                              # tin cap
    for z in (1.6, 2.9, 4.2, 5.45):
        x = -(z - 3.1) * .026; y = -.02 * (z - 3.1) * -1 - .2
        g.lathe((x, y, z), [(.05, 0), (.05, .16), (.17, .18), (.17, .24), (.1, .27), (.1, .33), (.17, .36), (.17, .43), (.09, .47), (0, .47)], "insul", 9, (90, 0, 0), smooth=40)
        lash((x, y - .3, z), (0, 1, 0), .115, 1.5, .035, "wire", .028)
        P = [(x + .12, y - .3, z), (x + .5, y - .3, z - .03), (x + .95, y - .28, z - .08)] if z != 2.9 else [(x + .12, y - .3, z), (x + .45, y - .34, z - .12), (x + .62, y - .42, z - .5), (x + .55, y - .5, z - .85)]
        g.tube(P, .034, "wire", 5); g.tube([(x - .12, y - .3, z), (x - .5, y - .3, z - .02), (x - .95, y - .28, z - .07)], .034, "wire", 5)
    g.box((.02, .34, 3.45), (.72, .34, 1.0), "paint_yellow", (0, 1, 0), bevel=.03); g.box((.02, .53, 3.45), (.6, .06, .86), "paint_yellow", (0, 1, 0), bevel=.02)   # energiser box
    g.box((.02, .3, 3.98), (.86, .5, .06), "rust", (-6, 1, 0), bevel=.01); g.cyl((-.12, .58, 3.6), .09, .06, "steel_dark", 8, (90, 0, 0), bevel=0); g.box((.2, .57, 3.3), (.14, .05, .2), "steel_dark", bevel=.01)
    g.tube([(.3, .34, 3.9), (.34, .3, 4.3), (.3, .05, 4.6), (.24, -.2, 4.4), (.06, -.45, 4.24)], .045, "rubber", 6); g.tube([(-.2, .36, 2.98), (-.24, .4, 2.3), (-.3, .3, 1.2), (-.36, .34, .4), (-.6, .5, .1)], .045, "rubber", 6)
    lash((0, 0, 2.1), (0, 0, 1), .3, 3, .08, "wire", .03)
    fit((1.95, 1.5, 6.1))

V = [("front", (.75, -1, .35), 1.12, None), ("back", (-.8, 1, .4), 1.12, None), ("close", (.35, -1, .3), .42, None)]
K = lambda t, **k: dict(dict(tris=t, tex=1024, mud=.5, views=V), **k)
MODELS = {"IronBars": (iron_bars, K(1500, mud=0)), "WoodDoor": (wood_door, K(2500, mud=.4)), "SteelDoor": (steel_door, K(2500, mud=.4)), "Ladder": (ladder, K(1200, mud=0)),
          "BarbedWire": (barbed_wire, K(3000)), "Palisade": (palisade, K(3000)), "SandbagWall": (sandbags, K(3500)), "Barricade": (barricade, K(1200, mud=0)), "FencePost": (fence_post, K(2000))}
if __name__ == "__main__": main(MODELS)
