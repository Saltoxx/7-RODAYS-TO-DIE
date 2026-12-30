"""Small items of the farming, hunting, cooking and breaching update: food, crops, seeds, ammunition and parts. Built big, shrunk to about 1.6 studs.  -- [Name ...] [--preview]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from interior_kit import *
g.OUT = os.path.join(g.HERE, "out", "remade")
P_ = lambda c, r=.6, k=.72: ("plain", c, tuple(int(x * k) for x in c), {"rough": r})
g.MATS.update({"meat": P_((166, 52, 48), .35), "meat_dk": P_((122, 34, 34), .4), "fat": P_((224, 196, 176), .45), "bonew": P_((216, 204, 176), .6), "seared": P_((116, 62, 36), .5, .5), "charline": P_((44, 28, 20), .7), "boiled": P_((168, 116, 86), .4), "brothy": P_((176, 126, 62), .15), "carrot": P_((196, 102, 38)), "herb": P_((92, 120, 52), .8), "potato": P_((200, 178, 124), .7),
    "cob": P_((232, 190, 62), .4), "cob2": P_((208, 158, 44), .4), "husk": P_((132, 154, 72), .8), "husk2": P_((162, 170, 98), .85), "silk": P_((150, 98, 52), .9), "yskin": P_((188, 74, 98), .4), "yskin2": P_((214, 122, 120), .45), "yflesh": P_((240, 208, 206), .4), "seed_d": P_((40, 30, 28), .5), "stem": P_((112, 132, 66), .75), "flower": P_((236, 184, 40), .8), "tea": P_((206, 138, 36), .12), "twine": ("cloth", (150, 126, 86), (106, 84, 54), {}),
    "hide": P_((132, 84, 50), .62), "hide_in": P_((176, 136, 96), .85), "kraft": P_((158, 128, 88), .95), "lbl_corn": P_((230, 188, 60), .8, .85), "lbl_yucca": P_((204, 84, 108), .8, .85), "lbl_herb": P_((112, 156, 66), .8, .85), "ink": P_((50, 42, 34), .9), "cream": P_((212, 200, 170), .8),
    "iron": ("metal", (66, 66, 68), (44, 44, 47), {"rust": .15, "rough": .55}), "brass": ("metal", (176, 134, 66), (124, 90, 42), {"rust": 0, "rough": .34}), "lead": ("metal", (120, 112, 104), (84, 78, 74), {"rust": 0, "rough": .5}), "olive": ("paint", (86, 96, 56), (60, 68, 40), {"rust": .15}), "yellowp": ("paint", (206, 162, 44), (160, 122, 32), {"rust": .15}), "c4": P_((196, 178, 132), .75), "red": P_((178, 40, 30), .4), "green_led": P_((110, 230, 90), .3), "wireblue": P_((44, 82, 150), .5), "screen": P_((30, 44, 34), .2), "digit": P_((255, 70, 40), .3), "blackp": P_((40, 40, 42), .55),
    "clay": P_((170, 104, 70), .85, .6), "glowmetal": P_((255, 150, 44), .3, .8), "ember": P_((255, 112, 30), .5, .55), "charred": P_((36, 30, 27), .95), "steelp": ("metal", (138, 140, 142), (98, 100, 103), {"rust": .05, "rough": .4}), "cementbag": P_((170, 164, 148), .95), "cement": P_((150, 150, 146), .98), "chestred": ("paint", (166, 48, 34), (118, 32, 24), {"rust": .25}), "enamel_k": ("paint", (50, 54, 60), (34, 37, 42), {"rust": .16, "rough": .35}), "rubberg": P_((52, 50, 48), .8), "teal": P_((56, 108, 106), .7)})
IV = [("front", (.5, -1, .7), .8, None), ("side", (1, .2, .5), .8, None)]
def item(name, scale, tris=2000): fin(name, tris, 512, scale=scale, mud=.05, views=IV)
C_, S_, pi = math.cos, math.sin, math.pi
def ring(r, z, sx=1, sy=1, n=16): return [(r * sx * C_(2 * pi * i / n), r * sy * S_(2 * pi * i / n), z) for i in range(n)]
def L(c, p, m, n=16, rot=(0, 0, 0), s=45, **k): return g.lathe(c, p, m, n, rot, smooth=s, **k)
def T(p, r, m, n=7, c=False): return g.tube(p, r, m, n, c)
def slab(pts, z0, h, mat, edge=None, wob=.05, dome=.12):
    """thick rounded slice: outline [(x, y)], with a rim of another material"""
    N, sec = len(pts), []
    for k, zz in ((.72, 0), (.95, .1), (1, .35), (1, .65), (.95, .9), (.72, 1), (.3, 1 + dome)): sec.append([(x * k, y * k, z0 + h * zz + wob * noise.noise((x * 1.7, y * 1.7, 4 + zz))) for x, y in pts])
    o = g.loft(sec, mat, smooth=60)
    if edge:
        m = g.material(edge); o.data.materials.append(m)
        for f in o.data.polygons:
            c = f.center; rr = max(math.hypot(x, y) for x, y in pts)
            if abs(f.normal.z) < .75: f.material_index = 1
    return o
def turn(n, loc=(0, 0, 0), rot=(0, 0, 0)): move(g.pieces[n:], TR(loc, rot))

STEAK = [(1.5, .1), (1.35, .7), (.8, 1.0), (.1, .95), (-.6, 1.05), (-1.25, .75), (-1.5, .1), (-1.2, -.55), (-.5, -.7), (.2, -.95), (1.0, -.8)]
def RawMeat():
    slab(STEAK, .02, .55, "meat", "fat"); slab([(x * .42 - .55, y * .4 + .2) for x, y in STEAK], .42, .26, "meat_dk", None); T([(.2, -.6, .62), (.5, -.1, .66), (.45, .4, .64), (.8, .7, .58)], .07, "fat", 6); T([(-.95, .5, .62), (-.3, .62, .68), (.1, .55, .65)], .055, "fat", 6)
    n = len(g.pieces); L((0, 0, 0), [(0, 0), (.34, .02), (.36, .5), (0, .52)], "bonew", 12); L((0, 0, 0), [(.19, .5), (.17, .54), (0, .54)], "meat_dk", 10); turn(n, (.72, .2, .12)); item("RawMeat", .5, 1800)
def GrilledMeat():
    slab(STEAK, .02, .6, "seared", "seared"); n = len(g.pieces); L((0, 0, 0), [(0, 0), (.34, .02), (.36, .54), (0, .56)], "bonew", 12); turn(n, (.72, .2, .14))
    for i in range(6): x = -1.15 + i * .42; q = 1 - (x / 1.65) ** 2; B((x, .02, .6 + .06 * q), (.1, 1.12 * math.sqrt(max(.1, q)), .12), "charline", (0, 0, -24), bevel=.03)
    for i in range(5): a = i * 2.4; B((.5 * C_(a) - .2, .4 * S_(a), .7), (.2, .09, .03), "herb", (0, 0, i * 50), bevel=.01)
    item("GrilledMeat", .5, 1800)
def BoiledMeat():
    L((0, 0, 0), [(.8, 0), (.86, .06), (1.35, .55), (1.52, .85), (1.55, .9), (1.48, .92), (1.3, .62), (0, .6)], "enamel_k", 22); L((0, 0, .72), [(1.38, 0), (0, .02)], "brothy", 22, s=60)
    n = len(g.pieces); slab([(x * .62, y * .72) for x, y in STEAK], 0, .5, "boiled", "boiled"); turn(n, (-.15, .1, .62), (8, -6, 20)); n = len(g.pieces); slab([(x * .4, y * .5) for x, y in STEAK], 0, .4, "boiled", "fat"); turn(n, (.6, -.45, .68), (-10, 8, 80))
    for i, (m, s) in enumerate((("carrot", .3), ("potato", .34), ("carrot", .26), ("herb", .14), ("potato", .3), ("herb", .16), ("carrot", .28), ("herb", .12))): a = i * 2.4 + .8; q = .7 + .35 * ((i * .37) % 1); B((q * C_(a), q * S_(a), .78), (s, s * .8, s * .6), m, (R.uniform(-20, 20), R.uniform(-20, 20), R.uniform(0, 90)), bevel=s * .2)
    item("BoiledMeat", .5, 2600)
def leafsheath(a, length, w, m, out=.5, tip=.3):
    d = Vector((C_(a), S_(a), 0)); s = Vector((-d.y, d.x, 0)); sec = []
    for i in range(7):
        t = i / 6; q = w * S_(pi * (.18 + .82 * t)) ** .8 + .01; r = .36 + .16 * S_(pi * t * .6) + out * max(0, t - .35) ** 1.5 * 2; c = d * r + Vector((0, 0, length * t - tip * max(0, t - .6)))
        sec.append([tuple(c - s * q - d * q * .45), tuple(c + d * .03), tuple(c + s * q - d * q * .45), tuple(c - d * .03)])
    g.loft(sec, m, smooth=60)
def CornEar():
    n = len(g.pieces); prof = lambda t: .42 * min(1, (1 - t) * 3.2 + .22) * (.86 + .14 * min(1, t * 5)); L((0, 0, 0), [(prof(i / 8) * .9, i / 8 * 2.9) for i in range(9)] + [(0, 2.95)], "cob2", 12)
    for j in range(19):
        t = (j + .5) / 19.5
        for i in range(12):
            if j < 5 and i % 12 in (3, 4, 5, 6, 7, 8, 9): continue
            a = 2 * pi * i / 12; q = prof(t); g.box((q * C_(a), q * S_(a), t * 2.9), (.15, .19 * q / .42 + .02, .145), "cob" if (i * 7 + j * 3) % 5 else "cob2", (0, 0, math.degrees(a)), bevel=.0)
    for i in range(6): leafsheath(i * pi / 3 + .3, 2.3 if i % 2 else 1.8, .34, "husk" if i % 2 else "husk2", .55 if i % 3 else .8)
    L((0, 0, -.5), [(.13, 0), (.16, .1), (.3, .5), (0, .55)], "husk", 8); [T([(0, 0, 2.85), (.1 * C_(i * 1.3), .1 * S_(i * 1.3), 3.15), (.3 * C_(i * 1.3), .3 * S_(i * 1.3), 3.3)], .025, "silk", 4) for i in range(6)]
    turn(n, (0, 1.3, .55), (84, 0, 12)); item("CornEar", .5, 5000)
def YuccaFruit():
    def fruit(loc, rot, k=1): n = len(g.pieces); L((0, 0, 0), [(0, 0), (.4, .05), (.72, .35), (.86, .85), (.78, 1.35), (.52, 1.7), (.3, 1.82), (.3, 1.92), (.2, 1.86), (0, 1.8)], "yskin", 14, s=60, jitter=.03); [g.box((.84 * k_ * C_(a), .84 * k_ * S_(a), z), (.12, .12, .1), "yskin2", (0, 0, math.degrees(a)), bevel=.03) for z, k_ in ((.5, .92), (.95, 1.0), (1.4, .86)) for a in [i * pi / 3 + z for i in range(6)]]; [T([(.24 * C_(i * 1.05), .24 * S_(i * 1.05), 1.86), (.36 * C_(i * 1.05), .36 * S_(i * 1.05), 2.05)], .035, "stem", 4) for i in range(6)]; move(g.pieces[n:], TR(loc, rot) @ Matrix.Scale(k, 4))
    fruit((-.75, .35, .05), (0, -4, 0)); fruit((1.55, .9, .72), (4, -84, 24), .9)
    n = len(g.pieces); L((0, 0, 0), [(0, 0), (.4, .05), (.7, .35), (.8, .72), (.78, .74), (0, .76)], "yskin", 16, s=60); L((0, 0, .74), [(.72, 0), (.68, .03), (0, .04)], "yflesh", 16); [B((.42 * q * C_(i * 2.4), .42 * q * S_(i * 2.4), .79), (.08, .11, .04), "seed_d", (0, 0, i * 140), bevel=.02) for i in range(16) for q in (.35 + i / 14,)]; turn(n, (.35, -.95, .02), (22, 0, 0)); item("YuccaFruit", .5, 3000)
def bunch(n_, L_, spread):
    for i in range(n_):
        a, d = i * 2.4, spread * math.sqrt((i + .5) / n_); l = L_ * R.uniform(.85, 1.1); q = lambda t: (C_(a) * d * (.12 + max(0, t - .3) * 1.5), S_(a) * d * (.12 + max(0, t - .3) * 1.5), l * t); T([q(0), q(.3), q(.65), q(1)], .035, "stem", 5)
        for k in range(4): c = q(.42 + k * .13); b = k * 2.4 + i; g.prism(c, [(0, -.07), (.42, 0), (0, .07)], .02, "herb", (R.uniform(20, 70), R.uniform(-30, 30), math.degrees(b)), 0)
        for k in range(8): c = q(1); t = k / 8; b = k * 2.4; e = .2 * (1 - t) + .03; rock((c[0] + e * C_(b), c[1] + e * S_(b), c[2] - .25 + t * .55), .095, "flower", sub=1, flat=.9, rough=.2)
def GoldenrodHerbs():
    n = len(g.pieces); bunch(9, 2.7, .62); [T(ring(.2 + .015 * k, .72 + k * .07, n=12), .045, "twine", 5, True) for k in range(4)]; T([(.2, 0, .8), (.5, .2, .62), (.62, .1, .35)], .035, "twine", 5); turn(n, (0, 1.3, .55), (80, 0, 14)); item("GoldenrodHerbs", .5, 5000)
def GoldenrodTea():
    L((0, 0, 0), [(.7, 0), (.76, .05), (.82, .3), (.84, 1.3), (.88, 1.36), (.82, 1.4), (.76, 1.3), (.74, 1.12), (0, 1.1)], "cream", 22); L((0, 0, 1.12), [(.76, 0), (0, .02)], "tea", 22, s=60); L((0, 0, .1), [(.835, 0), (.845, .02), (.845, .16), (.835, .18)], "teal", 22)
    T([(.82, 0, 1.12), (1.22, 0, 1.12), (1.36, 0, .8), (1.22, 0, .45), (.82, 0, .4)], .1, "cream", 8)
    for i in range(7): a = i * 2.4; q = .5 * math.sqrt((i + .5) / 7); rock((q * C_(a), q * S_(a), 1.16), .09, "flower", sub=1, flat=.7, rough=.2)
    g.prism((-.2, .25, 1.16), [(0, -.12), (.5, 0), (0, .12)], .03, "herb", (90, 0, 40), 0); T([(-.6, -.35, 1.2), (-.85, -.5, 1.45), (-.95, -.62, 1.1), (-.96, -.66, .8)], .02, "twine", 4); B((-.98, -.68, .66), (.34, .04, .36), "husk2", (0, 0, 55), bevel=.01); item("GoldenrodTea", .6, 2400)
def LeatherHide():
    for i in range(3):
        o = [(1.6 * (abs(C_(a)) ** .55) * (1 if C_(a) > 0 else -1) * R.uniform(.94, 1.03), 1.05 * (abs(S_(a)) ** .55) * (1 if S_(a) > 0 else -1) * R.uniform(.94, 1.03)) for a in [2 * pi * k / 18 for k in range(18)]]; slab([(x * (1 - i * .03), y * (1 - i * .03)) for x, y in o], i * .26, .24, "hide", "hide_in" if i % 2 else "hide", .06, .05)
    n = len(g.pieces); sec = []; N = 30
    for i in range(N + 1): t = i / N; a = t * 2.6 * 2 * pi; q = .1 + .36 * t; k = (C_(a) * .06, S_(a) * .06); sec.append([(-1.35, q * C_(a), q * S_(a)), (-1.35, q * C_(a) + k[0], q * S_(a) + k[1]), (1.35, q * C_(a) + k[0], q * S_(a) + k[1]), (1.35, q * C_(a), q * S_(a))])
    g.loft(sec, "hide", smooth=50); [T([(x, .5 * C_(a), .5 * S_(a)) for a in [i * pi / 6 for i in range(12)]], .045, "twine", 5, True) for x in (-.7, .7)]; turn(n, (0, .05, 1.27), (0, 0, 7)); item("LeatherHide", .5, 2600)
def packet(name, lbl, art):
    n = len(g.pieces); B((0, 0, 1.0), (1.5, .3, 2.0), "kraft", bevel=.09, jitter=.02); B((0, 0, 2.04), (1.5, .16, .34), "kraft", bevel=.03); B((0, -.03, 1.93), (1.54, .34, .05), "twine", bevel=.01); B((0, -.155, 1.0), (1.2, .03, 1.5), "cream", bevel=0); B((0, -.172, 1.6), (1.2, .03, .3), lbl, bevel=0); [B((x, -.19, 1.6), (.13, .02, .16), "ink", bevel=0) for x in (-.36, -.18, 0, .18, .36)]; B((0, -.172, .36), (1.2, .03, .16), lbl, bevel=0); art(); turn(n, (0, 0, .02), (-14, 0, 0))
def loose(m, k): [rock((R.uniform(-.75, .75), -.75 - R.uniform(0, .5), .07), k * R.uniform(.8, 1.2), m, sub=1, flat=.6, rough=.15) for _ in range(9)]
def CornSeeds():
    packet("CornSeeds", "lbl_corn", lambda: (L((0, -.19, .56), [(0, 0), (.17, .1), (.21, .35), (.13, .72), (0, .84)], "cob", 10, squash=.3), [g.prism((s * .16, -.2, .72), [(0, -.24), (.2, .1), (.12, .4), (-.04, .1)], .03, "husk", (0, s * 14, 0), 0) for s in (1, -1)])); loose("cob", .1); item("CornSeeds", .5, 1600)
def YuccaSeeds():
    packet("YuccaSeeds", "lbl_yucca", lambda: (L((0, -.19, .6), [(0, 0), (.2, .08), (.27, .3), (.18, .56), (0, .62)], "yskin", 10, squash=.3), [g.prism((s * .14, -.2, 1.22), [(0, -.06), (.24, .1), (0, .06)], .03, "stem", (0, s * -30, 0), 0) for s in (1, -1)])); loose("seed_d", .09); item("YuccaSeeds", .5, 1600)
def HerbSeeds():
    packet("HerbSeeds", "lbl_herb", lambda: (T([(0, -.2, .52), (0, -.2, 1.0)], .03, "stem", 5), [rock((.16 * C_(i * 2.4) * (i / 9) ** .5, -.2, 1.08 + .2 * S_(i * 2.4) * (i / 9) ** .5), .075, "flower", sub=1, flat=.6, rough=.1) for i in range(9)], [g.prism((0, -.2, .66 + i * .12), [(0, -.05), (.26, .08), (0, .05)], .02, "herb", (0, 180 * (i % 2), 0), 0) for i in range(3)])); loose("stem", .075); item("HerbSeeds", .5, 1800)

def Ammo44():
    B((0, .35, .42), (2.1, 1.3, .8), "olive", bevel=.03); B((0, .35, .82), (1.96, 1.16, .06), "ink", bevel=0); B((0, 1.12, 1.15), (2.1, .06, 1.2), "olive", (-28, 0, 0), bevel=.02); B((0, -.315, .42), (1.5, .02, .5), "cream", bevel=0); [B((x, -.33, .44), (.12, .02, .26), "red", bevel=0) for x in (-.4, -.2, .1, .3)]
    shot = lambda c, rot=(0, 0, 0): L(c, [(.13, 0), (.13, .05), (.115, .07), (.115, .62), (.1, .66), (.1, .74), (.075, .88), (0, .92)], "brass", 10, rot)
    def two(c, rot=(0, 0, 0)):
        o = shot(c, rot); o.data.materials.append(g.material("lead"))
        for f in o.data.polygons:
            if f.center.z > .645: f.material_index = 1
    [two((-.77 + i * .31, -.0 + j * .35, .3)) for i in range(6) for j in range(3)]; two((-.5, -.75, .13), (90, 0, 60)); two((.35, -.9, .13), (90, 0, -35)); two((.75, -.65, 0)); item("Ammo44", .5, 5200)
def HERocket():
    n = len(g.pieces); L((0, 0, 0), [(.2, 0), (.24, .05), (.24, .9), (.3, 1.0), (.3, 1.6), (.5, 2.0), (.54, 2.2), (.54, 2.5), (.36, 3.2), (.16, 3.6), (.12, 3.78), (0, 3.8)], "olive", 18); L((0, 0, 2.24), [(.545, 0), (.55, .02), (.55, .16), (.545, .18)], "yellowp", 18); L((0, 0, 1.15), [(.305, 0), (.31, .02), (.31, .1), (.305, .12)], "yellowp", 16); L((0, 0, 3.5), [(.21, 0), (.17, .16), (.13, .3), (0, .32)], "brass", 12); L((0, 0, -.12), [(.16, .14), (.24, 0), (.2, 0), (0, .1)], "iron", 14)
    for i in range(4): o = g.prism((0, 0, 0), [(.2, .05), (.62, -.1), (.62, .35), (.22, .85)], .045, "iron", (0, 0, i * 90 + 45), .01)
    turn(n, (0, 1.7, .56), (88, 0, 10)); item("HERocket", .5, 2200)
def TimedCharge():
    for i in range(3): B((-.72 + i * .72, 0, .38), (.68, 2.0, .7), "c4", bevel=.06, jitter=.01); B((-.72 + i * .72, -.35, .74), (.4, .5, .01), "ink", bevel=0)
    for y in (-.7, .72): B((0, y, .38), (2.26, .2, .78), "blackp", bevel=.02)
    B((0, .05, .92), (1.25, .95, .36), "blackp", bevel=.05); B((0, -.02, 1.11), (.92, .42, .03), "screen", bevel=0)
    for k, segs in enumerate(("abcdefg"[:0] + "abcdef", "abcdef", "abgcd")):
        x = -.27 + k * .27
        for s in segs: dx, dy, h = {"a": (0, .13, 1), "b": (.065, .065, 0), "c": (.065, -.065, 0), "d": (0, -.13, 1), "e": (-.065, -.065, 0), "f": (-.065, .065, 0), "g": (0, 0, 1)}[s]; B((x + dx, -.02 + dy, 1.135), (.12 if h else .03, .03 if h else .11, .015), "digit", bevel=0)
    [L((-.4 + i * .2, .36, 1.1), [(.06, 0), (.06, .05), (0, .06)], m, 8) for i, m in enumerate(("red", "green_led", "steelp", "steelp"))]
    T([(.55, .3, 1.0), (.95, .5, 1.05), (1.0, .8, .75), (.72, .9, .45)], .045, "red", 6); T([(-.55, .3, 1.0), (-.9, .45, 1.1), (-1.0, .85, .8), (-.72, .92, .5)], .045, "wireblue", 6); T([(.3, .52, 1.0), (.2, .85, 1.1), (.05, 1.0, .7), (0, .95, .45)], .045, "yellowp", 6); T([(.5, .4, 1.05), (.52, .42, 1.8)], .025, "steelp", 5); L((.52, .42, 1.78), [(.05, 0), (.05, .06), (0, .08)], "red", 6)
    item("TimedCharge", .5, 3000)
def ConcreteMix():
    def sq(w, d, z, j=0): return [(w * (abs(C_(a)) ** .4) * (1 if C_(a) > 0 else -1), d * (abs(S_(a)) ** .4) * (1 if S_(a) > 0 else -1), z + j * S_(a * 5)) for a in (2 * pi * (i + .5) / 24 for i in range(24))]
    g.loft([sq(1.1, .55, .02), sq(1.25, .72, .2), sq(1.28, .78, 1.1), sq(1.2, .7, 1.8), sq(1.12, .62, 2.1, .05), sq(1.2, .72, 2.35, .09), sq(1.12, .64, 2.33, .09), sq(1.04, .56, 2.0, .04), sq(.6, .3, 2.02), sq(.1, .05, 2.08)], "cementbag", smooth=50)
    rock((0, 0, 2.02), .62, "cement", rot=(0, 0, 0), sub=2, flat=.45, rough=.35); B((0, -.785, 1.05), (1.7, .04, 1.15), "teal", (1, 0, 0), bevel=0); B((0, -.8, 1.3), (1.4, .03, .3), "cream", (1, 0, 0), bevel=0); [B((-.5 + i * .25, -.82, 1.3), (.16, .02, .18), "ink", bevel=0) for i in range(5)]; g.prism((0, -.81, .8), [(-.34, -.2), (.34, -.2), (0, .3)], .03, "cream", (0, 0, 0), 0)
    for i in range(12): rock((R.uniform(-1.2, 1.5), -1.1 - R.uniform(0, .5), .06), R.uniform(.06, .17), "cement", sub=1, flat=.6)
    rock((.9, -1.15, .0), .5, "cement", rot=(0, 0, 0), sub=2, flat=.45, rough=.4); n = len(g.pieces); T([(0, 0, 0), (0, 0, 1.1)], .08, "kraft", 8); g.prism((0, 0, -.55), [(-.32, .6), (.32, .6), (.26, 0), (0, -.45), (-.26, 0)], .05, "steelp", (0, 0, 0), .01); turn(n, (.55, -.1, 2.5), (14, 24, 0)); item("ConcreteMix", .5, 3400)
def Lockpick():
    n = len(g.pieces); B((0, 0, .1), (2.5, 1.5, .1), "hide", (0, 0, 0), bevel=.04, jitter=.03); B((0, -.42, .17), (2.44, .6, .06), "hide_in", bevel=.02)
    def pick(x, tip, h): B((x, -.42, .24), (.2, 1.0, .07), h, bevel=.03); B((x, .42, .24), (.075, .9, .05), "steelp", bevel=.01); T([(x + a, .82 + b, .24) for a, b in tip], .035, "steelp", 5)
    pick(-.95, [(0, 0), (0, .16), (.1, .28)], "blackp"); pick(-.55, [(0, 0), (.06, .08), (-.04, .16), (.06, .24), (0, .32)], "red"); pick(-.15, [(0, 0), (0, .2), (-.1, .3), (-.02, .36)], "blackp"); pick(.25, [(0, 0), (.1, .12), (0, .26)], "blackp"); pick(.6, [(0, 0), (0, .3)], "teal")
    T([(1.0, -.75, .24), (1.0, .7, .24), (1.05, .8, .24), (1.3, .8, .24)], .05, "steelp", 6); [T([(x, -.6, .2), (x + .02, -.62, .2)], .02, "twine", 4) for x in (-.75, -.35, .05, .43, .8)]; B((0, -.2, .29), (2.46, .1, .03), "twine", bevel=0); item("Lockpick", .55, 2400)
def RepairKit():
    B((0, 0, .52), (2.4, 1.25, 1.0), "chestred", bevel=.06); B((0, 0, 1.12), (2.44, 1.3, .24), "chestred", bevel=.08); B((0, -.64, 1.0), (2.46, .04, .05), "blackp", bevel=0); [B((x, -.67, .98), (.26, .08, .34), "steelp", bevel=.02) for x in (-.75, .75)]; T([(-.55, 0, 1.22), (-.5, 0, 1.6), (.5, 0, 1.6), (.55, 0, 1.22)], .08, "blackp", 8)
    B((0, -.645, .5), (.85, .03, .6), "cream", bevel=0); n = len(g.pieces); g.prism((0, 0, 0), [(-.09, -.3), (.09, -.3), (.09, .06), (.2, .16), (.2, .34), (.08, .24), (-.08, .24), (-.2, .34), (-.2, .16), (-.09, .06)], .04, "red", (0, 0, 0), 0); turn(n, (0, -.67, .48), (0, 38, 0)); [B((x, y, .52), (.1, .1, 1.04), "steelp", bevel=.02) for x in (-1.19, 1.19) for y in (-.62, .62)]
    L((.72, .15, 1.24), [(.24, 0), (.42, 0), (.42, .26), (.24, .26), (.24, 0)], "tin", 18); n = len(g.pieces); g.prism((0, 0, 0), [(-.13, -.9), (.13, -.9), (.13, .55), (.3, .75), (.3, 1.1), (.13, .9), (-.13, .9), (-.3, 1.1), (-.3, .75), (-.13, .55)], .1, "steelp", (90, 0, 0), .03); turn(n, (-.1, -1.05, .06), (0, 0, 80)); item("RepairKit", .5, 2400)
def CookingPot():
    L((0, 0, .18), [(.6, 0), (1.05, .1), (1.3, .5), (1.34, 1.0), (1.2, 1.35), (1.24, 1.42), (1.34, 1.46), (1.32, 1.54), (1.18, 1.52), (1.1, 1.34), (1.2, .95), (1.1, .45), (0, .24)], "iron", 24); [T([(1.0 * C_(a), 1.0 * S_(a), .36), (1.12 * C_(a), 1.12 * S_(a), 0)], .13, "iron", 7) for a in (.5, 2.6, 4.7)]; [L((0, 0, .18 + z), [(r, 0), (r + .03, .03), (r, .06)], "iron", 24) for z, r in ((.62, 1.32), (.95, 1.335))]
    [T([(s * 1.22, 0, 1.5), (s * 1.42, 0, 1.6), (s * 1.42, 0, 1.75), (s * 1.24, 0, 1.76), (s * 1.22, 0, 1.5)], .06, "iron", 6) for s in (1, -1)]; T([(s * 1.36, 0, 1.68 + z) if 0 else (1.36 * C_(a), .25 * S_(a), 1.68 + 1.15 * S_(a)) for a in [pi * i / 12 for i in range(13)] for s, z in ((1, 0),)], .055, "steelp", 7); L((0, .25, 2.76), [(.12, -.4), (.14, 0), (.12, .4)], "varnish", 8, (0, 90, 0))
    T([(.3, -.3, .9), (.75, -.75, 1.9), (1.05, -1.05, 2.5)], .08, "varnish", 7); item("CookingPot", .46, 2800)
def Crucible():
    L((0, 0, 0), [(.7, 0), (.8, .06), (1.02, .7), (1.14, 1.5), (1.16, 1.75), (1.1, 1.8), (.96, 1.78), (.92, 1.5), (0, 1.42)], "clay", 22); L((0, 0, 1.52), [(.95, 0), (0, .03)], "glowmetal", 22, s=60); [rock((.5 * C_(i * 2.1), .5 * S_(i * 2.1), 1.55), .2, "charred", sub=1, flat=.4) for i in range(4)]; g.prism((0, -1.1, 1.72), [(-.28, .1), (.28, .1), (.0, -.22)], .3, "clay", (0, 0, 0), .03)
    for z, r in ((.5, 1.0), (1.2, 1.13)): L((0, 0, z), [(r - .03, 0), (r + .05, .02), (r + .07, .18), (r - .01, .2)], "iron", 22)
    for s in (1, -1): B((s * 1.15, 0, .92), (.1, .22, .95), "iron", (0, s * 7, 0), bevel=.02); T([(s * 1.18, 0, 1.3), (s * 1.6, 0, 1.34), (s * 2.0, 0, 1.36)], .09, "iron", 8); L((s * 2.0, 0, 1.36), [(.13, -.3), (.15, 0), (.13, .3)], "varnish", 8, (0, 90, 0))
    T([(-.7, -1.02, 1.3), (-.72, -1.04, .9)], .06, "glowmetal", 6); item("Crucible", .46, 2600)
def ModBurningShaft():
    n = len(g.pieces); L((0, 0, 0), [(.24, 0), (.26, .06), (.26, 2.5), (.22, 2.6), (0, 2.6)], "iron", 14); [L((0, 0, z), [(.34, 0), (.38, .04), (.38, .2), (.34, .24)], "steelp", 14) for z in (.1, 2.25)]
    P = [(.33 * C_(i * .55), .33 * S_(i * .55), .45 + i * .034) for i in range(50)]; T(P, .06, "ember", 6); [T([(.4 * C_(a), .4 * S_(a), .3), (.47 * C_(a), .47 * S_(a), 1.3), (.4 * C_(a), .4 * S_(a), 2.3)], .035, "steelp", 5) for a in [i * pi / 2 + .4 for i in range(4)]]
    L((0, 0, 2.55), [(.26, 0), (.42, .15), (.45, .5), (.3, .8), (0, .86)], "charred", 12, jitter=.05); [rock((.38 * C_(i * 1.7), .38 * S_(i * 1.7), 2.85 + .1 * (i % 3)), .14, "ember", sub=1, flat=.8) for i in range(6)]
    n2 = len(g.pieces); L((0, 0, 0), [(.24, 0), (.28, .05), (.28, .9), (.16, 1.05), (.1, 1.15), (0, 1.15)], "chestred", 12); turn(n2, (.62, 0, .5)); T([(.62, 0, 1.6), (.6, 0, 1.95), (.3, 0, 2.0)], .05, "copper", 6); [T([(.62 + .3 * C_(a), .3 * S_(a), z) for a in [i * pi / 6 for i in range(12)]], .03, "steelp", 5, True) for z in (.7, 1.25)]
    turn(n, (0, 1.4, .42), (86, 0, 14)); item("ModBurningShaft", .5, 4000)
def ModWeightedHead():
    n = len(g.pieces); L((0, 0, 0), [(.36, 0), (.8, .02), (.92, .12), (.92, 1.1), (.8, 1.2), (.36, 1.22), (.36, 0)], "steelp", 8, s=30)
    for i in range(8):
        a = (i + .5) * pi / 4; B((.93 * C_(a), .93 * S_(a), .61), (.3, .3, .3), "iron", (0, 0, math.degrees(a)), bevel=.03); L((1.04 * C_(a), 1.04 * S_(a), .61), [(.13, 0), (.12, .06), (0, .22)], "steelp", 8, (0, 90, math.degrees(a)))
    [L((0, 0, z), [(.93, 0), (.98, .02), (.98, .14), (.93, .16)], "iron", 8, s=30) for z in (.12, .94)]; [L((.6 * C_(i * pi / 2), .6 * S_(i * pi / 2), 1.2), [(.12, 0), (.12, .1), (0, .11)], "iron", 6) for i in range(4)]; B((0, -.6, 1.23), (.4, .16, .03), "yellowp", bevel=0); L((0, 0, .04), [(.35, 0), (.29, 0), (.29, 1.14), (.35, 1.14)], "rubberg", 14); turn(n, (0, .55, .98), (68, 0, 16)); item("ModWeightedHead", .5, 2400)

if __name__ == "__main__": run_main(globals())
