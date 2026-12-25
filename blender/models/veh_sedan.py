"""Wrecked sedan / burnt-out sedan.  -- [--burnt] [--preview]"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from veh_lib import *
BURNT = "--burnt" in sys.argv; NAME = "WreckedSedanBurnt" if BURNT else "WreckedSedan"
g.start(21 if BURNT else 11); r = g.rng; std_mats(); g.MATS["wire"] = g.MATS["bare_rust"]
FA, RA, AZ, AR = -4.95, 4.3, 1.07, 1.33           # axles, arch
B = Body(-7.9, 7.8, curve([(-7.9, 2.76), (-6, 2.92), (-3, 2.98), (3, 2.98), (6, 2.9), (7.8, 2.74)]), curve([(-7.9, 2.66), (-5, 2.8), (-2.8, 2.93), (4.5, 2.98), (7.8, 2.9)]),
         curve([(-7.9, 1.0), (-6.6, .8), (-4, .72), (5, .72), (6.6, .88), (7.8, 1.08)]), curve([(-7.9, .1), (-5, .14), (7.8, .1)]), curve([(-7.7, 0), (-7, .055), (-3.2, .055), (-2.9, 0)], .1))
C = Cabin(2.9, 4.38, [(2.4, -3.4), (2.9, -2.9), (4.38, -1.15)], [(2.4, 5.1), (2.9, 4.6), (4.38, 2.95)], [(2.4, 2.72), (2.9, 2.6), (4.38, 2.13)])
# ---- window outlines (y,z)
WF = rpoly([(-2.12, 3.17), (.7, 3.17), (.7, 4.22), (-.98, 4.22)], .12); WR = rpoly([(1.0, 3.17), (3.5, 3.17), (2.42, 4.22), (1.0, 4.22)], .12)
arc = lambda R, a0, a1, n=8: [(RA + R * math.cos(math.radians(a0 + (a1 - a0) * i / n)), AZ + R * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
side = Mask("side", -9, 9, 0, 6); top = Mask("top", -4, 4, -9, 9, 100)
fd = [(-1.2, 4.31), (-2.38, 3.1), (-2.38, 1.0), (-2.2, .84), (.83, .84), (.85, 4.3)]; rd = [(.85, .84), (2.6, .84)] + arc(1.52, 186, 128) + [(3.72, 2.7), (3.78, 3.08), (2.62, 4.31)]
for l in (fd, rd): side.line(l, .03)
side.line([(-1.2, 4.31), (2.62, 4.31)], .025)
for w in (WF, WR): side.line(w, .075, 2, 1, True)
side.line([(-8, 2.36), (8, 2.36)], .012, 0, .35)                    # crease holds dirt
for y, z, a, b, v in ((FA, 1.6, 1.75, 1.35, 1), (RA, 1.6, 1.75, 1.35, 1), (-1, .75, 4.6, .42, .95), (6.9, 1.2, .9, .8, .8), (-7.4, 1.2, .8, .8, .7), (.85, 1.0, .5, .9, .9), (3.6, 3.0, .9, .35, .8), (-2.4, 3.0, .6, .3, .8), (7.2, 2.7, .6, .5, .5)): side.blob(y, z, a, b, v)
top.line(rect(-2.36, 2.36, 4.72, 7.62, .15), .032, 0, 1, True)          # boot shut line
top.line([(-2.7, 4.72), (2.7, 4.72)], .025, 0, .5)
for x, y, a, b, v in ((1.2, -1.2, 1.3, .35, .9), (-1.6, 2.7, .9, .4, .9), (-1, 5.4, 1.3, .8, .75), (2, 7.2, .8, .6, .9), (1.2, -5.2, 1.3, 1.6, .8), (-1.9, -3.4, .7, .8, .9), (.6, 1.6, 1.2, .9, .45)): top.blob(x, y, a, b, v)
if BURNT:
    for q in (0, 1): side.blob(-1, 3.2, 3.2, .9, 1)
    top.blob(0, -5.2, 2.4, 2.4, 1); top.blob(0, 1, 2, 2.5, .8)
P = "burnt_paint" if BURNT else "car_paint"; body_paint(P, (96, 112, 116), side, top, BURNT, .4)
X = (lambda n: "char" if n in ("liner", "seat", "black_trim", "lens", "lens_red", "lens_amber", "plastic") else "bare_rust") if BURNT else (lambda n: n)
# ---- lower body
b = B.loft(extra=[-7.6, -7.3, -7.0, -6.7, -2.95, 4.72])
def well(yc, sq=1.0):
    for s in (1, -1): yield ext(arch_pts(yc, AZ, AR, -1, 15, sq), s * 1.75, s * 4)
for yc, sq in ((FA, 1.0), (RA, .93)):
    for w in well(yc, sq): b = boo(b, w, m=1)
b = boo(b, ext([(-2.5, 1.0), (2.8, 1.0), (3.3, 2.72), (4.3, 2.72), (4.3, 4), (-2.5, 4)], -2.5, 2.5), m=2)                       # cabin
b = boo(b, ext([(-7.25, 1.2), (-3.15, 1.2), (-3.15, 4), (-7.25, 4)], -1.66, 1.66), m=1); b = boo(b, ext(rect(-7.3, -3.12, 2.45, 4), -2.2, 2.2), m=1)   # engine bay
if BURNT: b = boo(b, ext([(4.85, 1.3), (7.45, 1.3), (7.45, 4), (4.85, 4)], -1.66, 1.66), m=1)
for s in (1, -1):
    b = boo(b, ext(rect(s * 1.42, s * 2.42, 1.78, 2.44, .06), -8.3, -7.62, "Y"), m=1)                      # headlight pockets
    b = boo(b, ext(rect(s * 1.12, s * 2.5, 1.95, 2.55, .08), 7.55, 8.3, "Y"), m=1)                        # tail light pockets
b = boo(b, ext(rect(-1.3, 1.3, 1.72, 2.46, .06), -8.3, -7.66, "Y"), m=1); b = boo(b, ext(rect(-.8, .8, 1.95, 2.45, .06), 7.7, 8.3, "Y"), m=1)
# ---- greenhouse
c = C.solid(); c = boo(c, C.solid(.13, 2.4), m=3)
for w in (WF, WR): c = boo(c, ext(w, -4, 4), m=2)
scr = lambda z0, z1, i0, i1, rr: rpoly([(-C.w(z0) + i0, z0), (C.w(z0) - i0, z0), (C.w(z1) - i1, z1), (-C.w(z1) + i1, z1)], rr)
FS, RS = scr(3.12, 4.27, .3, .22, .14), scr(3.2, 4.25, .45, .35, .16)
c = boo(c, ext(FS, -5, -.2, "Y"), m=2); c = boo(c, ext(RS, 1.9, 6, "Y"), m=2)
door = []
if BURNT:   # front +X door hangs open: the same prism cuts it out of body and window frame
    pr = [(-2.38, 2.95), (-2.38, .84), (.85, .84), (.85, 4.31), (-1.2, 4.31)]; hole = lambda k: ext([(y * k + (1 - k) * -.7, z * k + (1 - k) * 2.4) for y, z in pr], 1.5, 4)
    d1 = boo(b, hole(.985), "INTERSECT", 1, True); d2 = boo(c, hole(.985), "INTERSECT", 1, True); b = boo(b, hole(1), m=1); c = boo(c, hole(1), m=1)
    door = [emit(d1, P, X("liner"), X("liner"), X("liner")), emit(d2, P, X("liner"), X("liner"), X("liner"))]
    door.append(g.box((2.52, -.3, 2.35), (.1, 1.5, .28), X("liner"), bevel=.04)); door.append(g.box((3.0, .5, 2.55), (.09, .46, .13), X("chrome"), bevel=.03))
    pose(door, (.02, 0, -.06), (0, 2, -48), (2.9, -2.38, 1.5))
emit(b, P, X("liner"), X("liner")); emit(c, P, P, X("black_trim"), X("liner"))
S = lambda sg: (lambda y, z: sg * B.S(y, z))
for sg in (1, -1):
    for yc, sq in ((FA, 1.0), (RA, .93)): arch_lip(B, sg, yc, AZ, AR, P, sq)
    if not BURNT:                                                    # rub strips, one torn and dropped
        for a, e in ((-7.3, -6.45), (-3.45, -2.42), (-2.34, .8), (.9, 2.72), (5.8, 7.3)):
            if sg > 0 and a == -3.45: continue
            strip(S(sg), a, e, max(2, int((e - a) / .6)), .18, .04, "black_trim", 1.86)
    for y0 in (.35, 2.95):                                           # flap handles in chrome frames
        if BURNT and sg > 0 and y0 == .35: continue
        g.box((sg * (B.S(y0, 2.58) + .015), y0, 2.56), (.07, .5, .17), X("chrome"), bevel=.025); g.box((sg * (B.S(y0, 2.58) + .05), y0 + .02, 2.575), (.04, .36, .07), X("black_trim"), bevel=0)
# rain gutter
for sg in (1, -1): g.tube([(sg * (C.X(y, z) + .015), y, z) for y, z in ((-2.55, 3.2), (-1.85, 3.8), (-1.2, 4.32), (-.4, 4.36), (.9, 4.36), (2.2, 4.36), (2.95, 4.3), (3.6, 3.75))], .035, P if BURNT else "chrome", 4)
# ---- nose
E = -7.9
for sg in (1, -1):
    smashed = BURNT or sg > 0
    g.box((sg * 1.92, -7.66, 2.11), (1.0, .1, .66), X("liner"), bevel=0)
    for x0 in (1.67, 2.17):
        cx = sg * x0; fr = rect(cx - .235, cx + .235, 1.83, 2.39, .04, 1); ih = rect(cx - .185, cx + .185, 1.89, 2.33, .03, 1); n = len(fr)
        v = [(x, y, z) for o, y in ((fr, -7.74), (fr, -7.88), (ih, -7.88), (ih, -7.74)) for x, z in o]
        g.mesh(v, [(a * n + k, a * n + (k + 1) % n, ((a + 1) % 4) * n + (k + 1) % n, ((a + 1) % 4) * n + k) for a in range(4) for k in range(n)], X("chrome"), bevel=0)
        if not smashed or (x0 < 2 and not BURNT and sg > 0): g.loft([[(cx + (x - cx) * k, y, 2.11 + (z - 2.11) * k) for x, z in ih] for y, k in ((-7.72, 1), (-7.81, 1), (-7.87, .6))], "lens", smooth=60)
        else: g.lathe((cx, -7.62, 2.11), [(.19, 0), (.13, .1), (.05, .13), (.05, .2)], X("chrome"), 10, (90, 0, 0))
    if not BURNT: g.loft([[(sg * (B.hw(y) + o), y, z) for o, z in ((-.12, 1.78), (.06, 1.8), (.06, 2.1), (-.12, 2.12))] for y in (-7.72, -7.55, -7.36)], "lens_amber")
g.box((0, -7.68, 2.09), (2.6, .06, .72), X("liner"), bevel=0)
for i in range(6):                                                   # grille bars, some gone / bent
    z = 1.8 + i * .115
    if BURNT and i % 2: continue
    x0, x1 = -1.26, (1.26 if i not in (2, 3) else .35)
    g.tube([(x0, -7.83, z), (-.4, -7.85, z + r.uniform(-.02, .02)), (x1 * .6, -7.83, z + r.uniform(-.04, .04)), (x1, -7.8, z - (.1 if x1 < 1 else 0))], .028, X("chrome"), 4)
for x in (-.85, -.42, 0, .42, .85): g.box((x, -7.77, 2.08), (.035, .08, .7), X("black_trim"), bevel=0)

bp = [(.0, 1.08), (.13, 1.04), (.2, 1.14), (.2, 1.44), (.13, 1.55), (.0, 1.55), (-.06, 1.3)]
def bump(y0, y1, s, k):  # plan path hugging the body corner
    pts = [(-(B._hw(y) + .06), y) for y in (y0, (y0 + y1) / 2 + s * .15)] + [(-(B._hw(y1) + .0), y1 - s * .28), (-(B._hw(y1) - .2), y1 + s * .02), (-(B._hw(y1) - .6), y1 + s * .12)] + [(-1.2, y1 + s * .17), (0, y1 + s * .19)]
    pts = pts + [(-x, y) for x, y in pts[-2::-1]]; return pts if s < 0 else [(-x, y) for x, y in pts]
fb = [sweep(bump(-6.35, -7.9, -1, 0), bp, X("chrome"))]
if not BURNT: fb.append(sweep(bump(-6.45, -7.9, -1, 0), [(.17, 1.22), (.24, 1.24), (.24, 1.36), (.17, 1.38)], "black_trim"))
for x in (-1.5, 1.5): fb.append(g.box((x, -7.75, 1.28), (.24, .5, .3), X("liner"), bevel=0))
rb = [sweep(bump(5.8, 7.8, 1, 0), [(o, z + .06) for o, z in bp], X("chrome"))]
if not BURNT: rb.append(sweep(bump(5.9, 7.8, 1, 0), [(.17, 1.28), (.24, 1.3), (.24, 1.42), (.17, 1.44)], "black_trim"))
pose(fb, (0, 0, -.02), (0, 2.2 if not BURNT else -5, 1.5), (-2.4 if not BURNT else 2.4, -7.6, 1.3)); pose(rb, (0, .02, 0), (0, -1.5, 0), (0, 7.6, 1.3))
if BURNT: pose(fb, (0, -.1, -.12))
# tail lights, plate
for sg in (1, -1):
    g.box((sg * 1.81, 7.58, 2.25), (1.38, .08, .6), X("liner"), bevel=0)
    if BURNT: continue
    for x0, x1, m in ((1.15, 1.44, "lens"), (1.46, 2.0, "lens_red"), (2.02, 2.47, "lens_red")):
        if sg < 0 and x0 > 2: g.lathe((-2.25, 7.6, 2.25), [(.12, 0), (.05, .1), (.05, .15)], "chrome", 8, (-90, 0, 0)); continue
        g.box((sg * (x0 + x1) / 2, 7.7, 2.25), (x1 - x0, .2, .57), m, bevel=.03)
if not BURNT: g.box((.03, 7.74, 2.2), (.98, .03, .48), "paint_white", (0, 5, 0), bevel=.01)
# ---- bonnet
def lid(y0, y1, hw0, ny, nx, th=.07, lift=.012):
    top_, bot = [], []; bm = bmesh.new()
    for i in range(ny + 1):
        y = y0 + (y1 - y0) * i / ny; w = min(hw0, B.hw(y) - .33); row = [bm.verts.new((w * (2 * j / nx - 1), y, B.T(w * (2 * j / nx - 1), y) + lift)) for j in range(nx + 1)]
        top_.append(row); bot.append([bm.verts.new((v.co.x * .985, y, v.co.z - th - (.1 if 0 < i < ny and 0 < j < nx and (j % 4 == 0) else 0))) for j, v in enumerate(row)])
    for G_, fl in ((top_, 0), (bot, 1)):
        for i in range(ny):
            for j in range(nx): bm.faces.new((G_[i][j], G_[i][j + 1], G_[i + 1][j + 1], G_[i + 1][j])).material_index = fl
    ed = lambda G_: G_[0] + [q[-1] for q in G_[1:]] + G_[-1][-2::-1] + [q[0] for q in G_[-2:0:-1]]
    a, c_ = ed(top_), ed(bot)
    for k in range(len(a)): bm.faces.new((a[k], a[(k + 1) % len(a)], c_[(k + 1) % len(a)], c_[k]))
    return emit(bm, P, X("liner"), smooth=45)
if not BURNT:
    h = [lid(-7.72, -3.02, 2.31, 11, 12)]; crumple(h, [((.9, -7.6, 2.8), 2.1, (0, .5, .3), .22), ((-.2, -5.6, 2.9), 1.6, (0, 0, .34), .1), ((1.6, -5.2, 2.9), 1.3, (0, 0, -.22), .1)]); pose(h, (0, .06, .03), (-7.5, -1.6, 1.0), (0, -3.02, 2.95))
else:
    h = [lid(4.74, 7.64, 2.31, 7, 10)]; crumple(h, [((0, 6.4, 3), 1.8, (0, 0, -.2), .12)]); pose(h, (0, 0, .03), (38, 0, -1), (0, 4.74, 3.0))
# engine
g.box((0, -5.0, 1.9), (1.15, 2.1, .9), X("liner"), bevel=.08, cuts=2, jitter=.06); g.box((0, -4.9, 2.42), (.95, 1.7, .22), "rust" if not BURNT else "bare_rust", bevel=.06)
g.cyl((0, -4.8, 2.6), .55, .2, X("black_trim") if not BURNT else "bare_rust", 14, bevel=.04); g.box((0, -7.0, 1.95), (2.9, .16, 1.05), X("steel_dark"), bevel=0); g.box((1.75, -6.2, 2.4), (.6, .9, .55), X("black_trim"), bevel=.04)
g.tube([(-.4, -6.95, 2.3), (-.5, -6.5, 2.42), (-.3, -6.1, 2.3)], .09, X("black_trim"), 5); g.tube([(1.6, -6.3, 2.72), (.9, -5.9, 2.75), (.5, -5.2, 2.66)], .04, X("black_trim"), 4)

sweep([(-2.45, -2.98), (-1.2, -3.08), (0, -3.12), (1.2, -3.08), (2.45, -2.98)], [(-.24, 2.98), (.08, 2.95), (.08, 3.02), (-.24, 3.16)], X("black_trim"))   # cowl vent panel
if not BURNT:
    g.tube([(-1.1, -3.0, 3.12), (-.2, -2.82, 3.2), (.55, -2.72, 3.27)], .025, "black_trim", 3); g.tube([(.35, -3.0, 3.12), (1.2, -2.6, 3.42), (1.75, -2.2, 3.72)], .025, "black_trim", 3)
    g.tube([(2.62, -3.35, 2.85), (2.66, -3.3, 3.6), (2.85, -3.1, 4.3), (3.2, -2.8, 4.75)], .02, "steel", 3)
# ---- interior
g.box((0, .9, 1.03), (4.9, 6.6, .1), X("liner"), bevel=0); g.box((0, .2, 1.2), (.7, 4.6, .36), X("liner"), bevel=.08)
if BURNT:
    for x in (-1.2, 1.2):                                            # seat frames with springs
        for q in ((-.75, 1.5, 3.3), (.75, 1.5, 3.3)): g.tube([(x + q[0], -.8, 1.55), (x + q[0], .75, 1.5), (x + q[0], 1.35, 2.5), (x + q[0] * .9, 1.6, 3.15), (x, 1.68, 3.3)], .055, "bare_rust", 5)
        for i in range(5): y = -.7 + i * .33; g.tube([(x - .75, y, 1.5), (x, y, 1.62 - .05 * (i % 2)), (x + .75, y, 1.5)], .03, "bare_rust", 4)
        for i in range(4): t = i / 4 + .1; g.tube([(x - .72, .85 + t * .7, 1.65 + t * 1.5), (x, .95 + t * .7, 1.65 + t * 1.5), (x + .72, .85 + t * .7, 1.65 + t * 1.5)], .03, "bare_rust", 4)
        g.box((x, 0, 1.3), (1.3, 1.6, .3), "char", bevel=.08, cuts=2, jitter=.12)
    g.box((0, 2.9, 1.9), (4.6, .8, 1.3), "char", (12, 0, 0), bevel=.1, cuts=3, jitter=.25)
else:
    seat(-1.2, -.2, 1.1, 1.75); seat(1.2, -.1, 1.1, 1.75, lean=.5); seat(0, 2.35, 1.1, 4.5, back=1.5, lean=.42, head=False); g.box((1.45, -.3, 1.68), (.9, .8, .12), "foam", (4, 3, 20), jitter=.06, bevel=.03, cuts=2)
g.loft([[(x, -1.75 + (.1 if abs(x) > 2 else 0), 2.3), (x, -1.62, 2.7), (x, -1.8, 3.03), (x, -2.9, 3.1), (x, -2.9, 2.2)] for x in (-2.45, -1.2, 0, 1.2, 2.45)], X("black_trim"), jitter=.03)
g.box((-1.2, -1.9, 3.08), (1.3, .55, .28), X("black_trim"), bevel=.08); steering(-1.2, -1.15, 2.72, X("black_trim") if not BURNT else "bare_rust")
g.box((0, 3.9, 2.74), (4.8, .9, .08), X("liner"), bevel=0)
if not BURNT: g.box((0, -1.45, 4.17), (.62, .06, .2), "black_trim", (15, 0, 8), bevel=0); g.tube([(0, -1.4, 4.4), (0, -1.45, 4.2)], .03, "black_trim", 5)
# ---- glass
if not BURNT:
    GS = lambda sg: (lambda y, z: (sg * (C.X(y, z) - .07), y, z)); FG = lambda x, z: (x, C.Y(x, z) + .07, z); RG = lambda x, z: (x, C.Y(x, z, True) - .07, z)
    o = shards(FS, FG, "glass_web", .12, .8, n=30, seed=4, at=(.55, 3.72)); crumple([o], [((.5, -1.9, 3.8), 1.3, (0, .16, -.05), .05)])
    shards(RS, RG, "glass_crazed", .04, .3, n=26, seed=9); shards(WF, GS(1), "glass_crazed", .04, .5, n=20, seed=3)
    shards(WR, GS(1), "glass_crazed", .97, .97, n=14, seed=2); shards(WF, GS(-1), "glass_crazed", .35, .95, n=16, seed=6); shards(WR, GS(-1), "glass_crazed", .05, .35, n=16, seed=8)
# mirrors
for sg in (1, -1):
    if BURNT and sg > 0: continue
    q = [g.box((sg * 3.02, -1.95, 3.22), (.52, .22, .36), P if BURNT else "black_trim", (0, 0, sg * -8), bevel=.06), g.box((sg * 2.66, -1.97, 3.1), (.42, .16, .12), X("black_trim"), bevel=0)]
    if sg < 0: q += [g.box((sg * 3.02, -1.83, 3.22), (.44, .03, .28), X("glass_crazed" if not BURNT else "liner"), (0, 0, sg * -8), bevel=0)]
    else: pose(q[:1], (.0, 0, -.32), (0, 55, 10), (2.85, -1.95, 3.15))
g.tube([(-1.6, 7.9, .75), (-1.6, 6.8, .8), (-1.4, 5.8, .9)], .1, "rust", 6)
g.tube([(-2.1, RA, AZ), (2.1, RA, AZ)], .14, X("liner"), 5); g.tube([(-2.1, FA, AZ), (2.1, FA, AZ)], .12, X("liner"), 5)
# ---- wreck it
body = list(g.pieces)
if BURNT:
    crumple(body, [((-.3, .7, 4.6), 2.5, (0, 0, -.6), .1), ((2.6, -7.6, 2.3), 1.7, (-.3, .3, -.1), .14), ((-2.9, 5.5, 2.2), 1.5, (.35, 0, 0), .1), ((-2.95, -.5, 2.0), 1.4, (.18, 0, 0), .06)], .03)
    pose(body, (0, 0, -.52), (.6, -.8, 0)); hz = .66
    for sg, y, yw in ((1, FA, 14), (-1, FA, 16), (1, RA, 2), (-1, RA, -2)): wheel((sg * 2.4, y, hz), sg, yaw=yw, camber=sg * r.uniform(1, 5), cap=False, tyre=False, rim="bare_rust")
    for i in range(9): g.tube([(2.4 + .95 * math.cos(a) + r.uniform(-.1, .1), RA + 1.0 * math.sin(a), .03 + .03 * (i % 3)) for a in [i + k * .5 for k in range(5)]], .022, "bare_rust", 3)   # tyre bead wire
else:
    crumple(body, [((2.55, -7.7, 2.2), 2.0, (-.38, .5, .02), .2), ((2.95, .2, 1.8), 1.25, (-.24, 0, 0), .015), ((-2.95, 2.0, 2.0), 1.6, (.3, 0, 0), .07), ((-2.6, 7.6, 2.5), 1.4, (.25, -.3, -.08), .14), ((.7, .6, 4.6), 1.3, (0, 0, -.14), .03)])
    pose(body, (0, 0, -.42), (2.1, 3.0, 0))                          # nose down on the missing-wheel corner
    z = lambda sg, y: (Matrix.Translation((0, 0, -.42)) @ Euler((math.radians(2.1), math.radians(3.0), 0)).to_matrix().to_4x4()) @ Vector((sg * 2.42, y, AZ))
    f = z(1, FA)                                                      # bare hub: drum, studs, lying on the dirt
    hz = f.z; hub = [g.cyl((2.3, FA, 0), .52, .34, "rust", 18, (0, 90, 0), bevel=.03), g.cyl((2.5, FA, 0), .24, .16, "steel_dark", 12, (0, 90, 0), bevel=.02), g.cyl((2.6, FA, 0), .12, .2, "steel", 8, (0, 90, 0), bevel=.02)]
    for i in range(5): a = 2 * math.pi * i / 5; hub.append(g.cyl((2.55, FA + .36 * math.cos(a), .36 * math.sin(a)), .035, .22, "steel", 5, (0, 90, 0), bevel=0))
    pose(hub, (0, 0, max(.5, hz)), (0, 3, 8), (2.4, FA, 0)); print("HUB z", hz)
    wheel((-2.42, FA, 1.07 - .16), -1, .16, 12, 3); wheel((2.42, RA, 1.07 - .3), 1, .3, 0, 2, cap=False); wheel((-2.42, RA, 1.07 - .1), -1, .1, 0, -1)
ground(g.pieces); report(); slim(8990); V = [("front", (.75, -1, .42), .78, None), ("back", (-.8, 1, .5), .8, None), ("side", (1, -.05, .12), .75, None), ("close", (.8, -1, .45), .4, (1.2, -6, 2.2)), ("cabin", (1, -.45, .5), .36, (.8, 0, 3))]
if "--count" in sys.argv: sys.exit()
g.finish(NAME, tris=9000, tex=2048, preview="--preview" in sys.argv, views=V, samples=32)
