import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
"""First aid, hot food and the fire jar: no medicine, no blood. Built big, shrunk to about 1.6 studs.  -- [Name ...] [--preview]"""
g.OUT = os.path.join(g.HERE, "out", "remade")
IV = [("front", (.5, -1, .7), .8, None), ("side", (1, .2, .5), .8, None)]
def item(name, scale, tris=1500): fin(name, tris, 512, scale=scale, mud=.1, views=IV)
P_ = lambda c, r=.6: ("plain", c, tuple(int(x * .72) for x in c), {"rough": r})
g.MATS.update({"broth": P_((150, 104, 52), .22), "goldsoup": P_((206, 144, 44), .2), "carrot": P_((186, 98, 38), .6), "leaf": P_((84, 104, 52), .8), "potato": P_((190, 170, 122), .7), "nut": P_((126, 82, 48), .6), "almond": P_((166, 118, 72), .7),
    "oat": P_((190, 164, 116), .9), "apricot": P_((198, 118, 44), .55), "raisin": P_((58, 40, 44), .5), "kraft": P_((150, 120, 82), .95), "twine": ("cloth", (142, 118, 80), (100, 80, 52), {}), "fuel": P_((170, 112, 36), .15),
    "filter": ("cloth", (96, 104, 100), (66, 74, 72), {}), "maskcloth": ("cloth", (104, 112, 106), (74, 82, 78), {}), "pot_blue": ("paint", (62, 84, 100), (44, 60, 74), {"rust": .25, "rough": .4}), "pot_cream": ("paint", (176, 168, 146), (144, 136, 114), {"rust": .3, "rough": .4}), "spoon": ("wood", (150, 118, 80), (104, 78, 50), {})})

def ring(r, z, a=0, sx=1, sy=1, n=14): return [(r * sx * math.cos(a + 2 * math.pi * i / n), r * sy * math.sin(a + 2 * math.pi * i / n), z) for i in range(n)]

g.MATS["washed"] = ("cloth", (196, 190, 176), (184, 177, 161), {"clean": 1})
def ClothBandage():
    """folded cloth pads tied with twine, one rolled strip on top"""
    for i in range(5): B((R.uniform(-.05, .05), R.uniform(-.05, .05), .17 + i * .3), (3.2 - i * .06, 2.2, .27), "washed", (0, 0, R.uniform(-4, 4)), bevel=.11)
    sec = []; n = 34
    for i in range(n + 1):
        t = i / n; a = t * 3 * 2 * math.pi; q = .14 + .42 * t; c = (q * math.cos(a), 2.2 + q * math.sin(a)); k = (math.cos(a) * .07, math.sin(a) * .07)
        sec.append([(c[0], -.75, c[1]), (c[0] + k[0], -.75, c[1] + k[1]), (c[0] + k[0], .75, c[1] + k[1]), (c[0], .75, c[1])])
    g.loft(sec, "washed", smooth=50)
    for x in (-.85, .85): g.tube([(x, -1.18, .02), (x, -1.2, 1.4), (x, -1.0, 1.6), (x, 1.0, 1.6), (x, 1.2, 1.4), (x, 1.18, .02)], .055, "twine", 6)
    item("ClothBandage", .5)

def soup(name, pot, liquid, bits):
    g.lathe((0, 0, 0), [(.95, 0), (1.0, .05), (1.35, .5), (1.5, 1.05), (1.52, 1.3), (1.6, 1.34), (1.6, 1.4), (1.5, 1.42), (1.44, 1.3), (1.4, 1.05), (0, 1.04)], pot, 22, smooth=45)
    g.lathe((0, 0, 1.12), [(1.42, 0), (1.42, .02), (0, .03)], liquid, 22, smooth=60)
    for i, (m, s) in enumerate(bits):
        a, q = i * 2.4, .3 + .75 * ((i * .37) % 1); B((q * math.cos(a), q * math.sin(a), 1.15), (s, s * .8, s * .6), m, (R.uniform(-20, 20), R.uniform(-20, 20), R.uniform(0, 90)), bevel=s * .2)
    for s in (-1, 1): g.tube([(s * 1.52, -.3, 1.16), (s * 1.9, -.26, 1.2), (s * 1.98, 0, 1.2), (s * 1.9, .26, 1.2), (s * 1.52, .3, 1.16)], .08, pot, 7)

