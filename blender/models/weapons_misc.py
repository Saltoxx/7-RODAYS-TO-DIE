import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from weapons_kit import *

def spear():
    start(.28, 201, .1)
    st = [(.6, -.4, -72, 1.35, 1.35), (.4, .2, -58, 1.5, 1.5), (-.3, .5, -38, 1.5, 1.45), (0, .1, -16, 1.45, 1.45), (0, 0, 0, 1.4, 1.42), (.4, -.5, 24, 1.5, 1.45), (.5, -.2, 46, 1.45, 1.5), (-.1, .3, 68, 1.4, 1.4), (0, 0, 86, 1.5, 1.5), (0, 0, 97, 1.35, 1.4), (0, 0, 100, .9, 1.1)]
    p = Path(st); kn = [(22, 1.1, .55), (41, 4.0, .6), (63, 2.4, .5), (92, 5.4, .6), (113, .6, .55), (131, 3.3, .5)]
    def bump(d, a): return .22 * noise.noise((math.cos(a) * 1.2, math.sin(a) * 1.2, d * .11)) + sum(h * math.exp(-((d - s) / 1.4) ** 2 - (((a - q + P) % (2 * P) - P) / .5) ** 2) for s, q, h in kn)
    h = sweep(p, "branch", 40, 10, bump=bump, dome=(.6, 0), jitter=.05); recolor(h, "wood_fresh", lambda c, n: c.z > 95 or c.z < -72.1)
    cut(h, box((0, 0, 99), (.5, 5, 16), "wood_dark", bev=0), smooth=48)
    # head filed out of a car leaf spring: uneven leaf shape, ridge line, tang in the split shaft
    g.MATS["sp_steel"] = ("metal", (88, 85, 81), (52, 50, 48), {"rust": .16, "rough": .5, "blood": -.1})
    S = []; hd = [(88, .75, .2, 0), (100, .8, .24, 0), (102.2, 1.2, .27, 0), (103.6, 2.9, .3, .1), (105.5, 3.35, .32, .15), (109, 3.1, .33, .1), (114, 2.55, .32, 0), (119, 1.75, .28, -.05), (122.5, .95, .2, -.02), (124.8, .12, .05, 0)]
    for z, w, t, o in hd:
        S.append([V(q) * U[0] for q in [(0, o + w, z), (t * .55, o + w * .8, z), (t, o + w * .12, z), (t, o - w * .12, z), (t * .55, o - w * .78, z), (0, o - w * .97, z), (-t * .55, o - w * .78, z), (-t, o - w * .12, z), (-t, o + w * .12, z), (-t * .55, o + w * .8, z)]])
    b = g.loft(S, "sp_steel", grain="Z", smooth=12); wd = lambda z: next(a[1] + (c[1] - a[1]) * (z - a[0]) / (c[0] - a[0]) for a, c in zip(hd, hd[1:]) if a[0] <= z <= c[0])
    recolor(b, "ground_blood", lambda c, n: c.z > 103 and abs(c.y) > .8 * wd(min(c.z, 124.7)))
    cut(b, *[lat((0, y, z), [(q, -1), (q, 1)], "ground", "X", 7) for y, z, q in ((3.35, 107.4, .3), (-2.75, 111.6, .28), (2.35, 116.4, .2))], smooth=12)
    coil(p, 157.5, 161.5, 6, .25, "cord", 5, 12); coil(p, 168.6, 171.0, 4, .25, "cord", 5, 12)
    for t in (34, -34, 46, -46): lasso([h, b], (0, 0, 99.2 if abs(t) < 40 else 99.5), (1, 0, 0), (0, math.cos(R(t)), math.sin(R(t))), .22, "cord", 16, 5)
    # strips of cloth hanging off the binding
    for y, x, L, w in ((1.5, .6, 12, .62), (-1.2, -1.2, 8.5, .5), (.2, 1.6, 6, .55)):
        k = r.uniform(-1, 1); sweep([(x, y, 93, w, .08, -.03), (x * 1.5, y * 1.3, 91, w * 1.1, .08, -.03), (x * 1.7 + k * .4, y * 1.6, 93 - L * .55, w, .07, -.03), (x * 1.5 - k * .5, y * 1.45, 93 - L, w * .55, .06, -.03)], "rag", 7, side=(y, -x, 0), jitter=.12)
    wrap(p, 160.5, 169.8, 2.6, .13, "rag", 12, lap=.35)
    wrap(p, 62, 82, 2.8, .13, "leather", 10, lap=.3); coil(p, 81.4, 83, 3, .18, "cord", 5, 11)
    done("Spear", MELEE + [("close", (-1, -.6, .3), 17, (0, 0, 104)), ("grip", (-1, -.5, .3), 14, (0, 0, 0)), ("fp", (26, 66, 34), (8, -60, 60), 22)], 4000, 2048)

