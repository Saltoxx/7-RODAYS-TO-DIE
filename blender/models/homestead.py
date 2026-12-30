"""Stations and crops of the farming and chemistry update. Front at -Y, ground at z 0; Building.luau has the same sizes.  -- [--preview] [Name ...]
A crop stands on the soil: its zero is the top of the farm plot."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base_kit import *
from base_camp import loop
P_ = lambda c, r=.6, k=.7: ("plain", c, tuple(int(x * k) for x in c), {"rough": r})
g.MATS.update({"soil": P_((70, 50, 35), .98, .55), "soil_wet": P_((50, 36, 27), .9, .6), "leaf_a": P_((92, 122, 50), .75), "leaf_b": P_((70, 100, 44), .75), "leaf_dry": P_((160, 140, 82), .9), "stalk": P_((120, 138, 66), .7), "cob": P_((226, 184, 62), .5), "silk": P_((150, 98, 52), .9), "yucca_leaf": P_((104, 132, 96), .6), "yucca_red": P_((186, 74, 96), .5), "flower": P_((236, 184, 40), .8), "trunk": ("bark", (116, 92, 66), (70, 54, 40), {}),
    "glassware": P_((168, 190, 186), .12, .8), "acid": P_((112, 190, 60), .15), "blueliq": P_((52, 116, 176), .15), "amber_l": P_((196, 120, 34), .15), "pinkliq": P_((184, 66, 96), .15), "bench": ("paint", (92, 108, 108), (66, 80, 82), {"rust": .4}), "worktop": P_((58, 60, 60), .45), "tarp_blue": ("cloth", (70, 104, 134), (48, 76, 102), {}), "water": P_((70, 112, 128), .06), "rubber_t": P_((44, 42, 40), .8), "paper_t": P_((186, 176, 150), .95), "hazard": ("paint", (196, 152, 40), (150, 112, 30), {"rust": .2}), "copper": ("metal", (156, 92, 60), (108, 62, 40), {"rust": .05, "rough": .35})})
pi = math.pi
def T(P, r=.05, m="steel_dark", n=6, c=False): return g.tube(P, r, m, n, c)
def L(c, prof, m, n=14, rot=(0, 0, 0), s=45): return g.lathe(c, prof, m, n, rot, smooth=s)
def leaf(base, a, length, w, m, rise=1.0, droop=1.0, n=6, fold=.25):
    """long arching blade from base, pointing along angle a"""
    d = Vector((math.cos(a), math.sin(a), 0)); s = Vector((-d.y, d.x, 0)); sec = []
    for i in range(n + 1):
        t = i / n; c = Vector(base) + d * length * (t * .85 + .02) + Vector((0, 0, length * (rise * t - droop * t * t))); q = max(.02, w * math.sin(pi * min(1, .12 + t * .88)) ** .7) / 2
        sec.append([tuple(c - s * q + Vector((0, 0, q * fold * 2))), tuple(c + Vector((0, 0, .02))), tuple(c + s * q + Vector((0, 0, q * fold * 2))), tuple(c - Vector((0, 0, .02)))])
    return g.loft(sec, m, smooth=60)

def flask(c, k, liq, r=.26):
    x, y, z = c
    if k == "cone": L(c, [(r, 0), (r * 1.04, .04), (r * .3, r * 1.9), (r * .28, r * 2.5), (r * .36, r * 2.6), (r * .24, r * 2.6), (0, r * 2.4)], "glassware", 14); L((x, y, z + .03), [(r * 1.06, 0), (r * .72, r * .95), (0, r * .96)], liq, 14)
    elif k == "round": L(c, [(0, 0), (r * .6, .06), (r, r * .75), (r * .95, r * 1.2), (r * .34, r * 1.9), (r * .3, r * 2.7), (r * .4, r * 2.8), (0, r * 2.7)], "glassware", 14); L(c, [(0, -.01), (r * .62, .05), (r * 1.03, r * .72), (r * 1.02, r * 1.05), (0, r * 1.06)], liq, 14)
    elif k == "jar": L(c, [(r, 0), (r * 1.02, .05), (r * 1.02, r * 2.2), (r * .8, r * 2.5)], liq, 14); L((x, y, z + r * 2.45), [(r * .86, 0), (r * .86, .16), (0, .17)], "steel", 14)
    else: L(c, [(r * .5, 0), (r * .5, r * 3.2), (r * .56, r * 3.3), (r * .4, r * 3.3), (0, r * 3)], "glassware", 10); L(c, [(r * .53, .02), (r * .53, r * 1.9), (0, r * 1.92)], liq, 10)

def chemistry():
    W, D, H = 7.0, 2.9, 3.05
    g.box((0, .1, H), (W, D, .2), "worktop", bevel=.05); g.box((0, .1, H - .17), (W - .2, D - .2, .16), "bench", bevel=.02)
    for x in (-3.25, 3.25):
        for y in (-1.1, 1.3): g.box((x, y, 1.5), (.22, .22, 3.0), "bench", bevel=.03)
    g.box((0, .1, .55), (6.5, 2.5, .12), "bench", bevel=.02); T([(-3.25, 1.3, 1.6), (3.25, 1.3, 1.6)], .06)
    g.box((-2.05, .05, 1.8), (2.3, 2.3, 2.3), "bench", bevel=.05)                                       # drawer cabinet
    for i in range(3): g.box((-2.05, -1.13, 1.08 + i * .74), (2.06, .08, .66), "bench", bevel=.03); T([(-2.4, -1.18, 1.1 + i * .74), (-2.36, -1.28, 1.1 + i * .74), (-1.74, -1.28, 1.1 + i * .74), (-1.7, -1.18, 1.1 + i * .74)], .035, "steel")
    # back panel with shelf and pegs
    g.box((0, 1.5, 4.4), (6.9, .1, 2.5), "bench", bevel=.02); [g.box((x, 1.5, 4.4), (.18, .2, 2.56), "steel_dark", bevel=.02) for x in (-3.4, 0, 3.4)]; board((0, 1.22, 4.55), (6.6, .55, .1), "plank_a"); [T([(x, 1.42, 4.2), (x, 1.05, 4.5)], .04) for x in (-2.8, -.2, 2.8)]
    for i, (k, q, r) in enumerate((("jar", "amber_l", .2), ("jar", "blueliq", .17), ("round", "acid", .2), ("jar", "pinkliq", .18), ("cone", "blueliq", .2), ("jar", "paper_t", .2), ("tube", "acid", .2), ("jar", "acid", .19), ("jar", "amber_l", .17), ("cone", "pinkliq", .2))): flask((-2.9 + i * .64 + R.uniform(-.06, .06), 1.2 + R.uniform(-.05, .05), 4.6), k, q, r)
    g.box((-1.7, 1.42, 3.8), (1.3, .03, .8), "paper_t", (2, 0, 3), bevel=0); g.box((1.75, 1.42, 3.85), (.9, .03, .7), "hazard", (0, 0, 0), bevel=0); L((1.75, 1.4, 3.85), [(.2, 0), (.2, .03), (0, .04)], "soot", 3, (90, 0, 0))
    # distilling rig: burner, tripod, flask, coil, receiver
    L((-1.1, -.2, 3.15), [(.36, 0), (.36, .1), (.12, .16), (.1, .62), (.13, .66), (0, .66)], "steel", 12); L((-1.1, -.2, 3.8), [(.07, 0), (.1, .1), (0, .3)], "coal", 8)
    [T([(-1.1 + .5 * math.cos(a), -.2 + .5 * math.sin(a), 3.15), (-1.1 + .3 * math.cos(a), -.2 + .3 * math.sin(a), 4.12)], .035, "steel_dark", 5) for a in (.5, 2.6, 4.7)]; T(loop((-1.1, -.2, 4.12), .32, "Z", 12), .035, "steel_dark", 5, True); flask((-1.1, -.2, 4.1), "round", "acid", .44)
    T([(-1.1, -.2, 5.3), (-1.1, -.2, 5.5), (-.8, -.22, 5.56), (-.3, -.26, 5.2)], .07, "copper", 7); T([(.1 + .28 * math.cos(i * .7), -.28 + .28 * math.sin(i * .7), 5.15 - i * .036) for i in range(38)], .05, "copper", 5); T([(.33, -.05, 3.8), (.4, -.4, 3.75), (.75, -.5, 3.72)], .05, "copper", 6)
    T([(.1, .15, 3.15), (.1, .15, 5.3)], .05, "steel", 6); g.box((.1, .15, 3.2), (.6, .5, .1), "steel_dark", bevel=.02); T([(.1, .15, 5.2), (.1, -.1, 5.2)], .035, "steel", 5); flask((.82, -.5, 3.15), "cone", "amber_l", .3)
    # right side: scale, test tube rack, mortar, gas bottle below, buckets
    g.box((2.6, -.35, 3.32), (1.0, .8, .34), "hazard", bevel=.06); L((2.6, -.35, 3.5), [(.1, 0), (.1, .1), (.42, .14), (.46, .22), (0, .2)], "steel", 16); L((2.6, -.77, 3.34), [(.2, 0), (.2, .03), (0, .03)], "paper_t", 14, (90, 0, 0)); lump((2.6, -.35, 3.76), .18, "soot", (1.2, 1.2, .6), 1, .3, (0, 0, 0))
    for z in (3.3, 3.62): board((1.55, .2, z), (1.1, .34, .06), "plank_b")
    [g.box((1.55 + s * .52, .2, 3.4), (.06, .34, .5), "plank_b", bevel=0) for s in (1, -1)]; [flask((1.18 + i * .25, .2, 3.2), "tube", q, .2) for i, q in enumerate(("acid", "pinkliq", "blueliq", "amber_l"))]
    L((-2.4, -.5, 3.15), [(.3, 0), (.3, .06), (.4, .4), (.44, .5), (.36, .5), (.28, .2), (0, .16)], "ceramic", 14); T([(-2.4, -.5, 3.35), (-2.12, -.42, 3.95)], .08, "ceramic", 7); g.box((-2.75, .35, 3.22), (.8, 1.0, .14), "paint_red", (0, 0, 14), bevel=.02); g.box((-2.72, .32, 3.31), (.76, .95, .06), "paper_t", (0, 0, 8), bevel=.01)
    L((1.0, .2, .62), [(.42, 0), (.5, .1), (.5, 1.5), (.36, 1.75), (.14, 1.82), (.14, 2.0)], "hazard", 16); L((1.0, .2, 2.55), [(.1, 0), (.1, .16), (.16, .16), (.16, .24), (0, .24)], "steel", 8); T([(1.0, .05, 2.66), (.7, -.7, 2.55), (.1, -1.32, 2.7), (-.5, -1.36, 3.12), (-1.0, -1.0, 3.24), (-1.1, -.55, 3.24)], .045, "rubber_t", 5)
    L((2.4, .1, .62), [(.46, 0), (.6, 1.0), (.64, 1.02), (.64, 1.08), (.58, 1.06), (.54, .82), (0, .8)], "steel", 16); L((2.4, .1, .62), [(.555, .82), (0, .84)], "acid", 16); g.box((2.35, .25, 2.08), (0.01, 0.01, 0.01), "steel", bevel=0)
    fit((7.1, 3.43, 5.67))

def dew():
    """timber frame, a sagging blue sheet that runs into a barrel through a funnel"""
    H = 2.72
    for x in (-1.85, 1.85):
        for y in (-1.45, 1.45): board((x, y, H / 2), (.24, .24, H), "plank_a", chip=.03); g.box((x, y, .06), (.42, .42, .12), "cobble_a", (0, 0, R.uniform(-20, 20)), bevel=.03)
    for y in (-1.45, 1.45): board((0, y, H - .12), (3.95, .16, .22), "plank_b"); jag((0, y * 1.06, 1.0), 3.8, .2, .08, "plank_c", (0, -24 if y < 0 else 24, 0), .06, .06)
    for x in (-1.85, 1.85): board((x, 0, H - .12), (.16, 3.1, .22), "plank_b"); board((x, 0, .5), (.14, 2.9, .18), "plank_c")
    n, m = 12, 10; V_ = [((i / n - .5) * 3.8, (j / m - .5) * 3.0, H - .02 - .95 * max(0, 1 - ((abs(i / n - .5) * 2) ** 1.6 + (abs(j / m - .5) * 2) ** 1.6)) ** 1.3 + .02 * math.sin(i * 2.1 + j)) for j in range(m + 1) for i in range(n + 1)]
    F = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(m) for i in range(n)]; N_ = len(V_)
    g.mesh(V_ + [(x, y, z - .05) for x, y, z in V_], F + [tuple(N_ + k for k in f[::-1]) for f in F] + [(i, N_ + i, N_ + i + 1, i + 1) for i in range(n)] + [(m * (n + 1) + i + 1, N_ + m * (n + 1) + i + 1, N_ + m * (n + 1) + i, m * (n + 1) + i) for i in range(n)], "tarp_blue", smooth=60)
    for x in (-1.85, 1.85): [T([(x * .99, y, H - .02), (x * 1.06, y, H - .1), (x * 1.06, y, H - .28), (x * .97, y, H - .3)], .03, "rope", 5) for y in (-1.0, -.3, .4, 1.1)]
    for y in (-1.45, 1.45): [T([(x, y * .99, H - .02), (x, y * 1.08, H - .1), (x, y * 1.08, H - .28), (x, y * .97, H - .3)], .03, "rope", 5) for x in (-1.2, -.4, .5, 1.3)]
    L((0, 0, 1.78), [(.42, 0), (.38, -.04), (.12, -.3), (.1, -.5)], "steel", 14); L((0, 0, 1.79), [(.34, 0), (0, .015)], "water", 14); [L((x, y, z), [(0, -.02), (.05, .02), (0, .05)], "water", 6) for x, y, z in ((.5, -.3, 2.08), (-.6, .2, 2.15), (-.3, -.5, 2.1), (.7, .5, 2.3), (.2, .6, 2.12))]
    L((0, 0, .1), [(.72, 0), (.76, .06), (.82, .55), (.76, 1.14), (.72, 1.18), (.2, 1.18), (.2, 1.24), (0, 1.24)], "tarp_blue" if False else "bench", 20); [T(loop((0, 0, .1 + z), q, "Z", 20), .035, "steel_dark", 5, True) for z, q in ((.3, .81), (.86, .81))]
    T([(0, -.8, .34), (0, -1.02, .34)], .06, "copper", 7); T([(0, -1.0, .36), (0, -1.06, .3), (0, -1.06, .2)], .05, "copper", 7); g.box((0, -.94, .46), (.24, .05, .05), "paint_red", bevel=.01); g.box((.0, 0, .05), (1.7, 1.7, .1), "plank_c", bevel=.02)
    L((.72, -1.05, 0), [(.26, 0), (.32, .42), (.34, .44), (.3, .44), (.27, .3), (0, .29)], "steel", 14); L((.72, -1.05, .3), [(.27, 0), (0, .01)], "water", 14); T([(.4, -1.05, .43), (.46, -1.05, .6), (.72, -1.05, .7), (.98, -1.05, .6), (1.04, -1.05, .43)], .02, "steel_dark", 5)
    fit((4.0, 3.2, 2.8))

def plot():
    """raised bed: planks round dark soil in three ridges"""
    for s in (1, -1):
        for z in (.27, .8): board((0, s * 1.88, z), (3.96, .2, .5), chip=.04); board((s * 1.88, 0, z), (.2, 3.6, .5), chip=.04)
        for t in (1, -1): board((s * 1.72, t * 1.72, .58), (.26, .26, 1.16), "plank_c", chip=.02); [nail((s * 1.72, t * 1.985, z), (0, t, 0)) for z in (.27, .8)]; [nail((s * 1.985, t * 1.72, z), (s, 0, 0)) for z in (.27, .8)]
        [nail((x, s * 1.985, z), (0, s, 0)) for x in (-.3, .3) for z in (.27, .8)]
    n, V_ = 26, []
    for j in range(n + 1):
        for i in range(n + 1): x, y = (i / n - .5) * 3.6, (j / n - .5) * 3.6; e = min(1, (1.8 - max(abs(x), abs(y))) * 3); V_.append((x, y, .9 + e * (.13 * math.cos(x * 2 * pi / 1.15) + .1 * noise.noise((x * 2.2, y * 2.2, 3)) + .05 * noise.noise((x * 6, y * 6, 1)))))
    g.mesh(V_, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)], "soil", smooth=70)
    for i in range(34): lump((R.uniform(-1.6, 1.6), R.uniform(-1.6, 1.6), .95 + R.uniform(0, .06)), R.uniform(.05, .13), "soil_wet" if i % 3 else "cobble_c", (1.2, 1, .7), 1, .3, (0, 0, R.uniform(0, 90)))
    fit((4.0, 4.0, 1.2))

ROWS = [(-1.15, -.95), (-1.15, .15), (-1.1, 1.15), (0, -1.15), (.05, -.1), (0, .95), (1.15, -.8), (1.1, .3), (1.15, 1.2)]
def sprouts():
    for x, y in ROWS:
        x += R.uniform(-.1, .1); y += R.uniform(-.1, .1); T([(x, y, -.08), (x + .02, y, .2), (x + .03, y + .02, .42)], .035, "stalk", 6)
        for i in range(5): leaf((x + .02, y, .12 + i * .07), i * 2.4 + R.uniform(-.3, .3), R.uniform(.42, .62), .17, "leaf_a" if i % 2 else "leaf_b", 1.3, .9, 4)
        lump((x, y, -.02), .16, "soil", (1.3, 1.3, .5), 1, .3, (0, 0, 0))
def corn():
    for k, (x, y) in enumerate(ROWS):
        x += R.uniform(-.12, .12); y += R.uniform(-.12, .12); h = R.uniform(3.0, 3.7); tx, ty = R.uniform(-.12, .12), R.uniform(-.12, .12); at = lambda t: (x + tx * t, y + ty * t, h * t - .08); T([at(0), at(.35), at(.7), at(1)], .07, "stalk", 6); a0 = R.uniform(0, 6)
        for i in range(8): leaf(at(.12 + i * .105), a0 + i * pi + R.uniform(-.4, .4), R.uniform(.85, 1.2) * (1 - i * .03), .2, ("leaf_a", "leaf_b", "leaf_a", "leaf_dry" if i < 2 else "leaf_b")[i % 4], 1.25, 1.35, 6)
        for i in range(5): a = i * 1.26; T([at(1), (at(1)[0] + .1 * math.cos(a), at(1)[1] + .1 * math.sin(a), at(1)[2] + .25), (at(1)[0] + .24 * math.cos(a), at(1)[1] + .24 * math.sin(a), at(1)[2] + .42)], .022, "silk", 4)
        for i in range(2 if k % 2 else 1):
            c = at(.42 + i * .14); a = a0 + 1.4 + i * 2.7; rot = Vector((math.cos(a) * .5, math.sin(a) * .5, 1)).to_track_quat("Z", "Y").to_euler(); p = (c[0] + math.cos(a) * .1, c[1] + math.sin(a) * .1, c[2]); L(p, [(0, 0), (.1, .06), (.135, .25), (.12, .5), (.07, .68), (0, .74)], "cob", 9, [math.degrees(q) for q in rot]); L(p, [(0, -.03), (.13, .05), (.16, .24), (.15, .38)], "leaf_a", 7, [math.degrees(q) for q in rot])
def yucca():
    for x, y in ((-1.0, -.95), (1.05, -.8), (-.95, 1.0), (1.0, 1.05), (.05, .1)):
        h = R.uniform(.9, 1.5); L((x, y, -.1), [(.24, 0), (.17, .25), (.19, h * .6), (.15, h + .1)], "trunk", 9)
        for i in range(24): u = i / 24; leaf((x, y, h - .12 + u * .16), i * 2.4, 1.05 - .35 * u, .12, "yucca_leaf" if i % 5 else "leaf_dry", .35 + 1.5 * u, .5, 3, .2)
        T([(x, y, h), (x + .04, y, h + 1.2)], .045, "stalk", 6)
        for i in range(9): a, z = i * 2.4, h + .55 + i * .08; L((x + .17 * math.cos(a), y + .17 * math.sin(a), z), [(0, -.12), (.1, -.06), (.115, .04), (.06, .14), (0, .16)], "yucca_red", 8)
def herbs():
    for x, y in ROWS:
        x += R.uniform(-.1, .1); y += R.uniform(-.1, .1)
        for k in range(4):
            a, h, d = k * 1.6 + R.uniform(0, 1), R.uniform(1.3, 2.0), R.uniform(.15, .36); q = lambda t: (x + math.cos(a) * d * t, y + math.sin(a) * d * t, h * t - .06); T([q(0), q(.5), q(1)], .03, "stalk", 4)
            for i in range(6): leaf(q(.12 + i * .13), i * 2.4 + k, .36, .11, "leaf_a" if i % 2 else "leaf_b", .8, .7, 2)
            for i in range(9): t = i / 9; b = i * 2.4; e = .2 * (1 - t) + .04; c = q(1); lump((c[0] + e * math.cos(b), c[1] + e * math.sin(b), c[2] - .22 + t * .46), .085, "flower", (1, 1, .9), 1, .3, (0, 0, 0))

VC = [("three", (.75, -1, .55), .85, None), ("front", (.05, -1, .25), .85, None)]
MODELS = {"ChemistryStation": (chemistry, dict(tris=12000, tex=2048, mud=.2, views=VC)), "DewCollector": (dew, dict(tris=6000, tex=1024, mud=.3, views=VC)), "FarmPlot": (plot, dict(tris=4500, tex=1024, mud=.3, views=VC)),
    **{n: (f, dict(tris=t, tex=1024, origin=(0, 0, 0), mud=0, views=VC)) for n, f, t in (("CropSprouts", sprouts, 2500), ("CropCorn", corn, 7000), ("CropYucca", yucca, 6000), ("CropHerbs", herbs, 9000))}}
if __name__ == "__main__": main(MODELS)