def HotBroth():
    soup("HotBroth", "pot_blue", "broth", [("carrot", .3), ("potato", .34), ("leaf", .16), ("carrot", .26), ("potato", .3), ("leaf", .2), ("leaf", .14), ("carrot", .24), ("potato", .28)])
    g.tube([(.2, .3, 1.1), (.8, 1.0, 1.6), (1.4, 1.7, 2.15)], .09, "spoon", 8); item("HotBroth", .4, 2200)

def HoneySoup():
    soup("HoneySoup", "pot_cream", "goldsoup", [("oat", .2), ("almond", .18), ("oat", .24), ("apricot", .22), ("oat", .18), ("almond", .2)])
    # honey dipper resting on the rim
    M = [(0.35 + .52 * t, .35 + .52 * t, 1.25 + .55 * t) for t in (0, .5, 1, 1.6, 2.2)]; g.tube(M, .07, "spoon", 8)
    for i in range(4): t = -.1 + i * .16; g.lathe((.35 + .52 * t, .35 + .52 * t, 1.25 + .55 * t), [(0, -.05), (.24, -.04), (.24, .04), (0, .05)], "spoon", 12, (-38, 38, 0), smooth=40)
    item("HoneySoup", .4, 2200)

def DustMask():
    """cloth half mask with two round side filters and head straps"""
    g.lathe((0, 0, 1.1), [(1.22, 0), (1.2, .22), (1.0, .62), (.66, .92), (.3, 1.04), (0, 1.06)], "maskcloth", 22, (90, 0, 0), smooth=60)
    g.lathe((0, 0, 1.1), [(1.12, .02), (0, .05)], "filter", 22, (90, 0, 0), smooth=60)
    g.tube([(x, 0, 1.1 + z) for x, z, _ in ring(1.22, 0, n=20)], .07, "webbing", 6, True); B((0, -1.02, 1.62), (.16, .2, .5), "tin", (38, 0, 0), bevel=.04)
    for s in (-1, 1):
        g.lathe((s * .72, -.62, .86), [(.42, 0), (.46, .05), (.46, .34), (.4, .4), (0, .4)], "plastic", 16, (90, 0, s * 42), smooth=40)
        for i in range(3): g.lathe((s * (.72 + .3 * .67 * (1 + i * .12)), -.62 - .3 * .74 * (1 + i * .12) , .86), [(.36 - i * .1, 0), (.36 - i * .1, .1), (0, .1)], "filter", 14, (90, 0, s * 42), smooth=40)
        g.tube([(s * 1.2, .02, 1.5), (s * 1.35, .7, 1.75), (s * .9, 1.5, 1.9), (0, 1.75, 1.92)], .08, "webbing", 6); g.tube([(s * 1.2, .02, .75), (s * 1.3, .7, .6), (s * .85, 1.45, .5), (0, 1.7, .48)], .08, "webbing", 6)
    item("DustMask", .5, 2600)

def TrailMix():
    """open paper sack, top rolled down, heaped with nuts, oats and dried fruit"""
    def sq(h, w, d, z): return [(w * (abs(math.cos(a)) ** .45) * (1 if math.cos(a) > 0 else -1), d * (abs(math.sin(a)) ** .45) * (1 if math.sin(a) > 0 else -1), z + .04 * math.sin(a * 5 + h * 3)) for a in (2 * math.pi * (i + .5) / 20 for i in range(20))]
    g.loft([sq(0, .95, .62, .04), sq(1, 1.0, .68, .7), sq(2, 1.02, .74, 1.4), sq(3, 1.05, .8, 2.0)], "kraft", smooth=50)
    ob = [sq(3, 1.05, .8, 2.0)]; g.tube(ob[0], .12, "kraft", 7, True); g.lathe((0, 0, 1.75), [(1.0, 0), (.8, .16), (.4, .28), (0, .32)], "oat", 16, squash=.76, smooth=60)
    for i in range(34):
        a, q = i * 2.39996, .9 * math.sqrt((i + .5) / 34); m, s = (("nut", .2), ("almond", .22), ("apricot", .24), ("raisin", .13), ("oat", .15))[i % 5]
        rock((q * math.cos(a), q * .72 * math.sin(a), 2.08 - .3 * q * q + R.uniform(0, .06)), s, m, sub=1, flat=.65, rough=.2)
    item("TrailMix", .66, 3400)