def torch():
    start(.35, 211, .1)
    p = Path([(.3, 1.4, -14, 1.35, 1.4), (.1, .7, -9, 1.6, 1.6), (0, 0, 0, 1.5, 1.55), (.2, -.1, 12, 1.6, 1.6), (0, .3, 22, 1.7, 1.75), (0, 0, 30, 1.8, 1.8), (0, 0, 42, 1.8, 1.8)])
    h = sweep(p, "branch", 24, 12, dome=(.5, 0), jitter=.05, bump=lambda d, a: .25 * noise.noise((math.cos(a), math.sin(a), d * .14)) + .7 * math.exp(-((d - 20) / 1.5) ** 2 - (a - 2.2) ** 2 / .3))
    recolor(h, "char", lambda c, n: c.z > 25 + 2 * math.sin(math.atan2(c.y, c.x) * 3)); recolor(h, "wood_fresh", lambda c, n: c.z < -14)
    # wad of oily rag: burnt core with loose turns of cloth lapped over it
    q = Path([(0, 0, 27.4, 1.9, 1.9), (0, 0, 28.6, 2.9, 2.8), (.1, .1, 31, 3.7, 3.6), (.1, .1, 35, 4.2, 4.1), (-.1, .2, 39, 4.15, 4.2), (-.1, .1, 42, 3.4, 3.5), (0, 0, 44, 2.0, 2.0)])
    def lump(d, a): return .55 * noise.noise((math.cos(a) * 1.5, math.sin(a) * 1.5, d * .3)) + .22 * noise.noise((math.cos(a) * 4, math.sin(a) * 4, d * .8))
    sweep(q, "rag_burnt", 16, 20, bump=lump, dome=(0, .6), jitter=.1, smooth=70)
    a = wrap(q, .5, 12.6, 3.4, .3, "rag_burnt", 18, lap=.42, wob=.55)
    b = wrap(q, 5.5, 15.8, 3.0, .26, "rag_burnt", 18, lap=.3, wob=.8)
    for t, z in ((24, 33.5), (-30, 36.5), (12, 39.6)): lasso([a, b], (0, 0, z), (1, 0, math.tan(R(t))), (0, 1, .15), .13, "nail", 22, 5)
    coil(p, 41.5, 43.6, 6, .16, "nail", 5, 13)
    for ang, L, w in ((3.3, 8, 1.1), (5.4, 5.5, .8), (1.0, 4.2, .9)):              # loose tails
        c, s = math.cos(ang), math.sin(ang); sweep([(c * 2.3, s * 2.3, 29.2, w, .1, -.04), (c * 3.0, s * 3.0, 27.4, w * 1.1, .1, -.04), (c * 2.7, s * 2.7, 29 - L * .65, w, .09, -.04), (c * 3.1, s * 3.1, 29 - L, w * .5, .08, -.04)], "rag", 8, side=(-s, c, 0), jitter=.15)
    wrap(p, 6, 20, 2.3, .12, "friction", 12, lap=.32)
    done("Torch", MELEE + [("close", (-1, -.7, .4), 11, (0, 0, 35)), ("fp", (17, 48, 26), (5, -20, 20), 24)], 4000)

def bow():
    start(.28, 221, .1)
    half = [(4, 0, 1.4, 1.75), (9, .2, 1.95, 1.3), (22, 2.0, 2.15, 1.05), (38, 6.2, 1.95, .95), (52, 11.6, 1.55, .85), (62, 15.6, 1.1, .8), (67, 17.6, .82, .75), (69.4, 18.4, .5, .5)]
    st = [(-.5 * (z / 69) ** 2, y * 1.03, -z * .99, w, t, 2.5) for z, y, w, t in half[::-1]] + [(0, -.05, 0, 1.35, 1.85, 2.4)] + [(.8 * (z / 69) ** 2, y, z, w, t, 2.5) for z, y, w, t in half]
    p = Path(st); kn = [(33, 1.4, .4), (106, 4.6, .5), (118, 1.8, .35)]
    b = sweep(p, "ash", 36, 12, dome=(.3, .3), jitter=.04, bump=lambda d, a: .13 * noise.noise((math.cos(a), math.sin(a), d * .1)) + sum(h * math.exp(-((d - s) / 1.6) ** 2 - (((a - q + P) % (2 * P) - P) / .5) ** 2) for s, q, h in kn))
    recolor(b, "bark", lambda c, n: n.y < -.5 and abs(c.z) < 65)               # bark left on the back
    L = p.L; ends = []
    for d, sg in ((3.2, 1), (L - 3.2, -1)):                                          # string loops sit in filed notches bound with sinew
        c, x, y, t = p.frame(d); q = p.at(d); ends.append(c + V((0, q[4] + .1, 0)))
        rope([c + x * (q[3] + .16) * math.cos(a) + y * (q[4] + .16) * math.sin(a) * 1.0 + t * sg * (-.7 * math.sin(a)) for a in [2 * P * i / 14 for i in range(14)]], .17, "cord", 5, True)
        coil(p, d + sg * .7, d + sg * 3.0, 4, .15, "cord", 5, 9)
    e0, e1 = ends; dr = (e1 - e0).normalized(); rope([e0, e0 + dr * 8, (e0 + e1) / 2 + V((.0, .12, 0)), e1 - dr * 8, e1], .15, "cord", 6)
    m = e0.lerp(e1, .5); rope([m - dr * 7, m, m + dr * 7], .21, "friction", 7); rope([m + dr * .8, m + dr * 1.15], .33, "brass", 7)
    for f in (.075, .925): c = e0.lerp(e1, f); rope([c - dr * 4, c + dr * 4], .2, "friction", 6)
    mid = L / 2; wrap(p, mid - 7, mid + 6.6, 2.2, .13, "leather", 12, lap=.3); coil(p, mid + 5.8, mid + 7.4, 3, .17, "cord", 5, 10); coil(p, mid - 7.6, mid - 6.2, 3, .17, "cord", 5, 10)
    # arrow rest, and a cracked limb bound up with cord and tape
    plate([(-1.4, 7.0, .3), (1.4, 7.0, .3), (1.7, 8.1, .4), (-1.0, 8.3, .4)], 1.3, "leather", -1.7, .12)
    wrap(p, mid + 30, mid + 40, 3.2, .12, "duct", 14, lap=.6); coil(p, mid + 26.5, mid + 29.5, 6, .18, "cord", 5, 10); coil(p, mid - 38, mid - 36, 4, .18, "cord", 5, 10)
    done("Bow", [("front", (-1, 0, .06)), ("three", (-.75, -.8, .35)), ("close", (-1, -.6, .3), 15, (0, 1, 0)), ("tip", (-1, .6, .3), 9, (0, 15, 63)), ("fp", (16, 62, 10), (2, -40, 0), 20)], 4000, 2048)