def FireJar():
    """squat preserving jar of fuel with a cloth wick through the lid, wrapped in wire"""
    g.lathe((0, 0, 0), [(.9, 0), (1.05, .08), (1.08, .25), (1.08, 1.7), (.98, 1.95), (.82, 2.05), (.82, 2.2)], "fuel", 20, smooth=45); g.lathe((0, 0, 2.12), [(.9, 0), (.92, .06), (.92, .3), (.86, .36), (0, .37)], "tin", 20, smooth=40)
    for z in (.5, 1.45): g.tube(ring(1.11, z, n=18), .045, "steel", 6, True)
    for i in range(4): a = i * math.pi / 2 + .4; g.tube([(1.12 * math.cos(a), 1.12 * math.sin(a), .5), (1.12 * math.cos(a), 1.12 * math.sin(a), 1.45), (.94 * math.cos(a), .94 * math.sin(a), 2.2)], .035, "steel", 5)
    g.tube([(0, 0, 2.4), (.05, .02, 2.7), (.2, 0, 2.95), (.45, -.05, 3.0), (.7, -.1, 2.82)], .17, "gauze", 8); g.tube([(.62, -.08, 2.9), (.84, -.12, 2.66), (.9, -.14, 2.45)], .12, "bake", 7)
    item("FireJar", .5)

def FirstAidCabinet():
    """Origin = bottom centre of the back, wall at y=0. Open shelves: rolled bandages, folded cloth, tape and a kit tin"""
    W, H, D, m = 1.7, 2.1, .55, "enamel"
    for s in (-1, 1): B((s * (W / 2 - .03), -D / 2, H / 2), (.06, D, H), m, grain="Z", bevel=.015)
    for z in (.03, H - .03): B((0, -D / 2, z), (W - .02, D, .06), m, bevel=.015)
    B((0, -.03, H / 2), (W - .06, .05, H - .06), m); frame((0, -D + .02, H / 2), (W + .08, H + .08), .09, "chrome", depth=.06, bevel=.015)
    for z in (.72, 1.38): B((0, -.26, z), (W - .1, .42, .045), m, bevel=.008)
    def roll(x, z, r=.13, w=.34): g.lathe((x, -.27 + w / 2, z + r), [(.04, 0), (r, 0), (r, w), (.04, w)], "gauze", 14, (90, 0, 0), smooth=40)
    for x, z in ((-.6, .745), (-.32, .745), (-.46, .97), (.62, 1.405), (.36, 1.405)): roll(x, z)
    for i in range(4): B((.38, -.26, .79 + i * .085), (.62, .34, .075), ("gauze", "cloth", "gauze", "blanket")[i], (0, 0, R.uniform(-4, 4)), bevel=.03)
    for i in range(3): B((-.42, -.26, 1.45 + i * .085), (.58, .34, .075), ("cloth", "gauze", "cloth")[i], (0, 0, R.uniform(-4, 4)), bevel=.03)
    B((-.3, -.27, .28), (.82, .36, .42), "metal_red", (0, 0, 3), bevel=.03); B((-.3, -.27, .44), (.84, .38, .03), "tin", (0, 0, 3), bevel=.008); g.tube([(-.46, -.27, .5), (-.44, -.27, .58), (-.16, -.27, .58), (-.14, -.27, .5)], .022, "tin", 6)
    for z in (.065, .2): g.lathe((.48, -.28, z), [(.1, 0), (.2, 0), (.2, .12), (.1, .12)], "tape", 16, smooth=40)
    fin("FirstAidCabinet", 2600, 1024, views=[("front", (.35, -1, .15), .8, None)], mud=0)

run_main(globals())