def crossbow():
    start(.3, 231, .1)
    st = [(32, .9, -10.4, 1.7, 2.9), (30.5, 1.3, -10.3, 1.9, 2.9), (24, 1.9, -9.0, 2.05, 2.7), (15, 2.3, -6.0, 1.95, 2.5), (7, 2.3, -3.3, 1.7, 2.3), (0, 2.5, -2.4, 1.6, 2.2), (-5, 3.9, -2.2, 1.75, 2.6), (-8.5, 4.9, -1.8, 2.1, 4), (-24, 5.0, -.9, 2.15, 4), (-40, 5.0, .2, 2.05, 4), (-43.5, 4.9, .5, 1.95, 4), (-44.3, 4.5, .9, 1.6, 4)]
    b = stock(st, "haft_old", 28, 16, jitter=.06); sp = Path([(0, y, (a + c) / 2, w, (a - c) / 2, p) for y, a, c, w, p in st[::-1]])
    cut(b, rod((0, -26, 5.35), .62, 40, "wood_dark", "F", 10, .001), box((0, -9.6, 5), (1.5, 3.2, 4.5), "hole", bev=0), smooth=45)                  # bolt groove and nut well
    for sd in (1, -1): plate([(-43.4, 5.35), (-12.0, 5.35), (-12.0, 4.6), (-43.4, 4.6)], .55, "park", sd * 1.25, .1)                      # steel rails either side of the groove
    nt = rod((0, -9.6, 4.8), 1.25, 1.3, "ground", "X", 18, .1); cut(nt, box((0, -10.5, 6.0), (3, 1.2, 1.4), "hole", (25, 0, 0), 0))
    for sd in (1, -1): plate([(-13.4, 1.2, .4), (-13.0, 4.4, .4), (-6.6, 4.4, .4), (-6.2, .6, .4)], .3, "forged", sd * 2.12, .06); [screw((sd * 2.2, y, z), .36, "nail", flip=sd < 0) for y, z in ((-12.2, 2.0), (-9.6, 3.5), (-7.2, 1.6))]
    # bow: three car leaf springs stacked, held in a welded yoke
    def leaf(L, y0, h, t, sag): return sweep([(x * L, y0 + sag * abs(x) ** 1.8, 3.0 + .25 * x, h * (1 - .42 * abs(x) ** 3), t, -.12) for x in (-1, -.85, -.6, -.3, 0, .3, .6, .85, 1)], "sp_leaf", 17, side=(0, 0, 1), smooth=34)
    g.MATS["sp_leaf"] = ("metal", (76, 68, 62), (46, 41, 38), {"rust": .24, "rough": .6})
    lf = leaf(31, -40.9, 1.75, .3, 12.5); leaf(19, -41.55, 1.75, .3, 4.6); leaf(10, -42.2, 1.7, .3, 1.3)
    pl = plate([(-44.9, .7, .3), (-44.9, 5.2, .3), (-39.4, 5.2, .3), (-39.4, .7, .3)], .5, "forged", 2.3, .08); p2 = plate([(-44.9, .7, .3), (-44.9, 5.2, .3), (-39.4, 5.2, .3), (-39.4, .7, .3)], .5, "forged", -2.3, .08)
    box((0, -44.6, 3), (5.0, .5, 3.6), "forged", bev=.1)
    for sd in (1, -1):
        for z in (1.5, 4.5): lat((sd * 1.5, -44.7, z), [(.62, 0), (.62, .45), (.35, .5), (.35, .95), (.3, 1.05)], "nail", "F", 6, 30)
    # string with served centre, looped over nocks near the tips
    ty = lambda s: (s * 29.6, -40.9 + 12.5 * (29.6 / 31) ** 1.8, 3.0 + .25 * s * .955)
    A, B = V(ty(-1)) + V((0, .55, 0)), V(ty(1)) + V((0, .55, 0)); md = V((0, A.y + .3, 5.65)); rope([A, A.lerp(md, .5) + V((0, 0, .1)), md - V((3.4, 0, .1)), md, md + V((3.4, 0, -.1)), B.lerp(md, .5) + V((0, 0, .1)), B], .2, "cord", 6)
    rope([md - V((4.4, .05, .16)), md - V((2, 0, .03)), md, md + V((2, 0, -.03)), md + V((4.4, -.05, -.16))], .27, "friction", 7)
    for s, e in ((-1, A), (1, B)):
        lp = V(ty(s)); rope([lp + V((0, .62 * math.sin(a), 1.35 * math.cos(a))) + V((s * -.5 * math.sin(a), 0, 0)) for a in [2 * P * i / 14 for i in range(14)]], .2, "cord", 5, True)
        for i in range(5): x = s * (27.9 - i * .5); y = -40.9 + 12.5 * (abs(x) / 31) ** 1.8; rope([(x, y + .42 * math.sin(a), 3.0 + .25 * x / 31 + 1.42 * math.cos(a)) for a in [2 * P * j / 10 for j in range(10)]], .17, "cord", 5, True)
    # foot stirrup, tiller trigger, sights, wraps
    sr = Path([(2.2, -43.5, 2.6), (2.7, -46, 2.6), (4.6, -48.4, 2.5), (5.0, -52, 2.5), (3.4, -54.6, 2.4), (0, -55.2, 2.4), (-3.4, -54.6, 2.5), (-5.0, -52, 2.5), (-4.6, -48.4, 2.6), (-2.7, -46, 2.6), (-2.2, -43.5, 2.6)])
    rope([sr.at(sr.L * i / 24)[:3] for i in range(25)], .42, "forged", 7)
    sweep([(0, -9.4, -1.0, .45, .4, -.1), (0, -9.2, -2.8, .45, .38, -.1), (0, -7.6, -4.4, .5, .3, -.1), (0, -3.5, -5.1, .55, .27, -.1), (0, 1.5, -5.4, .6, .25, -.1), (0, 5.5, -5.1, .6, .25, -.1), (0, 7.2, -5.6, .55, .22, -.1)], "forged", 18, smooth=34)
    box((0, -9.4, -2.0), (1.5, 2.6, .5), "forged", bev=.08)
    plate([(-15.0, 5.3), (-14.6, 7.6, .3), (-13.4, 7.6, .3), (-12.8, 5.3)], .35, "park", 1.25, .05); box((.62, -14.0, 7.5), (1.5, .3, .9), "park", bev=.05)
    lt = Path([(0, y, (a + c) / 2, w, (a - c) / 2, p) for y, a, c, w, p in st[::-1]])
    wrap(lt, 40.5, 52.6, 2.8, .14, "leather", 16, lap=.3); coil(lt, 52, 53.6, 3, .18, "cord", 5, 16);
    stock([(33.3, .6, -10.6, 1.6, 2.8), (32.9, 1.0, -10.8, 1.85, 2.8), (31.4, 1.25, -10.75, 1.98, 2.8)], "rubber", segs=16)
    done("Crossbow", GUN + [("close", (-1, -.3, .7), 14, (0, -9, 2)), ("prod", (-.6, -1, .6), 16, (0, -42, 2))], 5000, 2048)

def wrench():
    start(.4, 241, .1)
    ol = [(-1.35, -11.6, 1.3, 4), (1.35, -11.6, 1.3, 4), (1.3, -8.6, .8), (1.12, -4), (1.2, 3), (1.5, 8, .8), (2.4, 10.6, 1), (3.9, 12.6, 1.4, 4), (4.35, 15.4, 1.6, 4), (3.7, 18.6, .7), (2.3, 20.1, .4), (1.2, 19.7, .2), (1.15, 14.5, .2), (-3.3, 14.1, .3), (-3.7, 12.4, .5), (-2.6, 10.6, 1), (-1.5, 8, .8), (-1.2, 3), (-1.12, -4), (-1.3, -8.6, .8)]
    g.MATS["wr"] = ("metal", (112, 111, 108), (72, 71, 70), {"rust": .1, "rough": .45}); b = plate(ol, 1.9, "wr", 0, .16)
    shape(b, lambda v: (v.x * (.56 + .44 * min(1, max(0, (v.z - 5) / 5)) + (.12 if v.z < -8.4 else 0)), v.y, v.z))
    for sd in (1, -1): cut(b, plate([(-.62, -7.4, .6), (.62, -7.4, .6), (.72, 6.6, .6), (-.72, 6.6, .6)], .36, "forged", sd * .56, 0))
    cut(b, rod((0, 0, -10.0), .62, 6, "forged", "X", 16, .001), plate([(-1.75, 10.9, .2), (1.55, 10.9, .2), (1.55, 12.7, .2), (-1.75, 12.7, .2)], 6, "forged", 0, 0))
    lat((0, 1.45, 11.75), [(.5, 0)] + [(q, .1 + i * .28 + o) for i in range(9) for q, o in ((.92, .02), (.92, .14), (.72, .2), (.72, .26))] + [(.5, 2.95)], "forged", "F", 14, 30)    # knurled worm
    j = plate([(-1.0, 14.2), (-1.05, 19.4, .2), (-2.3, 20.0, .5), (-3.8, 18.4, 1), (-4.7, 16.0, .7), (-4.8, 13.8, .3), (-3.55, 13.5), (-3.45, 14.2)], 1.75, "wr", 0, .15); rod((0, -1.4, 13.55), .5, 4.4, "ground", "F", 12, .05)
    k = lambda v: (max(0, min(1, (v.z - 7.5) / 4))) * R(-16)
    for o in list(g.pieces):
        shape(o, lambda v: (v.x, (v.y) * math.cos(k(v)) - (v.z - 8) * math.sin(k(v)), 8 + v.y * math.sin(k(v)) + (v.z - 8) * math.cos(k(v))))
    p = Path([(0, 0, -7.6, .62, 1.22, -.16), (0, 0, 4, .62, 1.16, -.16)]); wrap(p, .4, 9.6, 2.2, .1, "friction", 12, lap=.35, side=(1, 0, 0))
    done("Wrench", MELEE + [("close", (-1, -.7, .4), 8, (0, 1.5, 14)), ("fp", (12, 38, 22), (4, -10, 10), 26)], 3000)

def lantern_parts():
    start(.35, 251, .1); bz = -36
    g.MATS["lan"] = ("paint", (62, 74, 66), (40, 48, 44), {"rust": .52}); C = lambda pr, m, **k: lat((0, 0, bz), pr, m, "Z", 24, **k)
    C([(6.6, 0), (7.3, .15), (7.55, .6), (7.35, 1.0), (7.5, 1.3), (7.5, 4.0), (7.3, 4.4), (6.6, 5.0), (4.4, 5.8), (3.6, 6.1), (3.4, 6.7), (3.9, 6.9), (3.9, 7.3), (3.0, 7.4)], "lan", smooth=45)       # font
    lat((4.9, -2.6, bz + 4.9), [(1.25, 0), (1.25, .9), (1.4, 1.0), (1.4, 1.7), (1.2, 1.9), (.5, 2.0), (.45, 2.5), (.2, 2.6)], "brass", (10, 12, 0), 14, 30)                               # filler cap
    C([(4.2, 7.2), (4.7, 7.5), (4.75, 8.0), (4.3, 8.2), (2.6, 8.3), (2.3, 8.9), (1.9, 9.8), (1.2, 10.3), (1.0, 10.35), (.9, 10.0)], "brass", smooth=35)                                      # burner and globe plate
    box((0, 0, bz + 10.5), (1.5, .3, 1.1), "rag_burnt", bev=.08)                                                                                                              # wick
    rope([(0, -2.2, bz + 7.9), (0, -5.6, bz + 7.7), (0, -7.0, bz + 7.5)], .17, "ground", 6); rod((0, -7.2, bz + 7.5), .75, .35, "brass", "F", 12, .06)                         # wick knob
    # side tubes: up from the font, over into the crown
    for sd in (1, -1):
        t = Path([(sd * 6.2, 0, bz + 4.2, .95, .62, 2.4), (sd * 7.1, 0, bz + 6.4, .95, .62, 2.4), (sd * 7.35, 0, bz + 12, .95, .62, 2.4), (sd * 7.2, .1, bz + 19, .95, .62, 2.4), (sd * 6.7, 0, bz + 23, .95, .62, 2.4), (sd * 5.2, 0, bz + 25.4, .95, .65, 2.4), (sd * 2.8, 0, bz + 26.2, .95, .65, 2.4)])
        sweep(t, "lan", 14, 10, side=(0, 1, 0))
        rod((sd * 7.6, 0, bz + 20.8), .75, .8, "nail", "X", 12, .08)
    C([(4.0, 20.6), (4.55, 20.75), (4.6, 21.2), (4.1, 21.5), (3.3, 22.2), (3.1, 23.4), (3.0, 24.6), (3.5, 24.8), (3.5, 27.0), (4.6, 27.2), (4.7, 27.5), (3.4, 28.6), (1.6, 29.4), (.5, 29.6)], "lan", smooth=42)
    for i in range(8): a = 2 * P * i / 8; rod((3.32 * math.cos(a), 3.32 * math.sin(a), bz + 25.9), .5, .5, "hole", (0, 90, math.degrees(a)), 9, .01)                         # chimney vents
    # wire guard round the globe
    for z in (11.2, 16.6): n = 20; rope([(5.55 * math.cos(2 * P * i / n), 5.55 * math.sin(2 * P * i / n), bz + z + .12 * math.sin(i)) for i in range(n)], .16, "nail", 5, True)
    for i in range(4): a = P / 4 + i * P / 2; c, s = math.cos(a), math.sin(a); rope([(4.4 * c, 4.4 * s, bz + 7.9), (5.4 * c, 5.4 * s, bz + 10), (5.75 * c, 5.75 * s, bz + 14), (5.4 * c, 5.4 * s, bz + 18), (4.3 * c, 4.3 * s, bz + 20.9)], .16, "nail", 5)
    # bail with a wooden grip; the hand closes round it at the origin
    f = lambda sd: [(sd * 8.1, 0, bz + 20.8), (sd * 8.4, 0, bz + 24), (sd * 7.9, 0, bz + 29), (sd * 6.2, 0, bz + 33.4), (sd * 5.0, 0, bz + 35.2), (sd * 4.4, 0, bz + 36)]
    rope(f(-1) + [(0, 0, 0)] + f(1)[::-1], .24, "nail", 7)
    sweep([(-4.5, 0, 0, .7, .7), (-4.2, 0, 0, 1.0, 1.0), (-2.2, 0, 0, 1.15, 1.12), (0, 0, 0, 1.25, 1.22), (2.2, 0, 0, 1.15, 1.14), (4.2, 0, 0, 1.0, 1.0), (4.5, 0, 0, .7, .7)], "haft", 0, 14, side=(0, 0, 1))
def lantern():
    lantern_parts()
    done("OilLantern", [("front", (0, -1, .08)), ("three", (-.75, -.8, .4)), ("close", (-.5, -1, .5), 11, (0, 0, -20)), ("fp", (12, 34, 22), (3, -20, -16), 24)], 4500)
def lanternglass():
    """Globe on its own: give it a see-through material in the game. Same origin as the lantern, so it drops into place."""
    start(.35, 252, .1); g.MATS["globe"] = ("plain", (204, 204, 194), (170, 168, 156), {"rough": .14}); pr = [(3.5, 8.25), (4.0, 9.0), (4.75, 11.0), (5.1, 13.2), (4.95, 15.6), (4.3, 18.0), (3.7, 20.0), (3.6, 20.8)]
    o = lat((0, 0, -36), pr + [(a - .22, b) for a, b in pr[::-1]], "globe", "Z", 24, 60); bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if len(f.verts) > 4], context="FACES_ONLY"); bmesh.ops.bridge_loops(bm, edges=[e for e in bm.edges if e.is_boundary]); bm.to_mesh(o.data)
    done("OilLanternGlass", [("front", (0, -1, .08)), ("three", (-.75, -.8, .4))], 1000, 512)

if __name__ == "__main__": main({"Spear": spear, "Torch": torch, "Bow": bow, "Crossbow": crossbow, "Wrench": wrench, "OilLantern": lantern, "OilLanternGlass": lanternglass})
